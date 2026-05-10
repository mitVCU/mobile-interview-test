import UIKit

/// Memory-only image cache backed by `NSCache`. Keyed by absolute URL string.
///
/// Why not `URLCache`? `URLCache` ties caching to `URLRequest`/`URLSession`
/// and hands back `Data`; we want decoded `UIImage` instances ready to render
/// without an extra decode pass on every list scroll. `NSCache` also has
/// built-in cost-/count-based eviction and reacts to memory pressure, both of
/// which we lean on. Persisting to disk is out of scope — relaunching the
/// app will re-download, which is acceptable for the listing screen.
final class ImageCache {

    static let shared = ImageCache()

    private let cache = NSCache<NSString, UIImage>()

    init() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
    }

    func store(_ image: UIImage, forKey key: String) {
        cache.setObject(image, forKey: key as NSString)
    }

    func retrieve(forKey key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func removeAll() {
        cache.removeAllObjects()
    }

    @objc private func handleMemoryWarning() {
        cache.removeAllObjects()
    }
}
