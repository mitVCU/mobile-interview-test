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

    func test_apiDecoder_isSharedInstance() {
        // Configured once at static-init time and reused — the property's
        // doc comment promises the shared instance, and callers rely on
        // it being cheap to grab repeatedly.
        XCTAssertTrue(JSONDecoder.api === JSONDecoder.api)
    }
}
