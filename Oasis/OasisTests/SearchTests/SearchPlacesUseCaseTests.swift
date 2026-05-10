import XCTest
@testable import Oasis

final class SearchPlacesUseCaseTests: XCTestCase {

    func test_execute_delegatesToRepositoryWithCorrectTerms() async throws {
        let repo = MockPlacesRepository()
        let sut = SearchPlacesUseCase(repository: repo)

        _ = try await sut.execute(terms: "Newport")

        let captured = await repo.capturedTerms
        XCTAssertEqual(captured, ["Newport"])
    }

    func test_execute_passesDefaultLimitAndOffset() async throws {
        let repo = MockPlacesRepository()
        let sut = SearchPlacesUseCase(repository: repo)

        _ = try await sut.execute(terms: "x")

        let limits = await repo.capturedLimits
        let offsets = await repo.capturedOffsets
        XCTAssertEqual(limits, [10])
        XCTAssertEqual(offsets, [0])
    }

    func test_execute_returnsRepositoryResults() async throws {
        let repo = MockPlacesRepository()
        await repo.setResult(.success([.newport]))
        let sut = SearchPlacesUseCase(repository: repo)

        let places = try await sut.execute(terms: "Newport")

        XCTAssertEqual(places, [.newport])
    }

    func test_execute_propagatesRepositoryErrors() async {
        let repo = MockPlacesRepository()
        await repo.setResult(.failure(NetworkError.serverError(statusCode: 500)))
        let sut = SearchPlacesUseCase(repository: repo)

        do {
            _ = try await sut.execute(terms: "x")
            XCTFail("Expected throw")
        } catch let error as NetworkError {
            XCTAssertEqual(error, .serverError(statusCode: 500))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
