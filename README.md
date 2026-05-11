# ResortPass iOS Developer Interview Test

> Native iOS implementation of the two-screen ResortPass autocomplete + hotel listings test.
> Architecture documentation will be filled in as the implementation progresses (Phase 8 of the
> TDD plan — see *Architecture* below).

## The Test

This is the technical evaluation for the **Founding iOS Engineer** position at ResortPass.
This is a ground-up native rewrite, so the foundations laid here reflect the kind of decisions
that would be made on day one in the role.

### Delivery

- 5 days from receipt
- One single PR with the full project — Xcode scaffolding plus implementation
- This README explains the architecture, dependency choices, and any known limitations

## Technical Requirements

- **Xcode / Swift / iOS:** Latest stable Xcode + Swift toolchain. Minimum deployment target **iOS 16.0**. Swift 5.9+ (Swift 6 mode welcome but not required).
- **UI Framework:** SwiftUI. UIKit only with clear technical justification (called out in this README).
- **Concurrency:** Swift Concurrency (`async`/`await`, `Task`, `AsyncSequence` where appropriate). Combine acceptable where it is the better tool — e.g. debouncing a text input stream.
- **State Management:** Free choice — pattern must be unidirectional and testable. README explains the choice.
- **Networking:** Free choice — `URLSession` directly or a third-party library. Dependencies are justified in this README.
- **Dependency Injection:** Free choice — manual constructor injection, Factory, Swinject, Resolver, custom property wrapper, etc.
- **Target Devices:** iPhone, both portrait and landscape, latest iOS Simulator. iPad not required.
- **Project Structure:** Swift Package Manager for any external dependencies. CocoaPods discouraged. Project builds out of the box with `git clone` and opening the project.

## Bonus Points

- **Image Caching:** First-load cache, reused on refresh — library or hand-rolled with `URLCache`/`NSCache` are both fine.
- **UI/UX Best Practices:** Organized typography, spacing, colors, corner radii. Design system with semantic colors (light/dark), Dynamic Type support.
- **Testing:** Unit tests around view models, use cases, networking. UI tests not required.
- **Accessibility:** Sensible labels, traits, Dynamic Type behavior on both screens.

## The Task

Two interconnected screens performing API calls and displaying results.

### Screen 1: Autocomplete Search

- Top header with a search bar; main body shows a dynamic list of places returned by the API. Tapping a result navigates to Screen 2.
- **State Handling:** Empty state when no results, error state with a way to retry on API failure.
- **Search Logic:** Pass typed terms as a query parameter.
  - **Debouncing:** New request only 500 ms after last keystroke.
  - **Cancellation:** Previous request cancelled before initiating a new one (structured concurrency `Task` cancellation, or Combine operators).
  - **Loading State:** Indicator in the search bar (e.g. `ProgressView` in the leading position) or another clear cue.

#### API

```
GET https://staging-app.resortpass.com/api/search/places/autocomplete?terms={terms}&limit=10&offset=0
```

Sample item:

```json
{
  "id": 236,
  "name": "Newport Beach, California",
  "type": "city",
  "detailed_type": "city",
  "city_name": "Newport Beach",
  "state_code": "CA",
  "country_code": "US",
  "latitude": 33.6189,
  "longitude": -117.9298,
  "objectID": "Newport Beach, California",
  "queryID": "6bfbd2b0055720ff3a0a13d6a96775bc"
}
```

### Screen 2: Hotel Listings

- Uses latitude/longitude of the place selected on Screen 1.
- Vertical list (e.g. `List` or `LazyVStack` in `ScrollView`). Each row surfaces hotel name, image, rating, and the most relevant product/price information.
- **State Handling:** Empty state, error state with retry, clear loading state.

#### API

```
POST https://staging-app.resortpass.com/api/search/algolia_hotels_v7
```

Body:

```json
{
  "location": { "latitude": 40.757, "longitude": -73.736 },
  "limit": 30,
  "offset": 0
}
```

Sample hotel response (relevant fields):

```json
{
  "id": 1990,
  "name": "TWA Hotel",
  "city_name": "New York",
  "hotel_star": 4,
  "rating": 4.1,
  "reviews": 164,
  "short_desc": "...",
  "desktop_img": "https://assets-staging.resortpass.dev/uploads/image/picture/35445/TWA_pool7.jpg",
  "products": [
    { "id": 3227029, "name": "Day Pass", "price": 50.0, "product_type_name": "Day Pass" }
  ],
  "vibes": { "primary": "Trendy", "secondary": null }
}
```

## Architecture

The app is built bottom-up across 8 TDD phases, each ending with a passing
test suite before the next layer is touched. The full plan lives in
`.claude/plans/we-will-be-make-peaceful-feather.md`.

### Layers

```
View                   SwiftUI – SearchView / HotelsView, design-system tokens
  │
ViewModel              ObservableObject – SearchViewModel, HotelsViewModel
  │                    state machine (idle / loading / results / empty / error)
UseCase                domain seam – SearchPlacesUseCase, FetchHotelsUseCase
  │
Repository             data – RemotePlacesRepository, RemoteHotelsRepository
  │                    (JSONDecoder.api + per-feature Endpoint enum → URLRequest)
HTTPClient             transport – URLSessionHTTPClient
  │                    (URLRequest → Data, status-code / URLError mapping)
URLSession             system
```

### Key choices

- **Pattern: MVVM with a thin Use Case layer.** The use case layer is light
  today (each one delegates to a single repository call) but is the right
  seam for the business rules an evolving app accrues — filtering, history,
  composing multiple data sources — without churning view models. Feature-
  first folder layout (`Features/Search/`, `Features/Hotels/`); cross-cutting
  code lives under `Core/`.

- **State management: `ObservableObject` + `@Published`.** Floor is iOS 16,
  so `@Observable` (iOS 17+) is off the table. The data flow is strictly
  unidirectional: View binds inputs → ViewModel mutates state → View renders.
  ViewModels are `@MainActor` so every state mutation lands on the main thread
  without manual `DispatchQueue.main.async` plumbing.

- **Concurrency: Swift Concurrency end-to-end, Combine only for debouncing.**
  Networking, repositories, use cases, and view-model orchestration are all
  `async`/`await`. The one place Combine earns its keep is debouncing the
  search-text stream — `.debounce(for: 500ms, scheduler: .main)` on
  `$searchText` is more idiomatic for a text-input stream than rolling
  `Task.sleep` ourselves. Each new debounced value cancels the in-flight
  Task before starting a fresh one, so keystroke races never let a stale
  result overwrite a fresh one.

- **Networking: `URLSession` only, no third-party deps.** The `HTTPClient`
  protocol is intentionally thin: `send(_ request: URLRequest) async throws
  -> Data`. Per-feature `Endpoint` enums (e.g. `SearchEndpoint.autocomplete`,
  `HotelsEndpoint.search`) carry their parameters as associated values and
  emit a fully-formed `URLRequest`. The client knows nothing about the API
  shape; the endpoints know nothing about transport. Tests of
  `URLSessionHTTPClient` use a `MockURLProtocol` registered on a per-test
  `URLSession`, so the real validation codepath runs end-to-end without
  network I/O.

- **Decoding: shared `JSONDecoder.api`.** A single `.convertFromSnakeCase`
  decoder lives on a `JSONDecoder` extension and is reused by every
  repository. Models drop almost all `CodingKeys` boilerplate as a result —
  the few that remain are for keys the strategy can't handle.

- **DI: constructor injection + single composition root.** `AppDependencies`
  is a struct with one slot per protocol; `AppDependencies.live` wires the
  concrete implementations. Tests bypass `live` and call `init(...)` directly
  with mock conformances. No DI container, no service locator, no global
  reach-around.

- **Errors: a 5-case `NetworkError`.** `noConnectivity` /
  `clientError(statusCode:)` / `serverError(statusCode:)` / `invalidResponse`
  / `decodingFailed(String)`. The richer cardinality lets the error screen
  show "check your connection" vs. "server is having issues" rather than a
  generic "something went wrong". Both screens always expose a retry button.

- **Image loading + cache: [Nuke](https://github.com/kean/Nuke)** (one third-
  party dependency, added via SPM). The staging API serves hotel images at
  roughly 720×1080 while we display them at ~393×180, so the headline win
  is decode-time downsampling — Nuke's `resize` processor caches a `UIImage`
  sized for the display, cutting peak memory ~10× versus caching the raw
  bitmap. Disk cache survives cold launches (enabled via
  `ImagePipeline.Configuration.withDataCache` in `OasisApp.init`); background
  decoding keeps the `LazyVStack` scroll smooth. Hand-rolling these features
  would be ~150 lines of cache code that's easy to get subtly wrong, and Nuke
  is consistently the fastest SwiftUI image library per its published
  benchmarks. Image loading deliberately bypasses `APIClient` — image URLs
  don't share the staging API's base URL, error model, or `Endpoint` schema.

- **Design system:** Tokens for spacing (`xs / sm / md / lg / xl`), typography
  (semantic `Font` constants that respect Dynamic Type), corner radii, and
  semantic colors backed by system colors so light/dark mode is automatic.

- **Navigation:** `NavigationStack` + `navigationDestination(for: Place.self)`.
  `SearchView` is generic over a `Destination: View` builder, so it has no
  compile-time dependency on `HotelsView` — the composition root in
  `OasisApp` provides the destination factory.

### What I'd do with more time

- Pagination on the hotels list (the API has `limit` / `offset`; today we
  request a single page of 30).
- Surface `queryID` from the autocomplete response on subsequent hotel
  requests for analytics / personalisation (the API supports it).
- Pull-to-refresh on the hotels list and a `refreshable` modifier.
- Snapshot tests on the cards/rows.
- Tune Nuke's pipeline (cost-bounded memory cache size, custom data-cache
  size limit) once we have real device profiling numbers to size against.
- Localise strings.

## Testing

XCTest unit tests cover the layers in isolation:
- **APIClient** via `MockURLProtocol` registered on a per-test `URLSession`
  — exercises the real status-code / `URLError` validation codepath without
  hitting the network.
- **Endpoints** as pure value-type tests of the URL / method / body output.
- **View models** via a mock `APIClient` — exercises debounce timing, task
  cancellation under rapid typing, retry semantics, and the empty/error
  state machine.
- **Decoder helpers** (`JSONDecoder.api`, `LossyArray`, `decodeFlexible`)
  with focused tests on the resilience guarantees they provide.

An opt-in `DecodingStressTests` target hits the real staging API with a
battery of queries (autocomplete + hotels paginated across multiple
locations), decodes the responses, and reports per-probe results including
`LossyArray.droppedCount`. Trigger with `touch /tmp/oasis-run-stress` then
run that suite — the per-probe report lands at `/tmp/oasis-stress-*.log`.

Run everything with `⌘U` in Xcode.

## Running

```
git clone …
open Oasis/Oasis.xcodeproj
⌘R   # run on iPhone Simulator
⌘U   # run all tests
```

No additional setup required — no SPM resolution, no CocoaPods, no Carthage.
