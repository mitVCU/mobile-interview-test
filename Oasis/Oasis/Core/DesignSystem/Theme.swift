import SwiftUI
import UIKit

/// Single source of truth for every visual token in Oasis.
///
/// The design intent is "calm seafoam" — a cool, low-chroma palette that
/// reads as restful rather than energetic. Typography pairs Instrument
/// Serif (display, hero text, prices) with Geist (UI body) and Geist Mono
/// (uppercase eyebrow labels with generous tracking).
///
/// **Colors** are defined in sRGB hex (approximating the design's OKLCH
/// originals) with explicit light/dark variants — every semantic token has
/// both, so dark mode is a free side-effect of using these tokens.
///
/// **Fonts** are referenced by their family names (`Instrument Serif`,
/// `Geist`, `Geist Mono`). When the `.ttf` files are not bundled, SwiftUI
/// falls back to the system fonts in the matching family (New York /
/// SF Pro / SF Mono), which preserves the type hierarchy if not the
/// exact letterforms. To enable pixel-perfect fidelity later: drop the
/// `.ttf` files into `Oasis/Resources/Fonts/` and add an
/// `INFOPLIST_KEY_UIAppFonts` build setting listing them.

// MARK: - Color helpers

extension Color {
    /// Build a `Color` that resolves differently in light vs dark mode.
    /// Uses `UIColor`'s dynamic-provider initialiser so the resolved value
    /// updates live when the user toggles appearance.
    init(light: UInt32, dark: UInt32) {
        self = Color(uiColor: UIColor { traitCollection in
            let value = traitCollection.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red:   CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >>  8) & 0xFF) / 255,
                blue:  CGFloat( value        & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

// MARK: - Semantic colour tokens

extension Color {
    // Surfaces — backdrop → card → muted
    /// Outer "room" backdrop. Slightly darker than `surfacePrimary` so
    /// cards on `surfacePrimary` get a subtle depth pop.
    static let surfaceRoom    = Color(light: 0xE8EDED, dark: 0x0A1019)
    /// Default screen background.
    static let surfacePrimary = Color(light: 0xF2F6F6, dark: 0x121A23)
    /// Card / row background — sits *on* `surfacePrimary`.
    static let surfaceCard    = Color(light: 0xFAFCFD, dark: 0x212833)
    /// Slightly darker variant of `surfaceCard` — used for sunken
    /// secondary surfaces.
    static let surfaceMuted   = Color(light: 0xEEF3F4, dark: 0x282F3A)

    // Text — primary → secondary → muted → faint
    /// Body / display text colour.
    static let textPrimary    = Color(light: 0x293338, dark: 0xEBF5F5)
    /// Slightly softer than `textPrimary` — used for secondary text
    /// that's still readable, not just decorative.
    static let textSecondary  = Color(light: 0x4E5C63, dark: 0xC8D2D6)
    /// Subdued grey — for subtitles, mono eyebrows.
    static let textMuted      = Color(light: 0x848F97, dark: 0x8C969D)
    /// Lowest-emphasis grey — chevrons, dividers in disguise.
    static let textFaint      = Color(light: 0xBFC9CD, dark: 0x66707A)

    // Structure
    /// 1px hairline used for card borders, dividers.
    static let hairline       = Color(light: 0xDDE5E7, dark: 0x2E3640)

    // Accent — seafoam family
    /// Primary seafoam accent (focus rings, key buttons).
    static let accent         = Color(light: 0x66A8A6, dark: 0x73C7C8)
    /// Deeper variant — used for the trailing italic dot after the app
    /// title and for the search field's focused icon.
    static let accentDeep     = Color(light: 0x386F7F, dark: 0x8DD9DA)
    /// Translucent halo around the focused search field. Stored at a
    /// fixed opacity in the asset; views can layer more if needed.
    static let accentGlow     = Color(light: 0xCAE5E6, dark: 0x3A6364)

    // Component-specific
    /// Background for feature chips on hotel cards.
    static let chipBackground = Color(light: 0xEAF3F5, dark: 0x282F3A)

    // Rating pill — tinted seafoam, separate from the accent so it can
    // be tuned without dragging the rest of the palette with it.
    static let ratingBackground = Color(light: 0xE0F0EF, dark: 0x29393B)
    static let ratingBorder     = Color(light: 0xBFD9D7, dark: 0x335456)
    static let ratingText       = Color(light: 0x2A5760, dark: 0xC9EAEA)
    static let ratingDot        = Color(light: 0x408080, dark: 0x73C7C8)
}

// MARK: - Typography

/// Semantic font tokens. All entries scale with Dynamic Type via the
/// `relativeTo:` parameter on `Font.custom`. When the named font isn't
/// bundled, SwiftUI substitutes the matching system family.
enum DesignTypography {

    // Eyebrow labels — Geist Mono, uppercase, tracked. Apply
    // `.textCase(.uppercase)` and `.tracking(...)` at the call site
    // because the design's tracking varies per usage.
    static let eyebrowSmall  = Font.custom("Geist Mono", size: 10, relativeTo: .caption2)
    static let eyebrowMedium = Font.custom("Geist Mono", size: 11, relativeTo: .caption)

    // Display serif — Instrument Serif
    /// App-title scale — used for "Oasis" and the place name on the
    /// hotels screen.
    static let serifHero    = Font.custom("Instrument Serif", size: 52, relativeTo: .largeTitle)
    /// Place row name + the hotels-screen place name secondary scale.
    static let serifDisplay = Font.custom("Instrument Serif", size: 28, relativeTo: .title)
    /// Hotel name inside cards.
    static let serifTitle   = Font.custom("Instrument Serif", size: 21, relativeTo: .title2)
    /// Price.
    static let serifPrice   = Font.custom("Instrument Serif", size: 26, relativeTo: .title2)

    // UI body — Geist
    /// Search field / inline body text.
    static let body         = Font.custom("Geist", size: 16, relativeTo: .body)
    /// Subtitles, secondary descriptive text.
    static let bodySmall    = Font.custom("Geist", size: 13, relativeTo: .footnote)
    /// Chip labels.
    static let chip         = Font.custom("Geist", size: 11, relativeTo: .caption)

    // Mono detail
    static let monoSmall    = Font.custom("Geist Mono", size: 11, relativeTo: .caption)
}

// MARK: - Spacing & radii

/// Five-rung spacing scale. Powers padding, gaps, and inset values across
/// the app. Centralising these keeps visual rhythm consistent.
enum DesignSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
}

/// Corner radii. `large` is the canonical card radius; `pill` is for
/// fully-rounded controls (chips, the rating capsule, the dark CTA button).
enum DesignRadius {
    static let small:  CGFloat = 8
    static let medium: CGFloat = 14
    static let large:  CGFloat = 18
    static let pill:   CGFloat = 999
}

// MARK: - Reusable backgrounds

/// "Room glow" backdrop — radial-gradient highlights baked into a single
/// view, used as a screen background to give Oasis its atmospheric quality.
/// Two diagonal aqua glows on a deeper aqua ground, identical to the
/// design's body background.
struct RoomBackground: View {
    var body: some View {
        ZStack {
            Color.surfaceRoom
            // Top-left aqua glow
            RadialGradient(
                colors: [Color.accent.opacity(0.18), .clear],
                center: UnitPoint(x: 0.2, y: 0),
                startRadius: 0,
                endRadius: 400
            )
            // Bottom-right deeper glow
            RadialGradient(
                colors: [Color.accentDeep.opacity(0.14), .clear],
                center: UnitPoint(x: 0.9, y: 1),
                startRadius: 0,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
    }
}
