import XCTest
@testable import Oasis

@MainActor
final class HotelsViewModelTests: XCTestCase {

    func test_initialState_isIdle() {
        let sut = HotelsViewModel(
            useCase: MockFetchHotelsUseCase(),
            latitude: 0,
            longitude: 0
        )
        XCTAssertEqual(sut.state, .idle)
    }

    func test_load_setsResultsOnSuccess() async throws {
        let mock = MockFetchHotelsUseCase()
        await mock.setResult(.success([.twa]))
        let sut = HotelsViewModel(useCase: mock, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(sut.state, .results([.twa]))
    }

    func test_load_setsEmptyStateOnEmptyResults() async throws {
        let mock = MockFetchHotelsUseCase()
        await mock.setResult(.success([]))
        let sut = HotelsViewModel(useCase: mock, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(sut.state, .empty)
    }

    func test_load_setsErrorStateOnNetworkError() async throws {
        let mock = MockFetchHotelsUseCase()
        await mock.setResult(.failure(NetworkError.serverError(statusCode: 503)))
        let sut = HotelsViewModel(useCase: mock, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(sut.state, .error(.serverError(statusCode: 503)))
    }

    func test_load_setsLoadingStateImmediately() async {
        let mock = MockFetchHotelsUseCase()
        await mock.setDelay(.milliseconds(80))
        let sut = HotelsViewModel(useCase: mock, latitude: 0, longitude: 0)

        sut.load()
        for _ in 0..<5 { await Task.yield() }

        XCTAssertEqual(sut.state, .loading)
    }

    func test_load_doesNotCallUseCaseTwiceIfAlreadyLoading() async throws {
        let mock = MockFetchHotelsUseCase()
        await mock.setDelay(.milliseconds(150))
        let sut = HotelsViewModel(useCase: mock, latitude: 0, longitude: 0)

        sut.load()
        // Yield so the in-flight Task has set state to .loading before the second call.
        for _ in 0..<5 { await Task.yield() }
        sut.load()

        try await Task.sleep(for: .milliseconds(300))

        let count = await mock.executeCallCount
        XCTAssertEqual(count, 1)
    }

    func test_load_passesCoordinatesThrough() async throws {
        let mock = MockFetchHotelsUseCase()
        await mock.setResult(.success([.twa]))
        let sut = HotelsViewModel(useCase: mock, latitude: 40.757, longitude: -73.736)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))

        let lats = await mock.capturedLatitudes
        let lngs = await mock.capturedLongitudes
        XCTAssertEqual(lats, [40.757])
        XCTAssertEqual(lngs, [-73.736])
    }

    func test_retry_triggersNewLoadAfterError() async throws {
        let mock = MockFetchHotelsUseCase()
        await mock.setResult(.failure(NetworkError.noConnectivity))
        let sut = HotelsViewModel(useCase: mock, latitude: 0, longitude: 0)

        sut.load()
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(sut.state, .error(.noConnectivity))

        await mock.setResult(.success([.twa]))
        sut.retry()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(sut.state, .results([.twa]))
    }
}
