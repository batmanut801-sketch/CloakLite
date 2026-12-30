import SwiftUI

struct StartPageView: View {
    var body: some View {
        VStack(spacing: 12) {
            Spacer()

            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(.tint)

            Text("CloakLite")
                .font(.largeTitle.bold())

            Text("Type a web address or search words in the bar above.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

#Preview {
    StartPageView()
}
