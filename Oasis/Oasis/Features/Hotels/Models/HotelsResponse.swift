import Foundation

/// Top-level envelope returned by `/api/search/algolia_hotels_v7`. We surface
/// only `total` (useful for "X results" hints) and the hotel array; the rest
/// of the response (currency, indexName, hot_spot_hotels, …) isn't displayed
/// and is left out of the model.
///
/// `hotels` is decoded with `decodeLossyArray` so that one bad row in a
/// 30-row response (e.g. a missing required field) doesn't take down the
/// whole listings screen.
struct HotelsResponse: Decodable, Equatable {
    let total: Int
    let hotels: [Hotel]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.total = try c.decode(Int.self, forKey: .total)
        self.hotels = try c.decodeLossyArray(Hotel.self, forKey: .hotels)
    }

    init(total: Int, hotels: [Hotel]) {
        self.total = total
        self.hotels = hotels
    }

    private enum CodingKeys: String, CodingKey {
        case total, hotels
    }
}
