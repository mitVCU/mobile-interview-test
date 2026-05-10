import SwiftUI

/// Semantic colour tokens. Backed by system colours so light/dark mode
/// transitions are automatic; bespoke brand colours can replace these as
/// the design system matures, with no view-layer changes required.
extension Color {
    static let surfacePrimary   = Color(uiColor: .systemBackground)
    static let surfaceSecondary = Color(uiColor: .secondarySystemBackground)
    static let surfaceTertiary  = Color(uiColor: .tertiarySystemBackground)

    static let textPrimary   = Color(uiColor: .label)
    static let textSecondary = Color(uiColor: .secondaryLabel)
    static let textTertiary  = Color(uiColor: .tertiaryLabel)
}
