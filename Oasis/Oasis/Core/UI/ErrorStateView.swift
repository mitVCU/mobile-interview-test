import SwiftUI

/// Centered error placeholder with a retry button. The five `NetworkError`
/// cases drive differentiated copy so the user gets the right hint
/// ("check your connection" vs "server is having issues") rather than a
/// generic "something went wrong".
struct ErrorStateView: View {
    let error: NetworkError
    let retry: () -> Void

    var body: some View {
        VStack(spacing: DesignSpacing.md) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            Text(title)
                .font(DesignTypography.headline)
                .multilineTextAlignment(.center)
            Text(message)
                .font(DesignTypography.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(action: retry) {
                Label("Try Again", systemImage: "arrow.clockwise")
                    .padding(.horizontal, DesignSpacing.md)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("error.retry")
        }
        .padding(DesignSpacing.lg)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var title: String {
        switch error {
        case .noConnectivity: return "No Connection"
        default:              return "Something Went Wrong"
        }
    }

    private var message: String {
        switch error {
        case .noConnectivity:
            return "Check your internet connection and try again."
        case .serverError:
            return "The server is having issues. Please try again in a moment."
        case .clientError:
            return "We couldn't complete that request."
        case .invalidResponse:
            return "Received an unexpected response from the server."
        case .decodingFailed:
            return "We couldn't read the server's response."
        }
    }
}
