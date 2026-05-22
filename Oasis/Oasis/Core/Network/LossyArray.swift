import Foundation

/// Decodable wrapper that decodes an array element-by-element and skips any
/// element whose decode throws.
///
/// The motivating failure mode: the staging API regularly serves responses
/// where one bad row (e.g. `hotels[16].hotel_star == null` with our model
/// expecting non-null Int) takes the entire 30-row response down. With
/// `LossyArray`, the bad row is silently dropped and the user still sees the
/// other 29.
///
/// The trade-off is real: schema regressions degrade quietly. Pair this with
/// observability (`[DEBUG]` logs today; structured logging in production) so
/// that a sudden spike in skipped elements is visible.
struct LossyArray<Element: Decodable & Sendable>: Decodable, Sendable {

    let elements: [Element]
    /// Number of array slots that failed to decode and were skipped. A non-zero
    /// value means the API returned rows our model couldn't parse — useful for
    /// observability/stress reporting so the resilience layer doesn't become
    /// a silent black hole.
    let droppedCount: Int

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var result: [Element] = []
        var dropped = 0
        result.reserveCapacity(container.count ?? 0)

        while !container.isAtEnd {
            do {
                let element = try container.decode(Element.self)
                result.append(element)
            } catch {
                // Element decode failed. JSONDecoder's unkeyed container does
                // not advance on a failed decode, so we must explicitly
                // consume the slot via a placeholder whose synthesised
                // `init(from:)` reads nothing and therefore accepts any JSON.
                _ = try container.decode(SkipPlaceholder.self)
                dropped += 1
            }
        }

        self.elements = result
        self.droppedCount = dropped
    }

    private struct SkipPlaceholder: Decodable {}
}

extension JSONDecoder {
    /// Top-level convenience: decode `[T]` lossily from raw `Data`.
    /// Use this when the response root is an array (e.g. `/places/autocomplete`).
    func decodeLossyArray<T: Decodable & Sendable>(of type: T.Type, from data: Data) throws -> [T] {
        try decode(LossyArray<T>.self, from: data).elements
    }
}

extension KeyedDecodingContainer {
    /// Nested-array convenience for `init(from:)` implementations that need
    /// to decode an array property without one bad element killing the
    /// whole parent.
    func decodeLossyArray<T: Decodable & Sendable>(_ type: T.Type, forKey key: Key) throws -> [T] {
        try decode(LossyArray<T>.self, forKey: key).elements
    }
}
