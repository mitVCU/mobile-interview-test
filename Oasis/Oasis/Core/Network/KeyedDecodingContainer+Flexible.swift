import Foundation

extension KeyedDecodingContainer {
    /// Decode a value that may arrive as `T` *or* as a `String` representing `T`.
    ///
    /// The staging API serializes some scalar fields inconsistently —
    /// `latitude` shows up as both `40.7` and `"40.7"` across rows. Calling
    /// `decodeFlexible` lets a single property accept either form without
    /// blowing up the row decode.
    ///
    /// Returns `nil` when:
    ///   - the key is missing,
    ///   - the value is `null`,
    ///   - the value is the wrong type *and* not a `String`,
    ///   - the value is a `String` that doesn't parse to `T`.
    ///
    /// Constraint `LosslessStringConvertible` is what makes the String fallback
    /// generic — it gives us `Double("40.7")`, `Int("4")`, `Bool("true")`, etc.
    func decodeFlexible<T: LosslessStringConvertible & Decodable>(
        _ type: T.Type,
        forKey key: Key
    ) -> T? {
        if let value = try? decodeIfPresent(T.self, forKey: key) {
            return value
        }
        if let string = try? decodeIfPresent(String.self, forKey: key) {
            return T(string)
        }
        return nil
    }
}
