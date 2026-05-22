import SwiftUI

/// Autocomplete-search screen.
///
/// Visual design: pale aqua backdrop, Instrument Serif "Oasis." title with
/// a deep-teal italic period, mono eyebrow above the title, search field
/// with a seafoam focus ring, and a list of typographic place rows below.
///
/// `SearchView` is route-agnostic — the surrounding `RouteHost` owns the
/// `NavigationStack` and maps `Route` cases to destinations. The view just
/// pushes routes (`NavigationLink(value: Route.hotels(place))`) and lets
/// the bound `Router` reflect them on the stack.
struct SearchView: View {

    @StateObject private var viewModel: SearchViewModel

    @FocusState private var searchFieldFocused: Bool

    init(makeViewModel: @escaping () -> SearchViewModel) {
        _viewModel = StateObject(wrappedValue: makeViewModel())
    }

    var body: some View {
        ZStack {
            RoomBackground()
            VStack(alignment: .leading, spacing: 0) {
                header
                searchBar
                content
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Derived state

    private var isLoading: Bool {
        viewModel.state == .loading
    }

    // MARK: - Header — eyebrow + "Oasis."

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("A CALM PLACE TO STAY")
                .font(DesignTypography.eyebrowSmall)
                .tracking(2.2)
                .foregroundStyle(Color.textMuted)
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text("Oasis")
                    .font(DesignTypography.serifHero)
                    .foregroundStyle(Color.textPrimary)
                Text(".")
                    .font(DesignTypography.serifHero)
                    .italic()
                    .foregroundStyle(Color.accentDeep)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 20)
        .padding(.bottom, 14)
    }

    // MARK: - Search bar

    private var searchBar: some View {
        HStack(spacing: 10) {
            leadingIcon
            TextField(
                "Search a place, a country, a feeling",
                text: $viewModel.searchText
            )
            .textFieldStyle(.plain)
            .font(DesignTypography.body)
            .foregroundStyle(Color.textPrimary)
            .focused($searchFieldFocused)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .submitLabel(.done)
            .accessibilityIdentifier("search.field")
            clearButton
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    searchFieldFocused ? Color.accent : Color.hairline,
                    lineWidth: 1
                )
        )
        .shadow(
            color: searchFieldFocused
                ? Color.accentGlow.opacity(0.6)
                : .black.opacity(0.03),
            radius: searchFieldFocused ? 8 : 2,
            x: 0, y: 1
        )
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .animation(.easeOut(duration: 0.16), value: searchFieldFocused)
        .animation(.easeInOut(duration: 0.18), value: isLoading)
    }

    /// Leading slot. Swaps between the magnifying glass and a small
    /// indeterminate spinner whenever the view model is in `.loading`.
    /// The 0.18s opacity transition (driven from `searchBar`'s
    /// `.animation(value: isLoading)`) smooths the swap so even brief
    /// loads read as a soft fade rather than a hard flicker.
    @ViewBuilder
    private var leadingIcon: some View {
        if isLoading {
            // The system spinner respects whichever of `.tint` or
            // `.foregroundStyle` resolves at this point in the hierarchy;
            // applying both belt-and-braces ensures the indicator inherits
            // a dark, high-contrast colour rather than the system default
            // light-grey that disappears against our pale search-bar bg.
            ProgressView()
                .progressViewStyle(.circular)
                .controlSize(.small)
                .tint(Color.textPrimary)
                .foregroundStyle(Color.textPrimary)
                .frame(width: 18, height: 18)
                .transition(.opacity)
                .accessibilityIdentifier("search.loading")
                .accessibilityLabel("Searching")
        } else {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(searchFieldFocused ? Color.accentDeep : Color.textMuted)
                .frame(width: 18, height: 18)
                .transition(.opacity)
        }
    }

    @ViewBuilder
    private var clearButton: some View {
        if !viewModel.searchText.isEmpty {
            Button {
                viewModel.searchText = ""
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Color.textMuted)
            }
            .accessibilityLabel("Clear search")
        }
    }

    // MARK: - Content area

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            EmptyStateView(
                systemImage: "mappin.and.ellipse",
                title: "Find your perfect day",
                message: "Search a city to discover hotels with day passes.",
                identifier: "search.idle"
            )
        case .loading:
            // Bar above carries the signal. No body content avoids a
            // flash of "no matches" copy between keystroke and response.
            Spacer()
        case .results(let places):
            placesList(places)
        case .empty:
            EmptyStateView(
                systemImage: "magnifyingglass",
                title: "Nothing under that name",
                message: "Try a different city, region, or country.",
                identifier: "search.empty"
            )
        case .error(let error):
            ErrorStateView(error: error, identifier: "search.error", retry: viewModel.retry)
        }
    }

    private func placesList(_ places: [Place]) -> some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(places) { place in
                    // The value is a `Route` rather than a raw `Place` so
                    // it matches the type the host's
                    // `navigationDestination(for: Route.self)` resolves.
                    NavigationLink(value: Route.hotels(place)) {
                        PlaceRowView(place: place)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("place.row.\(place.id)")
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
    }
}
