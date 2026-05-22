import Foundation

/// Top-level envelope returned by `/api/search/algolia_hotels_v7`. We surface
/// only `total` (useful for "X results" hints), the hotel array, and the
/// drop count from lossy decoding; the rest of the response (currency,
/// indexName, hot_spot_hotels, …) isn't displayed and is left out of the model.
///
/// `hotels` is decoded with `LossyArray` so one bad row in a 30-row response
/// doesn't take down the whole listings screen. `droppedHotelsCount` exposes
/// how many rows the lossy layer ate, so the caller can log it rather than
/// pretend everything succeeded.
struct HotelsResponse: Decodable, Equatable, Sendable {
    let total: Int
    let hotels: [Hotel]
    let droppedHotelsCount: Int

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.total = try c.decode(Int.self, forKey: .total)

        // Decode through `LossyArray` directly (rather than the throwaway
        // `decodeLossyArray` convenience) so we can keep the drop count.
        let lossy = try c.decode(LossyArray<Hotel>.self, forKey: .hotels)
        self.hotels = lossy.elements
        self.droppedHotelsCount = lossy.droppedCount
    }

    init(total: Int, hotels: [Hotel], droppedHotelsCount: Int = 0) {
        self.total = total
        self.hotels = hotels
        self.droppedHotelsCount = droppedHotelsCount
    }

    private enum CodingKeys: String, CodingKey {
        case total, hotels
    }
}
