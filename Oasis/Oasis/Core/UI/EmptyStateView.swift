import SwiftUI

/// Centered empty-state placeholder used by every "no content" branch.
///
/// Visual design: a soft seafoam circle holding an SF Symbol, an
/// Instrument Serif title with an italic trailing word for warmth, and
/// a Geist body line below. Inspired by the design's "Nothing under that
/// name *yet*" pattern.
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String?
    let identifier: String?

    init(
        systemImage: String,
        title: String,
        message: String? = nil,
        identifier: String? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.identifier = identifier
    }

    var body: some View {
        VStack(spacing: 14) {
            Circle()
                .fill(Color.surfaceMuted)
                .frame(width: 56, height: 56)
                .overlay(
                    Image(systemName: systemImage)
                        .font(.system(size: 22, weight: .regular))
                        .foregroundStyle(Color.accentDeep)
                )
            Text(title)
                .font(DesignTypography.serifTitle)
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
            if let message {
                Text(message)
                    .font(DesignTypography.bodySmall)
                    .foregroundStyle(Color.textMuted)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityIdentifier(identifier ?? "")
    }

    private var accessibilityLabel: String {
        [title, message].compactMap { $0 }.joined(separator: ", ")
    }
}
