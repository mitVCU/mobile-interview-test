import XCTest
@testable import Oasis

final class DecodeFlexibleTests: XCTestCase {

    private struct Wrapper: Decodable {
        let value: Double?
        let intValue: Int?
        let boolValue: Bool?

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.value     = c.decodeFlexible(Double.self, forKey: .value)
            self.intValue  = c.decodeFlexible(Int.self,    forKey: .intValue)
            self.boolValue = c.decodeFlexible(Bool.self,   forKey: .boolValue)
        }

        private enum CodingKeys: String, CodingKey { case value, intValue, boolValue }
    }

    private func decode(_ json: String) throws -> Wrapper {
        try JSONDecoder().decode(Wrapper.self, from: Data(json.utf8))
    }

    // MARK: - Double

    func test_decodeFlexible_double_acceptsNumber() throws {
        let w = try decode(#"{"value": 40.7128}"#)
        XCTAssertEqual(w.value, 40.7128)
    }

    func test_decodeFlexible_double_acceptsString() throws {
        let w = try decode(#"{"value": "40.7128"}"#)
        XCTAssertEqual(w.value, 40.7128)
    }

    func test_decodeFlexible_double_acceptsIntegerLiteral() throws {
        // JSON has no Int/Double distinction at the type level; `42` decodes
        // fine as Double via the standard decoder.
        let w = try decode(#"{"value": 42}"#)
        XCTAssertEqual(w.value, 42.0)
    }

    func test_decodeFlexible_double_returnsNilForNull() throws {
        let w = try decode(#"{"value": null}"#)
        XCTAssertNil(w.value)
    }

    func test_decodeFlexible_double_returnsNilForMissingKey() throws {
        let w = try decode(#"{}"#)
        XCTAssertNil(w.value)
    }

    func test_decodeFlexible_double_returnsNilForUnparseableString() throws {
        let w = try decode(#"{"value": "not-a-number"}"#)
        XCTAssertNil(w.value)
    }

    func test_decodeFlexible_double_returnsNilForObject() throws {
        let w = try decode(#"{"value": {"nested": true}}"#)
        XCTAssertNil(w.value)
    }

    // MARK: - Int

    func test_decodeFlexible_int_acceptsNumber() throws {
        let w = try decode(#"{"intValue": 4}"#)
        XCTAssertEqual(w.intValue, 4)
    }

    func test_decodeFlexible_int_acceptsString() throws {
        let w = try decode(#"{"intValue": "4"}"#)
        XCTAssertEqual(w.intValue, 4)
    }

    func test_decodeFlexible_int_returnsNilForFractional() throws {
        // Int can't hold 4.5; falls through to String which also fails;
        // returns nil rather than truncating silently.
        let w = try decode(#"{"intValue": 4.5}"#)
        XCTAssertNil(w.intValue)
    }

    // MARK: - Bool

    func test_decodeFlexible_bool_acceptsBoolean() throws {
        let w = try decode(#"{"boolValue": true}"#)
        XCTAssertEqual(w.boolValue, true)
    }

    func test_decodeFlexible_bool_acceptsString() throws {
        let w = try decode(#"{"boolValue": "true"}"#)
        XCTAssertEqual(w.boolValue, true)
    }
}
