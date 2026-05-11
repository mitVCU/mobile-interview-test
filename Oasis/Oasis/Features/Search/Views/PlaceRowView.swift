import SwiftUI

/// Single row in the autocomplete results list.
///
/// Visual design: mono uppercase eyebrow for the region (e.g. "CA, US"),
/// Instrument Serif city name below, hairline-bordered card with a very
/// subtle shadow. No thumbnail — destinations are type-only on the
/// places screen per the design.
struct PlaceRowView: View {
    let place: Place

    var body: some View {
        HStack(alignment: .center, spacing: DesignSpacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                if let region = eyebrow {
                    Text(region)
                        .font(DesignTypography.eyebrowSmall)
                        .tracking(1.8)
                        .textCase(.uppercase)
                        .foregroundStyle(Color.textFaint)
                }
                Text(primaryLabel)
                    .font(DesignTypography.serifDisplay)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            // List + NavigationLink already supplies a system chevron, so
            // we don't render our own.
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 16)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: DesignRadius.large))
        .overlay(
            RoundedRectangle(cornerRadius: DesignRadius.large)
                .stroke(Color.hairline, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 2, x: 0, y: 1)
        // Accessibility:
        //   - `combine` folds the eyebrow + title into a single VoiceOver
        //     element so swiping the rotor moves row-by-row, not part-by-part.
        //   - `.isButton` makes the role explicit. The row is wrapped in a
        //     `NavigationLink` which already implies a button; declaring it
        //     here means the trait survives if a future refactor swaps the
        //     wrapper out.
        //   - `accessibilityHint` describes what happens on tap.
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("Shows hotels in this location")
        .accessibilityAddTraits(.isButton)
    }

    /// Headline: city name when present, otherwise the region (state /
    /// country), otherwise the API's free-form `name` so we always show
    /// something meaningful.
    private var primaryLabel: String {
        if !place.cityName.isEmpty { return place.cityName }
        if let region = place.displayRegion { return region }
        return place.name
    }

    /// Eyebrow: region when we used `cityName` as the primary. When the
    /// region is promoted to the primary slot (cityName empty), we
    /// suppress the eyebrow rather than print the same string twice.
    private var eyebrow: String? {
        guard !place.cityName.isEmpty else { return nil }
        return place.displayRegion
    }

    /// Comma-joined for natural VoiceOver pacing — "Newport Beach, CA, US"
    /// reads as a phrase with brief pauses rather than a run-on.
    private var accessibilityLabel: String {
        if let eyebrow {
            return "\(primaryLabel), \(eyebrow)"
        }
        return primaryLabel
    }
}
