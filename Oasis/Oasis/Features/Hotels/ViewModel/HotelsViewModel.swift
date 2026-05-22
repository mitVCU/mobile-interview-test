import Foundation
import Combine
import OSLog

enum HotelFilter: String, CaseIterable, Equatable {
    case all = "All"
    case pool = "Pool"
    case spa = "Spa"
    case dayRoom = "Day Room"
}

/// View states emitted by `HotelsViewModel`. Mirrors `SearchState` in shape so
/// the two screens render the same idle/loading/results/empty/error machine.
enum HotelsState: Equatable, Sendable {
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
    @Published var selectedFilter: HotelFilter = .all {
        didSet {
            switch selectedFilter {
            case .all:
                load()
            case .pool:
                Task { await reloadWithFilter(filters: .Pool) }
            case .spa:
                Task { await reloadWithFilter(filters: .Spa) }
            case .dayRoom:
                Task { await reloadWithFilter(filters: .DayRoom) }
            }
        }
    }

    let latitude: Double
    let longitude: Double

    private let api: any APIClient
    private var loadTask: Task<Void, Never>?

    init(
        api: any APIClient,
        latitude: Double,
        longitude: Double
    ) {
        self.api = api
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
    
    func reloadWithFilter(filters: Filters) async {
        let res = await runLoad(filters)
        print(res)
    }

    private func runLoad(_ filter: Filters? = nil) async {
        state = .loading
        do {
            let response = try await api.send(
                .fetchHotels(latitude: latitude, longitude: longitude, limit: 30, offset: 0, filters: filter),
                as: HotelsResponse.self
            )
            guard !Task.isCancelled else { return }
            if response.droppedHotelsCount > 0 {
                Logger.networking.warning(
                    "Hotels response dropped \(response.droppedHotelsCount, privacy: .public) row(s) at lat \(self.latitude), lng \(self.longitude)"
                )
            }
            // Same API-quirk defense as `SearchViewModel`: the staging
            // endpoint can return multiple rows with the same `id`, which
            // makes `ForEach` warn and render unpredictably. Drop the
            // duplicates here, first occurrence wins.
            let hotels = response.hotels.uniqued(by: \.id)
            state = hotels.isEmpty ? .empty : .results(hotels)
        } catch let error as NetworkError {
            guard !Task.isCancelled else { return }
            state = .error(error)
        } catch {
            guard !Task.isCancelled else { return }
            state = .error(.invalidResponse)
        }
    }
}

