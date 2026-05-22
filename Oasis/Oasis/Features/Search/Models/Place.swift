import Foundation

/// A place returned by `/api/search/places/autocomplete`.
///
/// Only the fields the UI consumes are modeled — `Codable` ignores extra
/// keys, which insulates us from the staging API's inconsistent typing on
/// fields we don't read (`parent_id` comes back as both `Int` and `String`,
/// for example). All `snake_case` JSON fields map to camelCase Swift names
/// automatically via `JSONDecoder.api`'s `.convertFromSnakeCase` strategy.
///
/// Coordinates need a custom decode path because the staging API returns
/// `latitude`/`longitude` as either `Double` or stringified (`"40.7"`); the
/// custom `init(from:)` accepts either form. Rows where the API can't supply
/// coordinates at all are rejected via `DecodingError`, which `LossyArray`
/// then drops at the repository boundary — coordinates are required to call
/// the hotels endpoint, so a coord-less `Place` would be useless downstream.
struct Place: Codable, Equatable, Hashable, Identifiable, Sendable {
    let id: Int
    let name: String
    let type: String
    let cityName: String
    let stateCode: String?
    let countryCode: String?
    let latitude: Double
    let longitude: Double

    /// `"NY, US"`-style label derived from `stateCode` / `countryCode`.
    ///
    /// Stored rather than computed because `PlaceRowView` consumes it on
    /// every body diff (up to 10 rows per autocomplete render), and the
    /// derivation does an array allocation + `compactMap` + `filter` + `join`.
    /// Doing the work once at decode time is cheaper than running it again
    /// for every list redraw.
    ///
    /// This deliberately puts a small piece of presentation logic on the
    /// model — pragmatic for an app this size; a richer codebase would
    /// likely move it to a `PlacePresentation` view-model adapter.
    let displayRegion: String?

    /// Memberwise initializer. Custom `init(from:)` suppresses the synthesized
    /// one, so we declare it explicitly for fixtures and tests.
    init(
        id: Int,
        name: String,
        type: String,
        cityName: String,
        stateCode: String? = nil,
        countryCode: String? = nil,
        latitude: Double,
        longitude: Double
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.cityName = cityName
        self.stateCode = stateCode
        self.countryCode = countryCode
        self.latitude = latitude
        self.longitude = longitude
        self.displayRegion = Self.makeDisplayRegion(stateCode: stateCode, countryCode: countryCode)
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id          = try c.decode(Int.self, forKey: .id)
        self.name        = try c.decode(String.self, forKey: .name)
        self.type        = try c.decode(String.self, forKey: .type)
        self.cityName    = try c.decode(String.self, forKey: .cityName)
        self.stateCode   = try c.decodeIfPresent(String.self, forKey: .stateCode)
        self.countryCode = try c.decodeIfPresent(String.self, forKey: .countryCode)

        // Coordinates are required. They arrive as `Double`, stringified
        // (`"40.7"`), or `null` in the staging API; `decodeFlexible` accepts
        // the first two and returns nil for the rest. A nil here means the
        // row can't reach the hotels endpoint, so we reject the whole
        // `Place` — `LossyArray` swallows the failure at the array boundary.
        guard let latitude = c.decodeFlexible(Double.self, forKey: .latitude) else {
            throw DecodingError.dataCorruptedError(
                forKey: .latitude,
                in: c,
                debugDescription: "latitude is missing or not parseable as Double"
            )
        }
        guard let longitude = c.decodeFlexible(Double.self, forKey: .longitude) else {
            throw DecodingError.dataCorruptedError(
                forKey: .longitude,
                in: c,
                debugDescription: "longitude is missing or not parseable as Double"
            )
        }
        self.latitude = latitude
        self.longitude = longitude
        self.displayRegion = Self.makeDisplayRegion(stateCode: self.stateCode, countryCode: self.countryCode)
    }

    /// `"NY, US"`-style label. Treats empty strings as absent — the staging
    /// API returns `state_code: ""` for some country-scoped rows.
    private static func makeDisplayRegion(stateCode: String?, countryCode: String?) -> String? {
        let parts = [stateCode, countryCode]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }

    private enum CodingKeys: String, CodingKey {
        // No `displayRegion` — it's derived, not on the wire. Synthesised
        // `encode(to:)` uses these keys, so the derived value never appears
        // in encoded output (we never encode `Place` anyway, but this keeps
        // the contract clean).
        case id, name, type, cityName, stateCode, countryCode, latitude, longitude
    }

    /// `Hashable` keyed on `id` only — `Place` is identity-driven, so two
    /// places with the same id are conceptually the same entity. Synthesised
    /// hashing walks all 8 fields; this is dramatically cheaper. `Equatable`
    /// stays synthesised (deep compare) so SwiftUI still detects content
    /// updates for the same id — the `Hashable` contract requires
    /// `a == b ⟹ hash(a) == hash(b)`, not the reverse.
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
