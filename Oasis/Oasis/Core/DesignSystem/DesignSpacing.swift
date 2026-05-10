import CoreGraphics

/// Five-rung spacing scale used everywhere the app needs gaps, padding, or
/// inset values. Centralising these means visual rhythm stays consistent and
/// a future redesign updates all surfaces at once.
enum DesignSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
}

/// Corner radii follow the same idea — three sizes to keep things consistent.
enum DesignRadius {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
}
