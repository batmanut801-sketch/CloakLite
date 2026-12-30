import Combine
import Foundation
import Network

/// Saves the proxy address and turns it into WebKit proxy configurations.
final class ProxySettings: ObservableObject {
    @Published private(set) var isEnabled: Bool
    @Published private(set) var address: String

    private let defaults: UserDefaults

    private enum Keys {
        static let enabled = "proxy.enabled"
        static let address = "proxy.address"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isEnabled = defaults.bool(forKey: Keys.enabled)
        address = defaults.string(forKey: Keys.address) ?? ""
    }

    /// Saves the values that the settings sheet enters.
    func save(isEnabled: Bool, address: String) {
        let cleanAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        self.isEnabled = isEnabled
        self.address = cleanAddress
        defaults.set(isEnabled, forKey: Keys.enabled)
        defaults.set(cleanAddress, forKey: Keys.address)
    }

    /// The list for WKWebsiteDataStore.proxyConfigurations.
    /// An empty list turns the proxy off and uses the system network settings.
    var proxyConfigurations: [ProxyConfiguration] {
        guard isEnabled, let configuration = Self.makeConfiguration(from: address) else { return [] }
        return [configuration]
    }

    /// Reads text like "proxy.example.com:8080", "http://proxy.example.com:8080"
    /// or "socks5://proxy.example.com:1080" and makes a proxy configuration.
    /// Returns nil when the text is not a valid proxy address.
    static func makeConfiguration(from input: String) -> ProxyConfiguration? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let hasScheme = text.contains("://")
        guard let components = URLComponents(string: hasScheme ? text : "http://" + text),
              components.user == nil,
              components.password == nil,
              components.path.isEmpty || components.path == "/",
              components.query == nil,
              components.fragment == nil,
              let host = components.host, !host.isEmpty,
              let portNumber = components.port, (1...65535).contains(portNumber),
              let port = NWEndpoint.Port(rawValue: UInt16(portNumber)) else {
            return nil
        }

        let scheme = hasScheme ? (components.scheme?.lowercased() ?? "") : "http"
        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(host), port: port)

        switch scheme {
        case "http", "https":
            return ProxyConfiguration(httpCONNECTProxy: endpoint)
        case "socks5", "socks5h":
            return ProxyConfiguration(socksv5Proxy: endpoint)
        default:
            return nil
        }
    }
}
