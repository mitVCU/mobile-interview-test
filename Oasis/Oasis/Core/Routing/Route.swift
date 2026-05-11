import Foundation

/// Exhaustive list of every destination the app can navigate to.
///
/// Adding a screen = add a case here, add a `switch` arm in
/// `RouteHost.destination(for:)`. The compiler enforces exhaustiveness,
/// so a half-wired route can't compile.
///
/// `Hashable` is required because `NavigationStack`'s path is `[Hashable]`.
/// `Sendable` matches the rest of the data layer's posture.
enum Route: Hashable, Sendable {
    /// Hotels-for-place screen. Carries the selected `Place` so the
    /// destination view doesn't have to re-fetch or look it up.
    case hotels(Place)
}
