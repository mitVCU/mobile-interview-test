import XCTest
@testable import Oasis

final class FetchHotelsUseCaseTests: XCTestCase {

    func test_execute_delegatesToRepositoryWithCorrectCoordinates() async throws {
        let repo = MockHotelsRepository()
        let sut = FetchHotelsUseCase(repository: repo)

        _ = try await sut.execute(latitude: 40.757, longitude: -73.736)

        let lats = await repo.capturedLatitudes
        let lngs = await repo.capturedLongitudes
        XCTAssertEqual(lats, [40.757])
        XCTAssertEqual(lngs, [-73.736])
    }

    func test_execute_passesDefaultLimitAndOffset() async throws {
        let repo = MockHotelsRepository()
        let sut = FetchHotelsUseCase(repository: repo)

        _ = try await sut.execute(latitude: 0, longitude: 0)

        let limits = await repo.capturedLimits
        let offsets = await repo.capturedOffsets
        XCTAssertEqual(limits, [30])
        XCTAssertEqual(offsets, [0])
    }

    func test_execute_returnsRepositoryResults() async throws {
        let repo = MockHotelsRepository()
        await repo.setResult(.success([.twa]))
        let sut = FetchHotelsUseCase(repository: repo)

        let hotels = try await sut.execute(latitude: 0, longitude: 0)

        XCTAssertEqual(hotels, [.twa])
    }

    func test_execute_propagatesRepositoryErrors() async {
        let repo = MockHotelsRepository()
        await repo.setResult(.failure(NetworkError.noConnectivity))
        let sut = FetchHotelsUseCase(repository: repo)

        do {
            _ = try await sut.execute(latitude: 0, longitude: 0)
            XCTFail("Expected throw")
        } catch let error as NetworkError {
            XCTAssertEqual(error, .noConnectivity)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
