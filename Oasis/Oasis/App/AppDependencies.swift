import Foundation

/// Composition root.
///
/// One concrete value (`AppDependencies.live`) wires every protocol slot to a
/// production implementation. Tests construct their own `AppDependencies` by
/// initializing this struct directly with mocks — there is no DI container or
/// service locator to reach around.
protocol AppDependenciesProtocol {
    var httpClient: any HTTPClient { get }
    var placesRepository: any PlacesRepositoryProtocol { get }
    var hotelsRepository: any HotelsRepositoryProtocol { get }
    var searchPlacesUseCase: any SearchPlacesUseCaseProtocol { get }
    var fetchHotelsUseCase: any FetchHotelsUseCaseProtocol { get }
}

struct AppDependencies: AppDependenciesProtocol {
    let httpClient: any HTTPClient
    let placesRepository: any PlacesRepositoryProtocol
    let hotelsRepository: any HotelsRepositoryProtocol
    let searchPlacesUseCase: any SearchPlacesUseCaseProtocol
    let fetchHotelsUseCase: any FetchHotelsUseCaseProtocol

    static let live: AppDependencies = {
        let httpClient = URLSessionHTTPClient()
        let placesRepository = RemotePlacesRepository(client: httpClient)
        let hotelsRepository = RemoteHotelsRepository(client: httpClient)
        return AppDependencies(
            httpClient: httpClient,
            placesRepository: placesRepository,
            hotelsRepository: hotelsRepository,
            searchPlacesUseCase: SearchPlacesUseCase(repository: placesRepository),
            fetchHotelsUseCase: FetchHotelsUseCase(repository: hotelsRepository)
        )
    }()
}
