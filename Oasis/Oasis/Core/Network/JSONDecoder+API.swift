import Foundation

/// Pre-configured decoder shared by every repository.
///
/// Centralising the strategy here means models can drop most `CodingKeys`
/// boilerplate — `.convertFromSnakeCase` maps `city_name` → `cityName`
/// automatically — while keeping the configuration out of the HTTP client.
extension JSONDecoder {
    static var api: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }
}
