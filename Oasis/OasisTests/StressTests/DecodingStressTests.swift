import XCTest
@testable import Oasis

/// Capture-and-replay stress tests against the live staging API.
///
/// These tests are **opt-in** — they hit the network and would otherwise slow
/// down every `⌘U`. They're skipped unless a marker file exists at
/// `/tmp/oasis-run-stress` (a file flag rather than env var because shell
/// env vars don't propagate into the simulator's test process under
/// `xcodebuild test`).
///
/// Workflow:
///
///     touch /tmp/oasis-run-stress
///     xcodebuild test \
///       -project Oasis/Oasis.xcodeproj \
///       -scheme Oasis \
///       -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.4' \
///       -only-testing:OasisTests/DecodingStressTests
///     cat /tmp/oasis-stress-autocomplete.log /tmp/oasis-stress-hotels.log
///     rm /tmp/oasis-run-stress
///
/// What they exercise:
///   1. A battery of search terms (length variants, casing, diacritics, edge
///      inputs) — surfaces autocomplete-side decoding quirks.
///   2. A grid of (location × page) probes against the hotels endpoint —
///      surfaces tail-of-the-distribution rows that the first page wouldn't.
///
/// What they report:
///   - Per-query / per-location pass/fail.
///   - **Dropped row counts** from `LossyArray`. A non-zero value means the
///     resilience layer is silently dropping rows the model can't parse —
///     the metric we actually care about for "is decoding healthy?"
final class DecodingStressTests: XCTestCase {

    private static var stressEnabled: Bool {
        FileManager.default.fileExists(atPath: "/tmp/oasis-run-stress")
    }

    /// Raw fetch — these tests want to inspect the body bytes themselves
    /// (so they can wrap with `LossyArray` and surface the drop count), not
    /// go through `APIClient`'s decoded path.
    private func fetch(_ request: URLRequest) async throws -> Data {
        let (data, _) = try await URLSession.shared.data(for: request)
        return data
    }

    // MARK: - Autocomplete

    func test_autocomplete_decodesEveryStagingResponse() async throws {
        try XCTSkipUnless(
            Self.stressEnabled,
            "Touch /tmp/oasis-run-stress to enable stress tests."
        )

        let queries: [String] = [
            // Increasing length
            "a", "ab", "abc",
            // Common US cities, varied casing
            "New York", "new york", "NEW YORK",
            "san francisco", "MIAMI", "MiamI",
            "Newport Beach", "Los Angeles", "Chicago",
            "Honolulu", "Las Vegas", "Manhattan",
            // International / multi-word / non-ASCII
            "Hong Kong", "Tokyo", "Paris", "London",
            "Zürich", "São Paulo", "café",
            // Edge inputs
            "12345", "!!!", "  spaced  ",
            "z", "zz", "zzz",
            "United States", "Japan", "Brazil",
        ]

        var summary = StressSummary(label: "Autocomplete")

        for query in queries {
            let request = Endpoint
                .autocompletePlaces(terms: query, limit: 10, offset: 0)
                .urlRequest

            do {
                let data = try await fetch(request)
                // Decode through the LossyArray wrapper directly so we can
                // surface the dropped-count metric.
                let lossy = try JSONDecoder.api.decode(LossyArray<Place>.self, from: data)
                summary.recordSuccess(
                    label: "\"\(query)\"",
                    parsed: lossy.elements.count,
                    dropped: lossy.droppedCount
                )
            } catch {
                summary.recordFailure(label: "\"\(query)\"", error: error)
            }
        }

        summary.emit()
        XCTAssertEqual(summary.failureCount, 0, summary.report())
    }

    // MARK: - Hotels

    func test_hotels_decodesEveryStagingResponse() async throws {
        try XCTSkipUnless(
            Self.stressEnabled,
            "Touch /tmp/oasis-run-stress to enable stress tests."
        )

        let locations: [(name: String, lat: Double, lng: Double)] = [
            ("New York",      40.7128,  -74.0060),
            ("Los Angeles",   34.0522, -118.2437),
            ("Miami",         25.7617,  -80.1918),
            ("Newport Beach", 33.6189, -117.9298),
            ("San Francisco", 37.7749, -122.4194),
            ("Chicago",       41.8781,  -87.6298),
            ("Las Vegas",     36.1699, -115.1398),
            ("Honolulu",      21.3099, -157.8581),
        ]
        let pagesPerLocation = 3

        var summary = StressSummary(label: "Hotels")

        for loc in locations {
            for page in 0..<pagesPerLocation {
                let request = Endpoint
                    .fetchHotels(latitude: loc.lat, longitude: loc.lng, limit: 30, offset: page * 30)
                    .urlRequest

                do {
                    let data = try await fetch(request)
                    // Decode the envelope, then re-wrap the inner array as
                    // LossyArray to recover the dropped-count metric. (The
                    // production `HotelsResponse.init(from:)` already does
                    // lossy decoding but discards the count.)
                    struct Envelope: Decodable {
                        let hotels: LossyArray<Hotel>
                    }
                    let envelope = try JSONDecoder.api.decode(Envelope.self, from: data)
                    summary.recordSuccess(
                        label: "\(loc.name) p\(page)",
                        parsed: envelope.hotels.elements.count,
                        dropped: envelope.hotels.droppedCount
                    )
                } catch {
                    summary.recordFailure(label: "\(loc.name) p\(page)", error: error)
                }
            }
        }

        summary.emit()
        XCTAssertEqual(summary.failureCount, 0, summary.report())
    }
}

// MARK: - Reporter

/// Small accumulator that prints a per-row table plus aggregate totals at
/// the end of a stress run. Kept intentionally simple — no shared state, no
/// concurrency, just a value type that records and renders.
private struct StressSummary {
    struct Row {
        let label: String
        let parsed: Int
        let dropped: Int
        let error: Error?
    }

    let label: String
    private var rows: [Row] = []

    init(label: String) { self.label = label }

    mutating func recordSuccess(label: String, parsed: Int, dropped: Int) {
        rows.append(Row(label: label, parsed: parsed, dropped: dropped, error: nil))
    }

    mutating func recordFailure(label: String, error: Error) {
        rows.append(Row(label: label, parsed: 0, dropped: 0, error: error))
    }

    var failureCount: Int { rows.filter { $0.error != nil }.count }
    var totalParsed: Int  { rows.reduce(0) { $0 + $1.parsed } }
    var totalDropped: Int { rows.reduce(0) { $0 + $1.dropped } }
    var rowsWithDrops: Int { rows.filter { $0.dropped > 0 }.count }

    func report() -> String {
        var lines: [String] = []
        lines.append("")
        lines.append("======== \(label) Stress Summary ========")
        lines.append("Probes:           \(rows.count)")
        lines.append("Whole failures:   \(failureCount)")
        lines.append("Rows parsed:      \(totalParsed)")
        lines.append("Rows dropped:     \(totalDropped)  (across \(rowsWithDrops) probes)")
        lines.append("")
        lines.append("Per-probe:")
        for row in rows {
            if let error = row.error {
                lines.append("  [FAIL] \(row.label) — \(error)")
            } else {
                let dropTag = row.dropped > 0 ? "  (dropped \(row.dropped))" : ""
                lines.append("  [ ok ] \(row.label) — parsed \(row.parsed)\(dropTag)")
            }
        }
        lines.append("=========================================")
        return lines.joined(separator: "\n")
    }

    /// Persist the report to `/tmp/oasis-stress-{label}.log` so it's easy to
    /// recover after `xcodebuild test` (which doesn't pass `print()` output
    /// through to the terminal).
    func emit() {
        let text = report()
        let slug = label.lowercased().replacingOccurrences(of: " ", with: "-")
        let path = "/tmp/oasis-stress-\(slug).log"
        try? text.write(toFile: path, atomically: true, encoding: .utf8)
        // NSLog DOES survive xcodebuild's filtering, unlike `print`.
        NSLog("[Stress] %@ — full report at %@", label, path)
    }
}
