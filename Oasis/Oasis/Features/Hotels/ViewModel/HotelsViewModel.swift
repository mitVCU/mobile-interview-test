import Foundation
import Combine

/// View states emitted by `HotelsViewModel`. Mirrors `SearchState` in shape so
/// the two screens render the same idle/loading/results/empty/error machine.
enum HotelsState: Equatable {
    case idle
    case loading
    case results([Hotel])
    case empty
    case error(NetworkError)
}

/// Drives the hotel listings screen.
///
/// Latitude/longitude come from the `Place` selected on the search screen and
/// are captured at construction. The view triggers `load()` from a SwiftUI
/// `.task { … }` modifier; subsequent calls while a request is in-flight are
/// ignored to prevent duplicate work on view re-appearance. `retry()` is the
/// surface for the error-state button.
@MainActor
final class HotelsViewModel: ObservableObject {

    @Published private(set) var state: HotelsState = .idle

    let latitude: Double
    let longitude: Double

    private let useCase: any FetchHotelsUseCaseProtocol
    private var loadTask: Task<Void, Never>?

    init(
        useCase: any FetchHotelsUseCaseProtocol,
        latitude: Double,
        longitude: Double
    ) {
        self.useCase = useCase
        self.latitude = latitude
        self.longitude = longitude
    }

    func load() {
        guard state != .loading else { return }
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            await self?.runLoad()
        }
    }

    func retry() { load() }

    /// Test-only entry point that bypasses the in-flight guard.
    func performLoad() async {
        await runLoad()
    }

    private func runLoad() async {
        // [DEBUG] Remove after diagnosing hotels-screen error.
        print("[DEBUG][HotelsVM] load start, lat:", latitude, "lng:", longitude)
        state = .loading
        do {
            let hotels = try await useCase.execute(latitude: latitude, longitude: longitude)
            guard !Task.isCancelled else {
                print("[DEBUG][HotelsVM] cancelled after success")
                return
            }
            print("[DEBUG][HotelsVM] success, count:", hotels.count)
            state = hotels.isEmpty ? .empty : .results(hotels)
        } catch let error as NetworkError {
            guard !Task.isCancelled else { return }
            print("[DEBUG][HotelsVM] NetworkError:", error)
            state = .error(error)
        } catch {
            guard !Task.isCancelled else { return }
            print("[DEBUG][HotelsVM] unknown error:", error)
            state = .error(.invalidResponse)
        }
    }
}
