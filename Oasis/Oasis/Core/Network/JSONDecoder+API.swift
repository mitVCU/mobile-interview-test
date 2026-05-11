import Foundation

/// Pre-configured decoder shared by every caller. **Single instance** —
/// previous incarnation was a computed property that allocated a fresh
/// `JSONDecoder` on every access, which both wasted work and undermined the
/// intent ("the *shared* API decoder").
///
/// `JSONDecoder` is documented as thread-safe for `decode(_:from:)` once
/// configuration is complete; we configure once at static-init time and never
/// mutate again, so sharing a single instance across concurrent requests
/// is safe.
extension JSONDecoder {
    static let api: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()
}
