import Foundation

/// A hotel returned by `/api/search/algolia_hotels_v7`.
///
/// We only model the fields the UI actually surfaces — the API response
/// includes dozens of secondary fields (amenities, geoloc, sort orders) that
/// the decoder ignores. Optional fields are those that may be missing or
/// null in real responses.
///
/// Conformances are intentionally narrow: `Decodable` (we never encode a
/// Hotel back to the API), `Equatable` (for `HotelsState` change detection
/// and SwiftUI view diff), `Identifiable` (for `ForEach`), `Sendable` (the
/// type crosses actor boundaries). No `Hashable` — Hotel is never put in a
/// `Set`, used as a `Dictionary` key, or passed to a `NavigationLink`. The
/// day a hotel-detail screen lands and needs it, add it back then with an
/// id-only `hash(into:)`.
struct Hotel: Decodable, Equatable, Identifiable, Sendable {
    let id: Int
    let name: String
    let cityName: String
    // Quality-metadata fields are nullable in the staging API (observed for
    // hotels with no completed reviews / unverified star rating). Treat as
    // optional and have the UI hide them when missing.
    let hotelStar: Int?
    let rating: Double?
    let reviews: Int?
    let shortDesc: String?
    let desktopImg: String
    let products: [Product]
    let productCategories: [String]
    let vibes: Vibes?
    let latitude: Double
    let longitude: Double

    /// Cheapest product price across the hotel's product list, used for the
    /// "from $X" chip on the card. `nil` when the hotel has no products
    /// (which happens occasionally for listings under maintenance).
    var minimumPrice: Double? {
        products.map(\.price).min()
    }
}

struct Product: Decodable, Equatable, Sendable {
    let id: Int
    let name: String
    let price: Double
    let productTypeName: String?
    let productCategories: [String]?
}

struct Vibes: Decodable, Equatable, Sendable {
    let primary: String?
    let secondary: String?
}
