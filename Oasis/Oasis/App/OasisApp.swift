import SwiftUI
import Nuke

@main
struct OasisApp: App {

    /// Single composition root. Concrete protocol implementations are
    /// constructed here and threaded through the view layer.
    private let dependencies: any AppDependenciesProtocol = OasisApp.makeDependencies()

    /// The app's one navigation router. Held as `@StateObject` so its
    /// lifetime tracks the App scene, and injected into the view tree via
    /// `.environmentObject` so any descendant can push routes without
    /// init-parameter threading.
    @StateObject private var router = Router()

    init() {
        configureImagePipeline()
    }

    var body: some Scene {
        WindowGroup {
            // `RouteHost` owns the single `NavigationStack` and maps
            // `Route` cases to destination views. Root content is the
            // search screen; everything else navigates to via the router.
            RouteHost(dependencies: dependencies) {
                SearchView(
                    makeViewModel: { SearchViewModel(api: dependencies.apiClient) }
                )
            }
            .environmentObject(router)
        }
    }

    /// UI-test hook. When launched with `-uiTestStub <scenario>` (one of
    /// `success`, `empty`, `error`), swap the live `APIClient` for an
    /// in-memory stub so XCUITests run deterministically without network.
    /// Falls back to the production wiring in every other build.
    private static func makeDependencies() -> any AppDependenciesProtocol {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let flagIndex = args.firstIndex(of: "-uiTestStub"),
           flagIndex + 1 < args.count,
           let scenario = UITestStubAPIClient.Scenario(rawValue: args[flagIndex + 1]) {
            return AppDependencies(apiClient: UITestStubAPIClient(scenario: scenario))
        }
        #endif
        return AppDependencies.live
    }

    /// Replace Nuke's shared `ImagePipeline` with one that has its
    /// on-disk `DataCache` enabled. The default pipeline relies on
    /// `URLCache` only; switching to `DataCache` is the canonical way
    /// to persist images across launches, which is the whole point
    /// of caching for the hotels list.
    private func configureImagePipeline() {
        ImagePipeline.shared = ImagePipeline(configuration: .withDataCache)
    }
}
