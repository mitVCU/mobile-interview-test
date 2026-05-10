import SwiftUI

/// Centered empty-state placeholder used by every "no content" branch in the
/// app. Image is an SF Symbol so it scales with Dynamic Type for free.
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String?

    init(systemImage: String, title: String, message: String? = nil) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
    }

    var body: some View {
        VStack(spacing: DesignSpacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text(title)
                .font(DesignTypography.headline)
                .multilineTextAlignment(.center)
            if let message {
                Text(message)
                    .font(DesignTypography.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(DesignSpacing.lg)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}
