import SwiftUI

@main
struct OasisApp: App {

    /// Single composition root. Every concrete protocol implementation is
    /// constructed here and threaded through the view layer via initializers.
    private let dependencies: any AppDependenciesProtocol = AppDependencies.live

    var body: some Scene {
        WindowGroup {
            // The destination factory keeps `SearchView` decoupled from
            // `HotelsView` — only the composition root knows about both.
            SearchView(
                viewModel: SearchViewModel(useCase: dependencies.searchPlacesUseCase)
            ) { place in
                // `RemotePlacesRepository` filters out coord-less entries
                // before the UI sees them, so force-unwrap here is safe and
                // self-documents the invariant.
                HotelsView(
                    viewModel: HotelsViewModel(
                        useCase: dependencies.fetchHotelsUseCase,
                        latitude: place.latitude!,
                        longitude: place.longitude!
                    )
                )
            }
        }
    }
}
