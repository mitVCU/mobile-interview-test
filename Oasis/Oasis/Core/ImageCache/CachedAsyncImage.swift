import SwiftUI

/// SwiftUI image view backed by `ImageCache`.
///
/// On first appearance we check the cache; on a hit we render the cached
/// `UIImage` synchronously, on a miss we fetch via `URLSession.shared`,
/// store, and render. The fetch is keyed off `url` via `.task(id:)`, so
/// scroll-driven URL changes correctly cancel the previous fetch.
///
/// Image loading deliberately bypasses `HTTPClient` — it doesn't need the
/// 4xx/5xx → typed-error mapping and doesn't share the staging API base URL.
struct CachedAsyncImage<Content: View, Placeholder: View>: View {

    let url: URL?
    let cache: ImageCache
    @ViewBuilder let content: (Image) -> Content
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var image: UIImage?

    init(
        url: URL?,
        cache: ImageCache = .shared,
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.cache = cache
        self.content = content
        self.placeholder = placeholder
    }

    var body: some View {
        Group {
            if let image {
                content(Image(uiImage: image))
            } else {
                placeholder()
            }
        }
        .task(id: url) { await load() }
    }

    private func load() async {
        guard let url else { return }
        let key = url.absoluteString

        if let cached = cache.retrieve(forKey: key) {
            image = cached
            return
        }

        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let loaded = UIImage(data: data),
              !Task.isCancelled else {
            return
        }

        cache.store(loaded, forKey: key)
        image = loaded
    }
}
