import Foundation
import Combine

/// View states emitted by `SearchViewModel`. The view renders one shape per
/// case; the trailing `.empty` and `.error` cases let the UI show a tailored
/// message + retry rather than an empty list.
enum SearchState: Equatable {
    case idle
    case loading
    case results([Place])
    case empty
    case error(NetworkError)
}

/// Drives the autocomplete search screen.
///
/// The pipeline:
///   - SwiftUI binds `searchText`
///   - Combine debounces the published stream (500 ms) and dedupes
///   - the debounced value triggers a `Task` that executes the use case
///   - any in-flight task is cancelled before a new one starts (keystroke
///     races never overwrite a fresh result with a stale one)
///
/// `@MainActor` keeps every state mutation on the main thread — SwiftUI views
/// observe `state` directly, so writes must happen there.
@MainActor
final class SearchViewModel: ObservableObject {

    @Published var searchText: String = ""
    @Published private(set) var state: SearchState = .idle

    private let useCase: any SearchPlacesUseCaseProtocol
    private var cancellables = Set<AnyCancellable>()
    private var searchTask: Task<Void, Never>?
    private var lastTerms: String?

    /// Minimum query length the API is actually useful for. Single-character
    /// searches against the staging endpoint return very noisy results, so
    /// we wait for at least two characters before firing a request.
    static let minimumQueryLength = 2

    init(
        useCase: any SearchPlacesUseCaseProtocol,
        debounceInterval: DispatchQueue.SchedulerTimeType.Stride = .milliseconds(500)
    ) {
        self.useCase = useCase
        // Pipeline order matters:
        //   1. `map` trims leading/trailing whitespace + newlines so trivial
        //      edits don't propagate downstream.
        //   2. `removeDuplicates` skips the debounce reset when the trimmed
        //      value hasn't actually changed (e.g. user added a trailing
        //      space then deleted it).
        //   3. `debounce` waits for 500 ms of upstream quiet before emitting.
        $searchText
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .removeDuplicates()
            .debounce(for: debounceInterval, scheduler: DispatchQueue.main)
            .sink { [weak self] trimmed in
                // `debounce(scheduler: .main)` already delivers on the main
                // thread, so jumping into a `Task { @MainActor in … }` is
                // primarily to satisfy the actor checker.
                Task { @MainActor [weak self] in
                    self?.handleDebounced(trimmed)
                }
            }
            .store(in: &cancellables)
    }

    /// Test-only entry point that bypasses the debounce pipeline.
    func performSearch(_ terms: String) async {
        await runSearch(terms: terms)
    }

    /// Invoked by an error-state retry button. Re-fires the most recent terms;
    /// no-op if no successful search has been attempted yet.
    func retry() {
        guard let terms = lastTerms else { return }
        searchTask?.cancel()
        searchTask = Task { [weak self] in
            await self?.runSearch(terms: terms)
        }
    }

    /// `trimmed` is already whitespace- and newline-stripped by the upstream
    /// `.map` operator — no need to trim again here.
    private func handleDebounced(_ trimmed: String) {
        // [DEBUG] Remove after diagnosing.
        print("[DEBUG][SearchVM] debounced:", trimmed.debugDescription)
        searchTask?.cancel()

        guard trimmed.count >= Self.minimumQueryLength else {
            // Empty *or* below the threshold — drop back to idle so the
            // results list clears as the user deletes back to nothing.
            print("[DEBUG][SearchVM] below min length (\(trimmed.count)/\(Self.minimumQueryLength)) → idle")
            state = .idle
            lastTerms = nil
            return
        }

        lastTerms = trimmed
        searchTask = Task { [weak self] in
            await self?.runSearch(terms: trimmed)
        }
    }

    private func runSearch(terms: String) async {
        // [DEBUG] Remove after diagnosing.
        print("[DEBUG][SearchVM] runSearch:", terms.debugDescription)
        state = .loading
        do {
            let places = try await useCase.execute(terms: terms)
            guard !Task.isCancelled else {
                print("[DEBUG][SearchVM] cancelled after success")
                return
            }
            print("[DEBUG][SearchVM] success, count:", places.count)
            state = places.isEmpty ? .empty : .results(places)
        } catch let error as NetworkError {
            guard !Task.isCancelled else { return }
            print("[DEBUG][SearchVM] NetworkError:", error)
            state = .error(error)
        } catch {
            guard !Task.isCancelled else { return }
            print("[DEBUG][SearchVM] unknown error:", error)
            state = .error(.invalidResponse)
        }
    }
}
