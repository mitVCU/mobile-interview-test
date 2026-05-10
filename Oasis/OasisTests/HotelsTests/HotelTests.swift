import XCTest
@testable import Oasis

final class HotelTests: XCTestCase {

    func test_decodesFromValidJSON() throws {
        let hotel = try JSONDecoder.api.decode(Hotel.self, from: HotelFixtures.validHotelData)

        XCTAssertEqual(hotel.id, 1990)
        XCTAssertEqual(hotel.name, "TWA Hotel")
        XCTAssertEqual(hotel.cityName, "New York")
        XCTAssertEqual(hotel.hotelStar, 4)
        XCTAssertEqual(hotel.rating, 4.1)
        XCTAssertEqual(hotel.reviews, 164)
        XCTAssertEqual(hotel.products.count, 2)
        XCTAssertEqual(hotel.products.first?.name, "Day Pass")
        XCTAssertEqual(hotel.products.first?.price, 50.0)
        XCTAssertEqual(hotel.productCategories, ["Pool"])
    }

    func test_decodesNullableVibesSecondaryAsNil() throws {
        let hotel = try JSONDecoder.api.decode(Hotel.self, from: HotelFixtures.validHotelData)
        XCTAssertEqual(hotel.vibes?.primary, "Trendy")
        XCTAssertNil(hotel.vibes?.secondary)
    }

    func test_minimumPrice_returnsLowestPrice() throws {
        let hotel = try JSONDecoder.api.decode(Hotel.self, from: HotelFixtures.validHotelData)
        // Fixture contains products at $50.00 and $200.00.
        XCTAssertEqual(hotel.minimumPrice, 50.0)
    }

    func test_minimumPrice_returnsNilForEmptyProducts() {
        let hotel = Hotel(
            id: 1,
            name: "x",
            cityName: "x",
            hotelStar: 0,
            rating: 0,
            reviews: 0,
            shortDesc: nil,
            desktopImg: "x",
            products: [],
            productCategories: [],
            vibes: nil,
            latitude: 0,
            longitude: 0
        )
        XCTAssertNil(hotel.minimumPrice)
    }

    func test_hotelsResponse_decodesFromValidJSON() throws {
        let response = try JSONDecoder.api.decode(HotelsResponse.self, from: HotelFixtures.validResponseData)

        XCTAssertEqual(response.total, 164)
        XCTAssertEqual(response.hotels.count, 1)
        XCTAssertEqual(response.hotels.first?.id, 1990)
    }

    func test_decodingFailsOnMissingRequiredField() {
        let invalid = HotelFixtures.validJSON.replacingOccurrences(of: "\"id\": 1990,", with: "")
        let data = Data(invalid.utf8)

        XCTAssertThrowsError(try JSONDecoder.api.decode(Hotel.self, from: data)) { error in
            XCTAssertTrue(error is DecodingError)
        }
    }
}
