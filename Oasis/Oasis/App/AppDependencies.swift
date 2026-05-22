import Foundation

/// Composition root.
///
/// One concrete value (`AppDependencies.live`) wires every protocol slot to a
/// production implementation. Tests construct their own `AppDependencies` by
/// initializing this struct directly with mocks — there is no DI container or
/// service locator to reach around.
///
/// We expose `apiClient` (the domain-facing seam) but not `httpClient` —
/// nothing outside the composition root needs the raw transport, and hiding
/// it keeps the public surface narrow.
protocol AppDependenciesProtocol: Sendable {
    var apiClient: any APIClient { get }
}

struct AppDependencies: AppDependenciesProtocol, Sendable {
    let apiClient: any APIClient

    static let live: AppDependencies = AppDependencies(
        apiClient: URLSessionAPIClient()
    )
}
