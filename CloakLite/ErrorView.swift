import SwiftUI

struct ErrorView: View {
    let message: String
    var onRetry: () -> Void
    var onDismiss: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)

            Text("Can't open this page")
                .font(.title3.bold())

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                if let onDismiss {
                    Button("Close", action: onDismiss)
                        .buttonStyle(.bordered)
                }
                Button("Try again", action: onRetry)
                    .buttonStyle(.borderedProminent)
            }
            .padding(.top, 4)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

#Preview {
    ErrorView(message: "The Internet connection appears to be offline.", onRetry: {}, onDismiss: {})
}
