import XCTest
@testable import Oasis

final class PlaceTests: XCTestCase {

    func test_decodesFromValidJSON() throws {
        let place = try JSONDecoder.api.decode(Place.self, from: PlaceFixtures.validJSONData)

        XCTAssertEqual(place.id, 236)
        XCTAssertEqual(place.name, "Newport Beach, California")
        XCTAssertEqual(place.cityName, "Newport Beach")
        XCTAssertEqual(place.type, "city")
        XCTAssertEqual(place.latitude, 33.6189)
        XCTAssertEqual(place.longitude, -117.9298)
        XCTAssertEqual(place.stateCode, "CA")
        XCTAssertEqual(place.countryCode, "US")
    }

    func test_decodesGracefullyIgnoresUnmodeledKeys() throws {
        // The fixture contains plenty of keys that aren't modeled
        // (`parent_id`, `objectID`, `queryID`, etc.). `Codable` should ignore
        // them rather than failing — this is the lever that lets us model
        // only the fields the UI actually consumes.
        XCTAssertNoThrow(
            try JSONDecoder.api.decode(Place.self, from: PlaceFixtures.validJSONData)
        )
    }

    func test_decodesArrayFromValidJSON() throws {
        let places = try JSONDecoder.api.decode([Place].self, from: PlaceFixtures.validArrayData)

        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places.first?.id, 236)
    }

    func test_decodes_latitudeAsString() throws {
        // Staging API sometimes returns coords as strings; the decoder should
        // parse them back into `Double` rather than failing the whole row.
        let json = #"""
        {
            "id": 1,
            "name": "Stringy",
            "type": "city",
            "city_name": "Stringy",
            "latitude": "40.7128",
            "longitude": "-74.0060"
        }
        """#
        let place = try JSONDecoder.api.decode(Place.self, from: Data(json.utf8))

        XCTAssertEqual(place.latitude, 40.7128)
        XCTAssertEqual(place.longitude, -74.0060)
    }

    func test_decodes_latitudeAsNull() throws {
        let json = #"""
        {
            "id": 2, "name": "Null", "type": "alias", "city_name": "Null",
            "latitude": null, "longitude": null
        }
        """#
        let place = try JSONDecoder.api.decode(Place.self, from: Data(json.utf8))

        XCTAssertNil(place.latitude)
        XCTAssertNil(place.longitude)
    }

    func test_decodes_latitudeAsUnparseableString_returnsNil() throws {
        // Garbage strings shouldn't blow up — repository will filter the row.
        let json = #"""
        {
            "id": 3, "name": "Garbage", "type": "alias", "city_name": "Garbage",
            "latitude": "not-a-number", "longitude": "also-not"
        }
        """#
        let place = try JSONDecoder.api.decode(Place.self, from: Data(json.utf8))

        XCTAssertNil(place.latitude)
        XCTAssertNil(place.longitude)
    }

    func test_decodingFailsOnMissingRequiredField() {
        // Strip the required `id` field
        let invalid = PlaceFixtures.validJSON.replacingOccurrences(of: "\"id\": 236,", with: "")
        let data = Data(invalid.utf8)

        XCTAssertThrowsError(try JSONDecoder.api.decode(Place.self, from: data)) { error in
            XCTAssertTrue(error is DecodingError)
        }
    }
}
