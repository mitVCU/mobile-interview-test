import SwiftUI

/// Semantic font tokens. All entries are `Font.system(_:design:)` based, so
/// they automatically respect Dynamic Type — users with larger text settings
/// get scaled type without anything else changing in the views.
enum DesignTypography {
    static let largeTitle = Font.largeTitle.weight(.bold)
    static let title      = Font.title2.weight(.semibold)
    static let headline   = Font.headline
    static let body       = Font.body
    static let footnote   = Font.footnote
    static let caption    = Font.caption
}
