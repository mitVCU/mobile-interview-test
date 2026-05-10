import Foundation

/// A place returned by `/api/search/places/autocomplete`.
///
/// Only the fields the UI consumes are modeled — `Codable` ignores extra
/// keys, which insulates us from the staging API's inconsistent typing on
/// fields we don't read (`parent_id` comes back as both `Int` and `String`,
/// for example). All `snake_case` JSON fields map to camelCase Swift names
/// automatically via `JSONDecoder.api`'s `.convertFromSnakeCase` strategy.
///
/// Coordinates need a custom decode path because the staging API also returns
/// `latitude`/`longitude` as either `Double` or stringified (`"40.7"`); the
/// custom `init(from:)` accepts either form.
struct Place: Codable, Equatable, Hashable, Identifiable {
    let id: Int
    let name: String
    let type: String
    let cityName: String
    let stateCode: String?
    let countryCode: String?
    // Coordinates can be `null` in the staging API (observed for city-alias
    // entries that point to other listings). The repository filters those
    // out before they reach the UI, so any `Place` rendered by the app is
    // guaranteed to have non-nil coordinates.
    let latitude: Double?
    let longitude: Double?

    /// Memberwise initializer. Custom `init(from:)` suppresses the
    /// synthesized one, so we declare it explicitly for fixtures and tests.
    init(
        id: Int,
        name: String,
        type: String,
        cityName: String,
        stateCode: String? = nil,
        countryCode: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.cityName = cityName
        self.stateCode = stateCode
        self.countryCode = countryCode
        self.latitude = latitude
        self.longitude = longitude
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id          = try c.decode(Int.self, forKey: .id)
        self.name        = try c.decode(String.self, forKey: .name)
        self.type        = try c.decode(String.self, forKey: .type)
        self.cityName    = try c.decode(String.self, forKey: .cityName)
        self.stateCode   = try c.decodeIfPresent(String.self, forKey: .stateCode)
        self.countryCode = try c.decodeIfPresent(String.self, forKey: .countryCode)
        // Coordinates are flaky in the staging API — sometimes Double,
        // sometimes a quoted String, sometimes null. `decodeFlexible`
        // accepts any of those without throwing.
        self.latitude    = c.decodeFlexible(Double.self, forKey: .latitude)
        self.longitude   = c.decodeFlexible(Double.self, forKey: .longitude)
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, type, cityName, stateCode, countryCode, latitude, longitude
    }
}
