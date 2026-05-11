#if DEBUG
import Foundation

/// In-memory `APIClient` used by UI tests. Returns canned responses for the
/// two endpoints the app calls; the goal is a deterministic, offline-friendly
/// happy path for `XCUITest` without standing up a fake HTTP server.
///
/// Activated by passing `-uiTestStub` as a launch argument. The flag value
/// (`empty`, `error`, `success`) controls which scenario the stub serves —
/// see `OasisApp.makeDependencies()` for the wiring.
final class UITestStubAPIClient: APIClient, Sendable {

    enum Scenario: String, Sendable {
        case success
        case empty
        case error
    }

    private let scenario: Scenario

    init(scenario: Scenario) {
        self.scenario = scenario
    }

    func send<T: Decodable & Sendable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        // Tiny artificial delay so the loading indicator briefly appears —
        // useful for visual sanity checks and matches the production feel.
        try await Task.sleep(for: .milliseconds(60))

        switch scenario {
        case .error:
            throw NetworkError.noConnectivity
        case .empty:
            return try cast(HotelsResponse(total: 0, hotels: []))
        case .success:
            return try cast(HotelsResponse(total: 1, hotels: [Self.stubHotel]))
        }
    }

    func sendLossyArray<T: Decodable & Sendable>(_ endpoint: Endpoint, of type: T.Type) async throws -> [T] {
        try await Task.sleep(for: .milliseconds(60))

        switch scenario {
        case .error:
            throw NetworkError.noConnectivity
        case .empty:
            return []
        case .success:
            return try cast([Self.stubPlace])
        }
    }

    private func cast<Source, Target>(_ value: Source) throws -> Target {
        guard let cast = value as? Target else {
            throw NetworkError.invalidResponse
        }
        return cast
    }

    // MARK: - Canned data

    private static let stubPlace = Place(
        id: 236,
        name: "Newport Beach, California",
        type: "city",
        cityName: "Newport Beach",
        stateCode: "CA",
        countryCode: "US",
        latitude: 33.6189,
        longitude: -117.9298
    )

    private static let stubHotel = Hotel(
        id: 1990,
        name: "TWA Hotel",
        cityName: "Newport Beach",
        hotelStar: 4,
        rating: 4.1,
        reviews: 164,
        shortDesc: "A short test description.",
        desktopImg: "https://example.com/hotel.jpg",
        products: [
            Product(
                id: 1,
                name: "Day Pass",
                price: 50,
                productTypeName: "Day Pass",
                productCategories: ["Pool"]
            )
        ],
        productCategories: ["Pool"],
        vibes: Vibes(primary: "Trendy", secondary: nil),
        latitude: 33.6189,
        longitude: -117.9298
    )
}
#endif
