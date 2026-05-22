import OSLog

/// Centralised log categories for the app.
///
/// Using `os.Logger` over `print` gives us:
///   - Subsystem/category filtering in Console.app and `log stream`
///   - Privacy annotations (default-redacted in shipping builds)
///   - Log-level filtering at runtime
///   - Zero-cost when filtered out — `Logger.debug` calls are stripped
///     from the binary's hot path under release optimisation.
extension Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.oasis.Oasis"

    /// Networking-layer events: lossy drop counts, request failures, retries.
    static let networking = Logger(subsystem: subsystem, category: "Networking")
}
