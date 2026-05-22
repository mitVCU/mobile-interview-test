import SwiftUI

/// Owns the single app `NavigationStack` and maps `Route` cases to views.
///
/// Wrap the root content in `RouteHost`; everything below it can navigate
/// by appending to `router.path` (via `NavigationLink(value: Route.xyz)` or
/// `router.push(.xyz)`).
///
/// The route → view mapping lives in **one place** (`destination(for:)`
/// below). Adding a screen = add a `Route` case + a `switch` arm. The
/// compiler enforces exhaustiveness, so it's impossible to land a route
/// without rendering it.
///
/// The host receives `AppDependenciesProtocol` directly because the
/// destination views need `apiClient` to build their view-models. The
/// dependencies stay value-typed; the router stays separate (injected
/// from the environment).
struct RouteHost<Content: View>: View {

    let dependencies: any AppDependenciesProtocol
    @ViewBuilder let content: () -> Content

    @EnvironmentObject private var router: Router

    var body: some View {
        NavigationStack(path: $router.path) {
            content()
                .navigationDestination(for: Route.self) { route in
                    destination(for: route)
                }
        }
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .hotels(let place):
            HotelsView(
                place: place,
                makeViewModel: {
                    HotelsViewModel(
                        api: dependencies.apiClient,
                        latitude: place.latitude,
                        longitude: place.longitude
                    )
                }
            )
        }
    }
}
