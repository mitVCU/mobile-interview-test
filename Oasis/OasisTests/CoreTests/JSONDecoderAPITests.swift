import XCTest
@testable import Oasis

final class JSONDecoderAPITests: XCTestCase {

    private struct Place: Decodable, Equatable {
        let cityName: String
        let countryCode: String
    }

    func test_apiDecoder_convertsSnakeCaseToCamelCase() throws {
        let json = Data(#"{"city_name": "Newport Beach", "country_code": "US"}"#.utf8)

        let decoded = try JSONDecoder.api.decode(Place.self, from: json)

        XCTAssertEqual(decoded, Place(cityName: "Newport Beach", countryCode: "US"))
    }

    func test_apiDecoder_isANewInstanceEachAccess() {
        // Configuring once and mutating is risky; tests rely on getting a
        // fresh, immutable-by-convention decoder each access.
        let a = JSONDecoder.api
        let b = JSONDecoder.api
        XCTAssertFalse(a === b)
    }
}
