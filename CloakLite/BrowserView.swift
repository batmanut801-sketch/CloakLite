import SwiftUI

/// Root view. Shows the selected tab and opens the tab overview.
struct BrowserView: View {
    @StateObject private var store = TabStore()
    @State private var showOverview = false
    @State private var showSettings = false

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            if let tab = store.selectedTab {
                TabScreen(
                    tab: tab,
                    store: store,
                    onShowTabs: { showOverview = true },
                    onShowSettings: { showSettings = true }
                )
                .id(tab.id)
            }
        }
        .sheet(isPresented: $showOverview) {
            TabOverviewView(store: store)
        }
        .sheet(isPresented: $showSettings) {
            ProxySettingsView(
                isEnabled: store.proxySettings.isEnabled,
                address: store.proxySettings.address
            ) { isEnabled, address in
                store.saveProxySettings(isEnabled: isEnabled, address: address)
            }
        }
    }
}

/// One tab on screen: address bar, page, and bottom bar.
struct TabScreen: View {
    @ObservedObject var tab: BrowserTab
    @ObservedObject var store: TabStore
    var onShowTabs: () -> Void
    var onShowSettings: () -> Void

    @State private var addressText = ""
    @FocusState private var addressFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            addressBar

            if tab.isLoading {
                ProgressView(value: tab.progress)
                    .progressViewStyle(.linear)
                    .tint(.accentColor)
            } else {
                Divider()
            }

            ZStack {
                WebView(webView: tab.webView)
                    .opacity(tab.currentURL == nil ? 0 : 1)

                if tab.currentURL == nil, tab.errorMessage == nil {
                    StartPageView()
                }

                if let message = tab.errorMessage {
                    ErrorView(message: message,
                              onRetry: { tab.retry() },
                              onDismiss: { tab.dismissError() })
                }
            }

            if !addressFocused {
                Divider()
                bottomBar
            }
        }
        .background(Color(.systemBackground).ignoresSafeArea())
        .onChange(of: tab.currentURL, initial: true) { _, newURL in
            guard !addressFocused else { return }
            addressText = newURL?.absoluteString ?? ""
        }
    }

    // MARK: - Address bar

    private var addressBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: leadingIconName)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(width: 16)

                TextField("Search or enter website", text: $addressText)
                    .focused($addressFocused)
                    .keyboardType(.webSearch)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .onSubmit(submit)

                if addressFocused && !addressText.isEmpty {
                    Button {
                        addressText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear address")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

            if addressFocused {
                Button("Cancel") {
                    addressFocused = false
                    addressText = tab.currentURL?.absoluteString ?? ""
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
            } else {
                Button(action: onShowSettings) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 18))
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
                .accessibilityLabel("Proxy settings")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var leadingIconName: String {
        guard let url = tab.currentURL else { return "magnifyingglass" }
        return url.scheme?.lowercased() == "https" ? "lock.fill" : "globe"
    }

    private func submit() {
        let text = addressText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        addressFocused = false
        if let url = BrowserTab.makeURL(from: text) {
            addressText = url.absoluteString
        }
        tab.load(text)
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 0) {
            barButton("chevron.left", label: "Back", enabled: tab.canGoBack) {
                tab.goBack()
            }
            Spacer(minLength: 0)
            barButton("chevron.right", label: "Forward", enabled: tab.canGoForward) {
                tab.goForward()
            }
            Spacer(minLength: 0)
            barButton("house", label: "Home", enabled: true) {
                tab.goHome()
            }
            Spacer(minLength: 0)
            barButton("arrow.clockwise", label: "Reload", enabled: tab.currentURL != nil) {
                tab.reload()
            }
            Spacer(minLength: 0)
            shareButton
            Spacer(minLength: 0)
            tabsButton
            Spacer(minLength: 0)
            barButton("plus", label: "New tab", enabled: true) {
                store.addTab()
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
    }

    private func barButton(_ systemName: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 20))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .foregroundStyle(enabled ? Color.primary : Color.secondary.opacity(0.35))
        .accessibilityLabel(label)
    }

    private var shareButton: some View {
        Group {
            if let url = tab.currentURL {
                ShareLink(item: url) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 20))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Share")
            } else {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.secondary.opacity(0.35))
                    .frame(width: 44, height: 44)
                    .accessibilityHidden(true)
            }
        }
    }

    private var tabsButton: some View {
        Button(action: onShowTabs) {
            Text("\(store.tabs.count)")
                .font(.system(size: 15, weight: .semibold))
                .monospacedDigit()
                .frame(width: 24, height: 24)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(Color.primary, lineWidth: 1.8)
                )
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tabsAccessibilityLabel)
    }

    private var tabsAccessibilityLabel: String {
        let count = store.tabs.count
        return count == 1 ? "1 tab, show tab overview" : "\(count) tabs, show tab overview"
    }
}

#Preview {
    BrowserView()
}
