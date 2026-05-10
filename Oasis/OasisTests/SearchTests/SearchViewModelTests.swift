import XCTest
@testable import Oasis

@MainActor
final class SearchViewModelTests: XCTestCase {

    // MARK: - Initial state

    func test_initialState_isIdle() {
        let sut = SearchViewModel(useCase: MockSearchPlacesUseCase())
        XCTAssertEqual(sut.state, .idle)
    }

    // MARK: - performSearch (direct, bypasses debounce)

    func test_performSearch_setsResultsOnSuccess() async {
        let mock = MockSearchPlacesUseCase()
        await mock.setResult(.success([.newport]))
        let sut = SearchViewModel(useCase: mock)

        await sut.performSearch("Newport")

        XCTAssertEqual(sut.state, .results([.newport]))
    }

    func test_performSearch_setsEmptyOnEmptyResults() async {
        let mock = MockSearchPlacesUseCase()
        await mock.setResult(.success([]))
        let sut = SearchViewModel(useCase: mock)

        await sut.performSearch("xyz")

        XCTAssertEqual(sut.state, .empty)
    }

    func test_performSearch_setsErrorOnNetworkError() async {
        let mock = MockSearchPlacesUseCase()
        await mock.setResult(.failure(NetworkError.noConnectivity))
        let sut = SearchViewModel(useCase: mock)

        await sut.performSearch("x")

        XCTAssertEqual(sut.state, .error(.noConnectivity))
    }

    func test_performSearch_setsLoadingDuringInFlightCall() async {
        let mock = MockSearchPlacesUseCase()
        await mock.setDelay(.milliseconds(80))
        let sut = SearchViewModel(useCase: mock)

        let task = Task { await sut.performSearch("x") }

        // Yield a few times so performSearch can set state to .loading and
        // park inside the mock's `Task.sleep`.
        for _ in 0..<5 { await Task.yield() }

        XCTAssertEqual(sut.state, .loading)

        await task.value
    }

    // MARK: - Debounce pipeline

    func test_typingNonEmptyText_triggersDebouncedSearch() async throws {
        let mock = MockSearchPlacesUseCase()
        await mock.setResult(.success([.newport]))
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(20))

        sut.searchText = "Newport"
        try await Task.sleep(for: .milliseconds(200))

        let captured = await mock.capturedTerms
        XCTAssertEqual(captured, ["Newport"])
        XCTAssertEqual(sut.state, .results([.newport]))
    }

    func test_typingEmptyString_setsIdleAndDoesNotCallUseCase() async throws {
        let mock = MockSearchPlacesUseCase()
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(20))

        sut.searchText = "  "  // whitespace-only
        try await Task.sleep(for: .milliseconds(200))

        let count = await mock.executeCallCount
        XCTAssertEqual(count, 0)
        XCTAssertEqual(sut.state, .idle)
    }

    func test_typingSingleCharacter_doesNotTriggerSearch() async throws {
        // Below the 2-char threshold — should not fire a request.
        let mock = MockSearchPlacesUseCase()
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(20))

        sut.searchText = "a"
        try await Task.sleep(for: .milliseconds(200))

        let count = await mock.executeCallCount
        XCTAssertEqual(count, 0)
        XCTAssertEqual(sut.state, .idle)
    }

    func test_typingTwoCharacters_triggersSearch() async throws {
        // At threshold — should fire.
        let mock = MockSearchPlacesUseCase()
        await mock.setResult(.success([.newport]))
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(20))

        sut.searchText = "NY"
        try await Task.sleep(for: .milliseconds(200))

        let terms = await mock.capturedTerms
        XCTAssertEqual(terms, ["NY"])
    }

    func test_typingPaddedSingleCharacter_doesNotTriggerSearch() async throws {
        // Trim happens before length check — "  a  " becomes "a", 1 char.
        let mock = MockSearchPlacesUseCase()
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(20))

        sut.searchText = "  a  "
        try await Task.sleep(for: .milliseconds(200))

        let count = await mock.executeCallCount
        XCTAssertEqual(count, 0)
    }

    func test_deletingBackToBelowThreshold_returnsToIdle() async throws {
        // User searches, gets results, deletes back to 1 char → state should
        // drop to .idle and previous results should clear from the UI.
        let mock = MockSearchPlacesUseCase()
        await mock.setResult(.success([.newport]))
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(20))

        sut.searchText = "Newport"
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(sut.state, .results([.newport]))

        sut.searchText = "N"
        try await Task.sleep(for: .milliseconds(200))

        XCTAssertEqual(sut.state, .idle)
    }

    func test_whitespaceOnlyChange_doesNotFireExtraSearch() async throws {
        // Typing "abc" then adding trailing whitespace should not trigger
        // a second API call — `removeDuplicates` after trim filters it.
        let mock = MockSearchPlacesUseCase()
        await mock.setResult(.success([.newport]))
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(20))

        sut.searchText = "abc"
        try await Task.sleep(for: .milliseconds(150))
        sut.searchText = "abc   "
        try await Task.sleep(for: .milliseconds(200))

        let count = await mock.executeCallCount
        XCTAssertEqual(count, 1)
    }

    func test_rapidTyping_onlyLastSearchUpdatesState() async throws {
        let mock = MockSearchPlacesUseCase()
        await mock.setDelay(.milliseconds(60))
        await mock.setResult(.success([.newport]))
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(10))

        // Drive a sequence of changes faster than the network call duration.
        sut.searchText = "N"
        try await Task.sleep(for: .milliseconds(15))
        sut.searchText = "Ne"
        try await Task.sleep(for: .milliseconds(15))
        sut.searchText = "New"

        // Long enough for the final call to complete.
        try await Task.sleep(for: .milliseconds(300))

        let captured = await mock.capturedTerms
        XCTAssertEqual(captured.last, "New")
        XCTAssertEqual(sut.state, .results([.newport]))
    }

    // MARK: - Retry

    func test_retry_reExecutesMostRecentTerm() async throws {
        let mock = MockSearchPlacesUseCase()
        await mock.setResult(.success([.newport]))
        let sut = SearchViewModel(useCase: mock, debounceInterval: .milliseconds(10))

        sut.searchText = "Newport"
        try await Task.sleep(for: .milliseconds(150))

        sut.retry()
        try await Task.sleep(for: .milliseconds(150))

        let captured = await mock.capturedTerms
        XCTAssertEqual(captured, ["Newport", "Newport"])
    }

    func test_retry_withoutPriorSearch_isNoOp() async throws {
        let mock = MockSearchPlacesUseCase()
        let sut = SearchViewModel(useCase: mock)

        sut.retry()
        try await Task.sleep(for: .milliseconds(50))

        let count = await mock.executeCallCount
        XCTAssertEqual(count, 0)
    }
}
