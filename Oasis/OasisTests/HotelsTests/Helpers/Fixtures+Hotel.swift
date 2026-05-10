import Foundation
@testable import Oasis

extension Hotel {
    static let twa = Hotel(
        id: 1990,
        name: "TWA Hotel",
        cityName: "New York",
        hotelStar: 4,
        rating: 4.1,
        reviews: 164,
        shortDesc: "Provide discuss attention. Until however think top reduce fire.",
        desktopImg: "https://assets-staging.resortpass.dev/uploads/image/picture/35445/TWA_pool7.jpg",
        products: [
            Product(
                id: 3227029,
                name: "Day Pass",
                price: 50.0,
                productTypeName: "Day Pass",
                productCategories: ["Pool"]
            )
        ],
        productCategories: ["Pool"],
        vibes: Vibes(primary: "Trendy", secondary: nil),
        latitude: 40.6457482,
        longitude: -73.7780172
    )
}

enum HotelFixtures {
    /// Trimmed-down sample matching the README payload — only fields the
    /// `Hotel` model actually decodes are required, but extras are kept so
    /// tests confirm the decoder ignores them.
    static let validJSON = #"""
    {
        "active": true,
        "city_name": "New York",
        "country_code": "US",
        "desktop_img": "https://assets-staging.resortpass.dev/uploads/image/picture/35445/TWA_pool7.jpg",
        "hotel_star": 4,
        "id": 1990,
        "latitude": 40.6457482,
        "longitude": -73.7780172,
        "name": "TWA Hotel",
        "objectID": "1990:3227034",
        "product_categories": ["Pool"],
        "products": [
            {
                "availability": "available",
                "id": 3227029,
                "name": "Day Pass",
                "price": 50.0,
                "product_categories": ["Pool"],
                "product_type_id": 2,
                "product_type_name": "Day Pass",
                "product_type_sort_order": 1,
                "quantity": 30,
                "show_currency": false
            },
            {
                "availability": "available",
                "id": 3227030,
                "name": "Cabana",
                "price": 200.0,
                "product_type_name": "Cabana"
            }
        ],
        "rating": 4.1,
        "reviews": 164,
        "short_desc": "Provide discuss attention.",
        "vibes": {
            "primary": "Trendy",
            "secondary": null
        }
    }
    """#

    static let validResponseJSON = """
    {
        "stage": 1,
        "total": 164,
        "pages": 6,
        "page": 0,
        "hits_per_page": 30,
        "offset": 0,
        "limit": 30,
        "queryID": "61273775fca35824ba5f7be382029afc",
        "indexName": "staging_hotels_v3",
        "user_from_usa": true,
        "hot_spot_hotels": [],
        "hotels": [\(validJSON)]
    }
    """

    static var validResponseData: Data { Data(validResponseJSON.utf8) }
    static var validHotelData: Data { Data(validJSON.utf8) }
}
