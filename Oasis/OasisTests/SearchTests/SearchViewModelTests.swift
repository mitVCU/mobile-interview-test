import XCTest
@testable import Oasis

@MainActor
final class SearchViewModelTests: XCTestCase {

    // MARK: - Initial state

    func test_initialState_isIdle() {
        let sut = SearchViewModel(api: MockAPIClient())
        XCTAssertEqual(sut.state, .idle)
    }

    // MARK: - Debounced search

    func test_typingAboveThreshold_triggersDebouncedSearch() async throws {
        let api = MockAPIClient()
        await api.setLossyResult([Place.newport])
        let sut = SearchViewModel(api: api, debounceInterval: .milliseconds(20))

        sut.searchText = "Newport"
        try await Task.sleep(for: .milliseconds(200))

        let count = await api.sendLossyArrayCallCount
        XCTAssertEqual(count, 1)
        XCTAssertEqual(sut.state, .results([.newport]))
    }

    func test_typingEmptyOrWhitespace_doesNotCallAPI() async throws {
        let api = MockAPIClient()
        let sut = SearchViewModel(api: api, debounceInterval: .milliseconds(20))

        sut.searchText = "  "
        try await Task.sleep(for: .milliseconds(200))

        let count = await api.sendLossyArrayCallCount
        XCTAssertEqual(count, 0)
        XCTAssertEqual(sut.state, .idle)
    }

    func test_typingSingleCharacter_doesNotTriggerSearch() async throws {
        let api = MockAPIClient()
        let sut = SearchViewModel(api: api, debounceInterval: .milliseconds(20))

        sut.searchText = "a"
        try await Task.sleep(for: .milliseconds(200))

        let count = await api.sendLossyArrayCallCount
        XCTAssertEqual(count, 0)
        XCTAssertEqual(sut.state, .idle)
    }

    func test_deletingBackBelowThreshold_returnsToIdle() async throws {
        let api = MockAPIClient()
        await api.setLossyResult([Place.newport])
        let sut = SearchViewModel(api: api, debounceInterval: .milliseconds(20))

        sut.searchText = "Newport"
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(sut.state, .results([.newport]))

        sut.searchText = "N"
        try await Task.sleep(for: .milliseconds(200))

        XCTAssertEqual(sut.state, .idle)
    }

    func test_rapidTyping_onlyLastSearchUpdatesState() async throws {
        let api = MockAPIClient()
        await api.setDelay(.milliseconds(60))
        await api.setLossyResult([Place.newport])
        let sut = SearchViewModel(api: api, debounceInterval: .milliseconds(10))

        sut.searchText = "Ne"
        try await Task.sleep(for: .milliseconds(15))
        sut.searchText = "New"
        try await Task.sleep(for: .milliseconds(15))
        sut.searchText = "Newp"

        try await Task.sleep(for: .milliseconds(300))

        XCTAssertEqual(sut.state, .results([.newport]))
    }

    func test_emptyResults_setsEmptyState() async throws {
        let api = MockAPIClient()
        await api.setLossyResult([Place]())
        let sut = SearchViewModel(api: api, debounceInterval: .milliseconds(20))

        sut.searchText = "xyz"
        try await Task.sleep(for: .milliseconds(200))

        XCTAssertEqual(sut.state, .empty)
    }

    func test_networkFailure_setsErrorState() async throws {
        let api = MockAPIClient()
        await api.setLossyFailure(NetworkError.noConnectivity)
        let sut = SearchViewModel(api: api, debounceInterval: .milliseconds(20))

        sut.searchText = "Newport"
        try await Task.sleep(for: .milliseconds(200))

        XCTAssertEqual(sut.state, .error(.noConnectivity))
    }

    // MARK: - Retry

    func test_retry_reExecutesLastTerm() async throws {
        let api = MockAPIClient()
        await api.setLossyResult([Place.newport])
        let sut = SearchViewModel(api: api, debounceInterval: .milliseconds(10))

        sut.searchText = "Newport"
        try await Task.sleep(for: .milliseconds(150))

        sut.retry()
        try await Task.sleep(for: .milliseconds(150))

        let count = await api.sendLossyArrayCallCount
        XCTAssertEqual(count, 2)
    }

    func test_retry_withoutPriorSearch_isNoOp() async throws {
        let api = MockAPIClient()
        let sut = SearchViewModel(api: api)

        sut.retry()
        try await Task.sleep(for: .milliseconds(50))

        let count = await api.sendLossyArrayCallCount
        XCTAssertEqual(count, 0)
    }
}
