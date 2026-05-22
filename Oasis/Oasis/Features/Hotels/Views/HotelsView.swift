import SwiftUI

/// Hotel listings screen.
///
/// Visual design: country eyebrow → Instrument Serif place name with a
/// deep-teal italic period accent → "WHERE TO REST" section label →
/// vertical card list. Header has the same atmospheric "room" backdrop
/// as the search screen.
///
/// Triggers the network call from `.task { … }` so the view drives its own
/// lifecycle without the parent having to remember to call `load()`.
struct HotelsView: View {

    let place: Place
    @StateObject private var viewModel: HotelsViewModel

    /// Takes a **factory closure** rather than a constructed view model.
    /// See `SearchView.init` for the rationale.
    init(place: Place, makeViewModel: @escaping () -> HotelsViewModel) {
        self.place = place
        _viewModel = StateObject(wrappedValue: makeViewModel())
    }

    var body: some View {
        ZStack {
            RoomBackground()
            VStack(alignment: .leading, spacing: 0) {
                header
                sectionLabel
                filterRow
                content
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .task { viewModel.load() }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            backButton
                .padding(.bottom, 18)
            if let region = headerEyebrow {
                Text(region)
                    .font(DesignTypography.eyebrowSmall)
                    .tracking(2.2)
                    .textCase(.uppercase)
                    .foregroundStyle(Color.textMuted)
            }
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text(placeTitle)
                    .font(DesignTypography.serifHero)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(".")
                    .font(DesignTypography.serifHero)
                    .italic()
                    .foregroundStyle(Color.accentDeep)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.surfacePrimary
                .opacity(0.0001) // Hit-area guard; bg comes from RoomBackground
        )
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.hairline)
                .frame(height: 1)
        }
    }

    @Environment(\.dismiss) private var dismiss

    private var backButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.textSecondary)
                .frame(width: 38, height: 38)
                .background(Color.surfaceCard)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.hairline, lineWidth: 1))
                .shadow(color: .black.opacity(0.04), radius: 2, x: 0, y: 1)
        }
        .accessibilityLabel("Back")
    }

    private var sectionLabel: some View {
        Text("WHERE TO REST")
            .font(DesignTypography.eyebrowMedium)
            .tracking(1.8)
            .textCase(.uppercase)
            .foregroundStyle(Color.textMuted)
            .padding(.horizontal, 22)
            .padding(.top, 14)
            .padding(.bottom, 8)
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(HotelFilter.allCases, id: \.self) { filter in
                    let isSelected = viewModel.selectedFilter == filter
                    Button {
                        viewModel.selectedFilter = filter
                    } label: {
                        Text(filter.rawValue)
                            .font(DesignTypography.chip)
                            .foregroundStyle(isSelected ? Color.surfacePrimary : Color.textSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(isSelected ? Color.accent : Color.chipBackground)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(isSelected ? Color.accent : Color.hairline, lineWidth: 1))
                    }
                    .animation(.easeInOut(duration: 0.15), value: isSelected)
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 10)
        }
    }

    // MARK: - Content area

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
                .progressViewStyle(.circular)
                .tint(Color.accent)
                .accessibilityIdentifier("hotels.loading")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .results(let hotels):
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(hotels) { hotel in
                        HotelCardView(hotel: hotel)
                            .accessibilityIdentifier("hotel.card.\(hotel.id)")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 60)
            }
            .scrollIndicators(.hidden)
        case .empty:
            EmptyStateView(
                systemImage: "building.2",
                title: "Nothing to rest in just yet",
                message: "Try a different location.",
                identifier: "hotels.empty"
            )
        case .error(let error):
            ErrorStateView(error: error, identifier: "hotels.error", retry: viewModel.retry)
        }
    }

    // MARK: - Header copy derivation

    private var placeTitle: String {
        if !place.cityName.isEmpty { return place.cityName }
        if let region = place.displayRegion { return region }
        return place.name
    }

    private var headerEyebrow: String? {
        guard !place.cityName.isEmpty else { return nil }
        return place.displayRegion
    }
}
