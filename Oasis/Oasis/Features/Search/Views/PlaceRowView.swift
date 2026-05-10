import SwiftUI

/// Single row in the autocomplete results list. Shows a city/POI icon, the
/// city name, and an optional location subtitle (e.g. "CA, US").
struct PlaceRowView: View {
    let place: Place

    var body: some View {
        HStack(spacing: DesignSpacing.md) {
            Image(systemName: place.type == "city" ? "building.2" : "mappin.circle")
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: DesignSpacing.xs) {
                Text(place.cityName)
                    .font(DesignTypography.headline)
                    .foregroundStyle(Color.textPrimary)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(DesignTypography.footnote)
                        .foregroundStyle(Color.textSecondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.textTertiary)
        }
        .padding(.vertical, DesignSpacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var subtitle: String? {
        let parts = [place.stateCode, place.countryCode].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }

    private var accessibilityLabel: String {
        if let subtitle { return "\(place.cityName), \(subtitle)" }
        return place.cityName
    }
}
