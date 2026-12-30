import SwiftUI

/// Sheet with a grid of all open tabs. Tap a card to open that tab,
/// tap the xmark to close it, or tap "New Tab".
struct TabOverviewView: View {
    @ObservedObject var store: TabStore
    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 12, alignment: .top)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(store.tabs) { tab in
                        TabCardView(
                            tab: tab,
                            isSelected: tab.id == store.selectedTab?.id,
                            onSelect: {
                                store.select(tab)
                                dismiss()
                            },
                            onClose: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    store.close(tab)
                                }
                            }
                        )
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Tabs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New Tab", systemImage: "plus") {
                        store.addTab()
                        dismiss()
                    }
                }
            }
        }
    }
}

/// One card in the tab overview: page title, address, and a close button.
struct TabCardView: View {
    @ObservedObject var tab: BrowserTab
    let isSelected: Bool
    var onSelect: () -> Void
    var onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: onSelect) {
                VStack(alignment: .leading, spacing: 6) {
                    Spacer(minLength: 0)
                    Text(displayTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(displaySubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(12)
                .frame(maxWidth: .infinity, minHeight: 140, alignment: .bottomLeading)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2.5)
                )
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(displayTitle)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.primary)
                    .frame(width: 28, height: 28)
                    .background(Color(.tertiarySystemFill), in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(8)
            .accessibilityLabel("Close tab")
        }
    }

    private var displayTitle: String {
        if !tab.pageTitle.isEmpty { return tab.pageTitle }
        if let url = tab.currentURL {
            return url.host ?? url.absoluteString
        }
        return "New Tab"
    }

    private var displaySubtitle: String {
        if let url = tab.currentURL { return url.absoluteString }
        return "Start page"
    }
}

#Preview {
    TabOverviewView(store: TabStore())
}
