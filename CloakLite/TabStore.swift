import Combine
import Foundation
import WebKit

/// Holds all open tabs and tracks which one is selected.
final class TabStore: ObservableObject {
    @Published private(set) var tabs: [BrowserTab] = []
    @Published var selectedTabID: UUID?

    /// The saved proxy settings. Views change it with saveProxySettings(isEnabled:address:).
    let proxySettings = ProxySettings()

    var selectedTab: BrowserTab? {
        if let selectedTabID, let tab = tabs.first(where: { $0.id == selectedTabID }) {
            return tab
        }
        return tabs.first
    }

    init() {
        // Apply the saved proxy before the first tab loads anything.
        WKWebsiteDataStore.default().proxyConfigurations = proxySettings.proxyConfigurations
        addTab()
    }

    /// Opens a new start page and selects it.
    @discardableResult
    func addTab() -> BrowserTab {
        let tab = BrowserTab()
        tabs.append(tab)
        selectedTabID = tab.id
        return tab
    }

    func select(_ tab: BrowserTab) {
        selectedTabID = tab.id
    }

    /// Closes a tab. If it was selected, the tab to its right becomes selected
    /// (or the last tab if it was the last one). The store always keeps at least one tab.
    func close(_ tab: BrowserTab) {
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }

        tabs.remove(at: index)
        tab.close()

        if tabs.isEmpty {
            addTab()
            return
        }

        if selectedTabID == tab.id {
            selectedTabID = tabs[min(index, tabs.count - 1)].id
        }
    }

    /// Saves the proxy settings, applies them to the shared web data store
    /// that every tab's web view uses, and reloads open pages.
    func saveProxySettings(isEnabled: Bool, address: String) {
        proxySettings.save(isEnabled: isEnabled, address: address)
        WKWebsiteDataStore.default().proxyConfigurations = proxySettings.proxyConfigurations
        for tab in tabs where tab.currentURL != nil {
            tab.reload()
        }
    }
}
