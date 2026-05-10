import SwiftUI

/// Hotel listing card. Surfaces the bits the spec calls out — name, image,
/// rating, "from $X" price — plus a short description and (when present) a
/// vibe badge. Layout adapts naturally to landscape via flexible width.
struct HotelCardView: View {
    let hotel: Hotel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            heroImage
            VStack(alignment: .leading, spacing: DesignSpacing.sm) {
                titleRow
                if let desc = hotel.shortDesc {
                    Text(desc)
                        .font(DesignTypography.footnote)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(2)
                }
                bottomRow
            }
            .padding(DesignSpacing.md)
        }
        .background(Color.surfaceSecondary)
        .clipShape(RoundedRectangle(cornerRadius: DesignRadius.large))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    // MARK: - Sections

    private var heroImage: some View {
        CachedAsyncImage(url: URL(string: hotel.desktopImg)) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            Rectangle()
                .fill(Color.surfaceTertiary)
                .overlay(
                    ProgressView()
                        .controlSize(.regular)
                )
        }
        .frame(height: 180)
        .frame(maxWidth: .infinity)
        .clipped()
    }

    private var titleRow: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hotel.name)
                    .font(DesignTypography.title)
                    .foregroundStyle(Color.textPrimary)
                Text(hotel.cityName)
                    .font(DesignTypography.footnote)
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer()
            if let primary = hotel.vibes?.primary {
                VibeBadge(text: primary)
            }
        }
    }

    private var bottomRow: some View {
        HStack(alignment: .center) {
            if let rating = hotel.rating {
                StarRow(rating: rating, reviews: hotel.reviews ?? 0)
            }
            Spacer()
            if let price = hotel.minimumPrice {
                PriceChip(price: price)
            }
        }
    }

    private var accessibilityLabel: String {
        var parts = [hotel.name]
        if let rating = hotel.rating {
            parts.append("rated \(String(format: "%.1f", rating))")
        }
        if let price = hotel.minimumPrice {
            parts.append("from $\(Int(price))")
        }
        if let primary = hotel.vibes?.primary {
            parts.append(primary)
        }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Subcomponents (private)

private struct StarRow: View {
    let rating: Double
    let reviews: Int

    var body: some View {
        HStack(spacing: DesignSpacing.xs) {
            Image(systemName: "star.fill")
                .foregroundStyle(.yellow)
                .font(.footnote)
            Text(String(format: "%.1f", rating))
                .font(DesignTypography.body.weight(.semibold))
            Text("(\(reviews))")
                .font(DesignTypography.footnote)
                .foregroundStyle(Color.textSecondary)
        }
    }
}

private struct PriceChip: View {
    let price: Double

    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text("from")
                .font(.caption2)
                .foregroundStyle(Color.textSecondary)
            Text("$\(Int(price))")
                .font(DesignTypography.headline)
                .foregroundStyle(.tint)
        }
    }
}

private struct VibeBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(DesignTypography.caption.weight(.medium))
            .padding(.horizontal, DesignSpacing.sm)
            .padding(.vertical, DesignSpacing.xs)
            .background(Color.surfaceTertiary)
            .clipShape(Capsule())
    }
}
