import XCTest
@testable import Oasis

final class LossyArrayTests: XCTestCase {

    private struct Item: Decodable, Equatable {
        let id: Int
        let name: String
    }

    // MARK: - Top-level array convenience

    func test_decodeLossyArray_returnsAllElementsWhenAllValid() throws {
        let json = #"[{"id":1,"name":"a"},{"id":2,"name":"b"}]"#

        let result = try JSONDecoder().decodeLossyArray(of: Item.self, from: Data(json.utf8))

        XCTAssertEqual(result, [Item(id: 1, name: "a"), Item(id: 2, name: "b")])
    }

    func test_lossyArray_reportsZeroDroppedWhenAllValid() throws {
        let json = #"[{"id":1,"name":"a"},{"id":2,"name":"b"}]"#

        let lossy = try JSONDecoder().decode(LossyArray<Item>.self, from: Data(json.utf8))

        XCTAssertEqual(lossy.elements.count, 2)
        XCTAssertEqual(lossy.droppedCount, 0)
    }

    func test_decodeLossyArray_skipsInvalidElements() throws {
        // Middle element is missing the required `name` field.
        let json = #"""
        [
            {"id": 1, "name": "a"},
            {"id": 2},
            {"id": 3, "name": "c"}
        ]
        """#

        let result = try JSONDecoder().decodeLossyArray(of: Item.self, from: Data(json.utf8))

        XCTAssertEqual(result, [Item(id: 1, name: "a"), Item(id: 3, name: "c")])
    }

    func test_lossyArray_reportsDroppedCountForInvalidElements() throws {
        let json = #"""
        [
            {"id": 1, "name": "a"},
            {"id": 2},
            "raw string",
            {"id": 3, "name": "c"}
        ]
        """#

        let lossy = try JSONDecoder().decode(LossyArray<Item>.self, from: Data(json.utf8))

        XCTAssertEqual(lossy.elements.count, 2)
        XCTAssertEqual(lossy.droppedCount, 2)
    }

    func test_decodeLossyArray_skipsHeterogeneousElements() throws {
        // Mix of objects, primitives, and arrays — the structurally wrong
        // entries should be dropped without affecting the rest.
        let json = #"""
        [
            {"id": 1, "name": "a"},
            "a string",
            42,
            ["nested"],
            {"id": 2, "name": "b"}
        ]
        """#

        let result = try JSONDecoder().decodeLossyArray(of: Item.self, from: Data(json.utf8))

        XCTAssertEqual(result, [Item(id: 1, name: "a"), Item(id: 2, name: "b")])
    }

    func test_decodeLossyArray_returnsEmptyWhenAllInvalid() throws {
        let json = #"["a","b","c"]"#

        let result = try JSONDecoder().decodeLossyArray(of: Item.self, from: Data(json.utf8))

        XCTAssertEqual(result, [])
    }

    func test_decodeLossyArray_returnsEmptyForEmptyInput() throws {
        let result = try JSONDecoder().decodeLossyArray(of: Item.self, from: Data("[]".utf8))
        XCTAssertEqual(result, [])
    }

    func test_decodeLossyArray_throwsOnMalformedRoot() {
        // Root isn't an array — should still throw (this isn't a per-element
        // failure, it's the whole structure being wrong).
        XCTAssertThrowsError(
            try JSONDecoder().decodeLossyArray(of: Item.self, from: Data("not json".utf8))
        )
    }

    // MARK: - Nested-array helper on KeyedDecodingContainer

    private struct Envelope: Decodable, Equatable {
        let total: Int
        let items: [Item]

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.total = try c.decode(Int.self, forKey: .total)
            self.items = try c.decodeLossyArray(Item.self, forKey: .items)
        }

        private enum CodingKeys: String, CodingKey { case total, items }
    }

    func test_keyedDecodeLossyArray_skipsInvalidNestedElements() throws {
        let json = #"""
        {
            "total": 3,
            "items": [
                {"id": 1, "name": "a"},
                {"id": 2},
                {"id": 3, "name": "c"}
            ]
        }
        """#

        let envelope = try JSONDecoder().decode(Envelope.self, from: Data(json.utf8))

        XCTAssertEqual(envelope.total, 3)
        XCTAssertEqual(envelope.items, [Item(id: 1, name: "a"), Item(id: 3, name: "c")])
    }
}
