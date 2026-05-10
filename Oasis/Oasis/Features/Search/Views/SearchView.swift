import SwiftUI

/// Autocomplete-search screen.
///
/// The view's only ownership is the `SearchViewModel`. Navigation to the
/// hotels screen is delegated through a generic `Destination` builder closure
/// — `SearchView` therefore has no compile-time dependency on `HotelsView` or
/// `HotelsViewModel`. The composition root in `OasisApp` provides the
/// destination factory.
struct SearchView<Destination: View>: View {

    @StateObject private var viewModel: SearchViewModel
    private let destination: (Place) -> Destination

    init(
        viewModel: @autoclosure @escaping () -> SearchViewModel,
        @ViewBuilder destination: @escaping (Place) -> Destination
    ) {
        _viewModel = StateObject(wrappedValue: viewModel())
        self.destination = destination
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                content
            }
            .background(Color.surfacePrimary.ignoresSafeArea())
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: Place.self) { place in
                destination(place)
            }
        }
    }

    // MARK: - Search bar

    private var searchBar: some View {
        HStack(spacing: DesignSpacing.sm) {
            leadingIcon
            TextField("City, neighborhood, or hotel", text: $viewModel.searchText)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .accessibilityIdentifier("search.field")
            clearButton
        }
        .padding(DesignSpacing.md)
        .background(Color.surfaceSecondary)
        .clipShape(RoundedRectangle(cornerRadius: DesignRadius.medium))
        .padding(DesignSpacing.md)
    }

    @ViewBuilder
    private var leadingIcon: some View {
        if case .loading = viewModel.state {
            ProgressView()
                .controlSize(.small)
                .accessibilityIdentifier("search.loading")
        } else {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.textSecondary)
        }
    }

    @ViewBuilder
    private var clearButton: some View {
        if !viewModel.searchText.isEmpty {
            Button {
                viewModel.searchText = ""
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(Color.textTertiary)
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
                message: "Search a city to discover hotels with day passes."
            )
            .accessibilityIdentifier("search.idle")
        case .loading:
            // Spinner already shown in the search bar; keep the body empty
            // so layout doesn't jump as the user types.
            Spacer()
        case .results(let places):
            List(places) { place in
                NavigationLink(value: place) {
                    PlaceRowView(place: place)
                }
                .accessibilityIdentifier("place.row.\(place.id)")
            }
            .listStyle(.plain)
        case .empty:
            EmptyStateView(
                systemImage: "magnifyingglass",
                title: "No matches",
                message: "Try a different search term."
            )
            .accessibilityIdentifier("search.empty")
        case .error(let error):
            ErrorStateView(error: error, retry: viewModel.retry)
                .accessibilityIdentifier("search.error")
        }
    }
}
