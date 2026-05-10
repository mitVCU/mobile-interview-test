import SwiftUI

/// Hotel listings screen.
///
/// Triggers the network call from `.task { … }` so the view drives its own
/// lifecycle without the parent having to remember to call `load()`. The
/// `HotelsViewModel` guards against double-loading internally.
struct HotelsView: View {

    @StateObject private var viewModel: HotelsViewModel

    init(viewModel: @autoclosure @escaping () -> HotelsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        content
            .background(Color.surfacePrimary.ignoresSafeArea())
            .navigationTitle("Hotels Nearby")
            .navigationBarTitleDisplayMode(.inline)
            .task { viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView("Loading hotels…")
                .accessibilityIdentifier("hotels.loading")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .results(let hotels):
            ScrollView {
                LazyVStack(spacing: DesignSpacing.md) {
                    ForEach(hotels) { hotel in
                        HotelCardView(hotel: hotel)
                            .accessibilityIdentifier("hotel.card.\(hotel.id)")
                    }
                }
                .padding(DesignSpacing.md)
            }
        case .empty:
            EmptyStateView(
                systemImage: "building.2",
                title: "No hotels here yet",
                message: "Try a different location."
            )
            .accessibilityIdentifier("hotels.empty")
        case .error(let error):
            ErrorStateView(error: error, retry: viewModel.retry)
                .accessibilityIdentifier("hotels.error")
        }
    }
}
