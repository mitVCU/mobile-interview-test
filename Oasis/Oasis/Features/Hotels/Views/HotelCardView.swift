import SwiftUI
import NukeUI
import Nuke

/// Hotel listing card.
///
/// Design layout (top → bottom):
///   1. Top row — 72pt square thumbnail (LazyImage from `desktopImg`),
///      then a flexible column containing the hotel name (Instrument Serif)
///      and a `vibes.primary · cityName` subtitle. A pill-shaped rating
///      chip sits on the far right of the row when `rating` is present.
///   2. Feature chips — capsule-rounded labels for `productCategories`,
///      wrapping to a second line if needed.
///   3. Price row — separated by a dashed hairline, "FROM" eyebrow on the
///      left followed by the serif price and a "/night" mono suffix.
///
/// Skipped vs the source design (no data for them):
///   - "View stay" CTA — no hotel detail screen exists yet.
///   - "X nights · from" prefix — we don't have multi-night logic.
///   - Hand-drawn `PlaceThumbnail` decorative composition — we render
///     the real API image instead.
struct HotelCardView: View {
    let hotel: Hotel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            topRow
            if let desc = hotel.shortDesc, !desc.isEmpty {
                Text(desc)
                    .font(DesignTypography.bodySmall)
                    .foregroundStyle(Color.textSecondary)
                    .lineSpacing(2)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !hotel.productCategories.isEmpty {
                featureChips
            }
            priceRow
        }
        .padding(14)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: DesignRadius.large))
        .overlay(
            RoundedRectangle(cornerRadius: DesignRadius.large)
                .stroke(Color.hairline, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 2, x: 0, y: 1)
        // Accessibility:
        //   - `combine` folds the title row, description, chips, and price
        //     into a single VoiceOver element. Without this, a swipe would
        //     surface ~7 fragments per card. Combined, one swipe per card.
        //   - The card has no tap action today (no detail screen), so we
        //     don't declare `.isButton`. The implicit trait is "static
        //     text", which is correct.
        //   - `accessibilityValue` carries the rating so VoiceOver users can
        //     focus the card and hear "rated X out of 5" as a value
        //     separate from the description label.
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
    }

    // MARK: - Top row

    private var topRow: some View {
        HStack(alignment: .top, spacing: 14) {
            thumbnail
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(hotel.name)
                        .font(DesignTypography.serifTitle)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if let rating = hotel.rating {
                        RatingPill(rating: rating)
                    }
                }
                subtitleRow
            }
        }
    }

    private var thumbnail: some View {
        LazyImage(url: URL(string: hotel.desktopImg)) { state in
            if let image = state.image {
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if state.error != nil {
                Color.surfaceMuted
                    .overlay(
                        Image(systemName: "photo")
                            .font(.callout)
                            .foregroundStyle(Color.textFaint)
                    )
            } else {
                Color.surfaceMuted
                    .overlay(
                        ProgressView()
                            .controlSize(.small)
                            .tint(Color.textFaint)
                    )
            }
        }
        .processors([.resize(size: CGSize(width: 200, height: 200))])
        .frame(width: 72, height: 72)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var subtitleRow: some View {
        let parts = [hotel.vibes?.primary, hotel.cityName].compactMap { $0 }.filter { !$0.isEmpty }
        if !parts.isEmpty {
            HStack(spacing: 8) {
                ForEach(Array(parts.enumerated()), id: \.offset) { index, text in
                    if index > 0 {
                        Circle()
                            .fill(Color.textFaint)
                            .frame(width: 3, height: 3)
                    }
                    Text(text)
                        .font(DesignTypography.bodySmall)
                        .foregroundStyle(Color.textMuted)
                }
            }
        }
    }

    // MARK: - Feature chips

    private var featureChips: some View {
        FlowLayout(spacing: 6) {
            ForEach(hotel.productCategories, id: \.self) { category in
                Text(category)
                    .font(DesignTypography.chip)
                    .foregroundStyle(Color.textSecondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.chipBackground)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.hairline, lineWidth: 1))
            }
        }
    }

    // MARK: - Price row

    @ViewBuilder
    private var priceRow: some View {
        if let price = hotel.minimumPrice {
            VStack(alignment: .leading, spacing: 0) {
                Rectangle()
                    .fill(Color.hairline)
                    .frame(height: 1)
                    .padding(.bottom, 8)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("$\(Int(price))")
                        .font(DesignTypography.serifPrice)
                        .foregroundStyle(Color.textPrimary)
                    Text("/night")
                        .font(DesignTypography.monoSmall)
                        .tracking(0.4)
                        .foregroundStyle(Color.textMuted)
                    Spacer(minLength: 8)
                    Text("FROM")
                        .font(DesignTypography.eyebrowSmall)
                        .tracking(1.6)
                        .textCase(.uppercase)
                        .foregroundStyle(Color.textFaint)
                }
            }
        }
    }

    // MARK: - Accessibility

    /// Comprehensive label read first when the card receives focus. Commas
    /// produce natural pacing in VoiceOver; the structure mirrors the
    /// visual hierarchy: name → vibe + city → features → price → free-form
    /// description (last, since it's the longest).
    private var accessibilityLabel: String {
        var parts: [String] = [hotel.name]

        // "Trendy, in New York" — vibe primary if present, then city
        if let vibe = hotel.vibes?.primary, !vibe.isEmpty {
            parts.append(vibe.lowercased())
        }
        if !hotel.cityName.isEmpty {
            parts.append("in \(hotel.cityName)")
        }

        // Features as a single phrase: "with Pool, Spa"
        if !hotel.productCategories.isEmpty {
            parts.append("with \(hotel.productCategories.joined(separator: ", "))")
        }

        // Price after features
        if let price = hotel.minimumPrice {
            parts.append("from $\(Int(price)) per night")
        }

        // Short description last — usually the longest piece of text
        if let desc = hotel.shortDesc, !desc.isEmpty {
            parts.append(desc)
        }

        return parts.joined(separator: ". ")
    }

    /// Rating exposed as the card's `accessibilityValue`. VoiceOver reads
    /// the label first ("TWA Hotel, trendy …") and the value second
    /// ("rating 4.1 out of 5"), which matches the conventional pattern for
    /// "an item with a score." Returns `nil` when no rating is available
    /// so VoiceOver skips the value announcement entirely.
    private var accessibilityValue: String {
        guard let rating = hotel.rating else { return "" }
        return "rated \(String(format: "%.1f", rating)) out of 5"
    }
}

// MARK: - Rating pill

private struct RatingPill: View {
    let rating: Double
    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color.ratingDot)
                .frame(width: 6, height: 6)
            Text(String(format: "%.2f", rating))
                .font(DesignTypography.monoSmall)
                .foregroundStyle(Color.ratingText)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Color.ratingBackground)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Color.ratingBorder, lineWidth: 1))
        .fixedSize(horizontal: true, vertical: true)
    }
}

// MARK: - FlowLayout

/// Simple wrapping layout for the feature chips. SwiftUI's `Layout`
/// protocol is iOS 16+ — within our deployment target.
private struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        return layout(in: width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (i, frame) in result.frames.enumerated() {
            let origin = CGPoint(
                x: bounds.minX + frame.origin.x,
                y: bounds.minY + frame.origin.y
            )
            subviews[i].place(
                at: origin,
                anchor: .topLeading,
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func layout(in width: CGFloat, subviews: Subviews) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(x: x, y: y, width: size.width, height: size.height))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return (frames, CGSize(width: width, height: y + rowHeight))
    }
}
