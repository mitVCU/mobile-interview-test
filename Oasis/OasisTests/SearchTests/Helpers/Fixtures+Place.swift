import Foundation
@testable import Oasis

extension Place {
    static let newport = Place(
        id: 236,
        name: "Newport Beach, California",
        type: "city",
        cityName: "Newport Beach",
        stateCode: "CA",
        countryCode: "US",
        latitude: 33.6189,
        longitude: -117.9298
    )
}

enum PlaceFixtures {
    static let validJSON = #"""
    {
        "id": 236,
        "name": "Newport Beach, California",
        "type": "city",
        "detailed_type": "city",
        "url": "/hotel-day-passes/Newport-Beach-236",
        "parent_id": 4,
        "parent_type": "state",
        "state_code": "CA",
        "country_code": "US",
        "city_name": "Newport Beach",
        "latitude": 33.6189,
        "longitude": -117.9298,
        "distance_search_only": false,
        "indexName": "staging_locations",
        "objectID": "Newport Beach, California",
        "queryID": "6bfbd2b0055720ff3a0a13d6a96775bc"
    }
    """#

    static var validJSONData: Data { Data(validJSON.utf8) }
    static var validArrayData: Data { Data("[\(validJSON)]".utf8) }
}
