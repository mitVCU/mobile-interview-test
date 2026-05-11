import XCTest
@testable import Oasis

@MainActor
final class HotelsViewModelTests: XCTestCase {

    func test_initialState_isIdle() {
        let sut = HotelsViewModel(api: MockAPIClient(), latitude: 0, longitude: 0)
        XCTAssertEqual(sut.state, .idle)
    }

    func test_load_setsResultsOnSuccess() async throws {
        let api = MockAPIClient()
        await api.setSendResult(HotelsResponse(total: 1, hotels: [.twa]))
        let sut = HotelsViewModel(api: api, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(sut.state, .results([.twa]))
    }

    func test_load_setsEmptyStateOnEmptyResults() async throws {
        let api = MockAPIClient()
        await api.setSendResult(HotelsResponse(total: 0, hotels: []))
        let sut = HotelsViewModel(api: api, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(sut.state, .empty)
    }

    func test_load_setsErrorStateOnNetworkError() async throws {
        let api = MockAPIClient()
        await api.setSendFailure(NetworkError.serverError(statusCode: 503))
        let sut = HotelsViewModel(api: api, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(sut.state, .error(.serverError(statusCode: 503)))
    }

    func test_load_passesCoordinatesToEndpoint() async throws {
        let api = MockAPIClient()
        await api.setSendResult(HotelsResponse(total: 1, hotels: [.twa]))
        let sut = HotelsViewModel(api: api, latitude: 40.757, longitude: -73.736)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        let endpoints = await api.capturedEndpoints
        XCTAssertEqual(endpoints.count, 1)
        guard case let .fetchHotels(lat, lng, _, _) = endpoints[0] else {
            return XCTFail("Expected fetchHotels endpoint, got \(endpoints[0])")
        }
        XCTAssertEqual(lat, 40.757)
        XCTAssertEqual(lng, -73.736)
    }

    func test_load_dropsDuplicateHotelsByID() async throws {
        // Same id appearing twice would warn from SwiftUI's ForEach — view
        // model uniques the array before publishing.
        let dup = Hotel.twa
        let api = MockAPIClient()
        await api.setSendResult(HotelsResponse(total: 2, hotels: [.twa, dup]))
        let sut = HotelsViewModel(api: api, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        guard case .results(let hotels) = sut.state else {
            return XCTFail("Expected .results, got \(sut.state)")
        }
        XCTAssertEqual(hotels.count, 1)
    }

    func test_retry_triggersNewLoadAfterError() async throws {
        let api = MockAPIClient()
        await api.setSendFailure(NetworkError.noConnectivity)
        let sut = HotelsViewModel(api: api, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(sut.state, .error(.noConnectivity))

        await api.setSendResult(HotelsResponse(total: 1, hotels: [.twa]))
        sut.retry()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(sut.state, .results([.twa]))
    }
}
