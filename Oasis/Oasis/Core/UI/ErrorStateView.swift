import SwiftUI

/// Centered error placeholder with a retry button. The five `NetworkError`
/// cases drive differentiated copy so the user gets the right hint
/// ("check your connection" vs "server is having issues") rather than a
/// generic "something went wrong".
///
/// Visual design mirrors `EmptyStateView` — circle background for the
/// glyph, Instrument Serif title, Geist body, full-pill seafoam retry
/// button.
struct ErrorStateView: View {
    let error: NetworkError
    let retry: () -> Void
    let identifier: String?

    init(error: NetworkError, identifier: String? = nil, retry: @escaping () -> Void) {
        self.error = error
        self.identifier = identifier
        self.retry = retry
    }

    var body: some View {
        let copy = copy(for: error)
        VStack(spacing: 14) {
            Circle()
                .fill(Color.surfaceMuted)
                .frame(width: 56, height: 56)
                .overlay(
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Color.accentDeep)
                )
            Text(copy.title)
                .font(DesignTypography.serifTitle)
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
            Text(copy.message)
                .font(DesignTypography.bodySmall)
                .foregroundStyle(Color.textMuted)
                .multilineTextAlignment(.center)
                .lineLimit(3)
            Button(action: retry) {
                Label("Try Again", systemImage: "arrow.clockwise")
                    .font(DesignTypography.body.weight(.medium))
                    .foregroundStyle(Color.surfacePrimary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Color.textPrimary)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("error.retry")
            .padding(.top, 4)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier ?? "")
    }

    /// Single switch over `NetworkError` returning both title and message,
    /// so a new case only requires updating one place.
    private func copy(for error: NetworkError) -> (title: String, message: String) {
        switch error {
        case .noConnectivity:
            return ("No Connection",
                    "Check your internet connection and try again.")
        case .serverError:
            return ("Something Went Wrong",
                    "The server is having issues. Please try again in a moment.")
        case .clientError:
            return ("Something Went Wrong",
                    "We couldn't complete that request.")
        case .invalidResponse:
            return ("Something Went Wrong",
                    "Received an unexpected response from the server.")
        case .decodingFailed:
            return ("Something Went Wrong",
                    "We couldn't read the server's response.")
        }
    }
}
