import Foundation

extension Sequence {
    /// Returns the elements in their original order, with any subsequent
    /// occurrence of an element sharing a key with an earlier element
    /// removed. The first occurrence wins.
    ///
    /// Used at the data-source boundary to absorb API quirks where the
    /// staging endpoints occasionally return multiple rows with the same
    /// `id` (e.g. a `Place` indexed as both a `city` and a `city_alias`).
    /// SwiftUI's `ForEach` requires unique ids; duplicates render
    /// unpredictably and emit a runtime warning. Dropping the duplicates
    /// is harmless — same id implies same coordinates and the same
    /// downstream behaviour.
    func uniqued<Key: Hashable>(by key: (Element) -> Key) -> [Element] {
        var seen: Set<Key> = []
        return filter { seen.insert(key($0)).inserted }
    }
}
