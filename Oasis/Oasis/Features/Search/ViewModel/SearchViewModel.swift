import Foundation
import Combine

/// View states emitted by `SearchViewModel`. The view renders one shape per
/// case; the trailing `.empty` and `.error` cases let the UI show a tailored
/// message + retry rather than an empty list.
enum SearchState: Equatable, Sendable {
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
///   - the debounced value triggers a `Task` that calls the API client
///   - any in-flight task is cancelled before a new one starts (keystroke
///     races never overwrite a fresh result with a stale one)
///
/// `@MainActor` keeps every state mutation on the main thread — SwiftUI views
/// observe `state` directly, so writes must happen there.
@MainActor
final class SearchViewModel: ObservableObject {

    @Published var searchText: String = ""
    @Published private(set) var state: SearchState = .idle

    private let api: any APIClient
    private var cancellables = Set<AnyCancellable>()
    private var searchTask: Task<Void, Never>?
    private var lastTerms: String?

    /// Minimum query length the API is actually useful for. Single-character
    /// searches against the staging endpoint return very noisy results, so
    /// we wait for at least two characters before firing a request.
    static let minimumQueryLength = 2

    init(
        api: any APIClient,
        debounceInterval: DispatchQueue.SchedulerTimeType.Stride = .milliseconds(500)
    ) {
        self.api = api
        // Pipeline:
        //   1. `map` trims leading/trailing whitespace + newlines so trivial
        //      edits don't propagate downstream.
        //   2. `removeDuplicates` skips emission when the trimmed value
        //      hasn't actually changed (e.g. a trailing space added then
        //      deleted).
        //   3. Below-threshold values (incl. empty / cleared) fire immediately
        //      so the results list clears the moment the field goes blank.
        //      Above-threshold values delay by `debounceInterval` before
        //      reaching `switchToLatest`. Any in-flight delayed emission is
        //      cancelled by `switchToLatest` when the next text change
        //      arrives — so clearing the field can never let a stale search
        //      fire a half-second later.
        $searchText
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .removeDuplicates()
            .map { text -> AnyPublisher<String, Never> in
                if text.count < Self.minimumQueryLength {
                    return Just(text).eraseToAnyPublisher()
                }
                return Just(text)
                    .delay(for: debounceInterval, scheduler: DispatchQueue.main)
                    .eraseToAnyPublisher()
            }
            .switchToLatest()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] trimmed in
                // We `receive(on: .main)` above, so jumping into a
                // `Task { @MainActor in … }` is primarily to satisfy the
                // actor checker on the `@MainActor`-isolated method.
                Task { @MainActor [weak self] in
                    self?.handleDebounced(trimmed)
                }
            }
            .store(in: &cancellables)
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
        searchTask?.cancel()

        guard trimmed.count >= Self.minimumQueryLength else {
            // Empty *or* below the threshold — drop back to idle so the
            // results list clears as the user deletes back to nothing.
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
        state = .loading
        do {
            let raw: [Place] = try await api.sendLossyArray(
                .autocompletePlaces(terms: terms, limit: 10, offset: 0),
                of: Place.self
            )
            guard !Task.isCancelled else { return }
            // The autocomplete endpoint can return multiple rows sharing the
            // same `id` (the same physical location indexed as both a
            // `city` entry and a `city_alias` entry, for example). SwiftUI's
            // `ForEach` requires unique ids; duplicates produce a warning
            // and undefined rendering. We drop subsequent occurrences here
            // — same id → same lat/lng → tapping either would lead to the
            // same hotels screen, so the second row carries no signal.
            let places = raw.uniqued(by: \.id)
            state = places.isEmpty ? .empty : .results(places)
        } catch let error as NetworkError {
            guard !Task.isCancelled else { return }
            state = .error(error)
        } catch {
            guard !Task.isCancelled else { return }
            state = .error(.invalidResponse)
        }
    }
}

