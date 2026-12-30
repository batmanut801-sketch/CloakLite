import Combine
import Foundation
import UIKit
import WebKit

/// One tab. It owns its own web view, page, and back/forward history.
final class BrowserTab: NSObject, ObservableObject, Identifiable {
    let id = UUID()

    @Published var currentURL: URL?
    @Published var pageTitle = ""
    @Published var isLoading = false
    @Published var progress: Double = 0
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var errorMessage: String?

    let webView: WKWebView

    private var observations: [NSKeyValueObservation] = []
    private var lastRequestedURL: URL?
    private var lastFailedURL: URL?

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        // Proxy settings go on this shared data store. TabStore applies them.
        configuration.websiteDataStore = .default()

        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        observeWebView()
    }

    deinit {
        observations.forEach { $0.invalidate() }
    }

    // MARK: - Actions

    func load(_ input: String) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let url = Self.makeURL(from: text) else { return }

        errorMessage = nil
        lastFailedURL = nil
        lastRequestedURL = url
        webView.load(URLRequest(url: url))
    }

    func goBack() {
        webView.goBack()
    }

    func goForward() {
        webView.goForward()
    }

    func reload() {
        errorMessage = nil
        if webView.url == nil, let url = lastRequestedURL {
            webView.load(URLRequest(url: url))
        } else {
            webView.reload()
        }
    }

    func goHome() {
        errorMessage = nil
        currentURL = nil
        pageTitle = ""
        lastRequestedURL = nil
        lastFailedURL = nil
        webView.load(URLRequest(url: URL(string: "about:blank")!))
    }

    func retry() {
        errorMessage = nil
        if let url = lastFailedURL ?? lastRequestedURL {
            webView.load(URLRequest(url: url))
        } else {
            webView.reload()
        }
    }

    func dismissError() {
        errorMessage = nil
        lastFailedURL = nil
    }

    /// Stops the page when the tab is closed.
    func close() {
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        observations.forEach { $0.invalidate() }
        observations.removeAll()
    }

    // MARK: - Address handling

    /// Turns typed text into a URL. Full URLs load directly,
    /// host names get https://, and other text becomes a web search.
    static func makeURL(from text: String) -> URL? {
        if let url = URL(string: text),
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https",
           url.host != nil {
            return url
        }

        if Self.looksLikeHost(text), let url = URL(string: "https://" + text), url.host != nil {
            return url
        }

        var components = URLComponents(string: "https://duckduckgo.com/")
        components?.queryItems = [URLQueryItem(name: "q", value: text)]
        return components?.url
    }

    /// True when the text looks like a host name (example.com, localhost:3000, 192.168.1.1)
    /// and not like a search term (3.14, hello).
    private static func looksLikeHost(_ text: String) -> Bool {
        guard !text.contains(" "), !text.contains("\n") else { return false }
        if text.lowercased().hasPrefix("localhost") { return true }

        let hostPort = text.split(separator: "/", maxSplits: 1).first.map { String($0) } ?? text
        let host = hostPort.split(separator: ":", maxSplits: 1).first.map { String($0) } ?? hostPort
        let parts = host.split(separator: ".", omittingEmptySubsequences: false)

        // IPv4 address such as 192.168.1.1
        if parts.count == 4, parts.allSatisfy({ UInt8($0) != nil }) { return true }

        guard parts.count >= 2, let tld = parts.last else { return false }
        return tld.count >= 2 && tld.contains(where: \.isLetter)
    }

    // MARK: - Helpers

    private func observeWebView() {
        observations.append(webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
            self?.progress = webView.estimatedProgress
        })
        observations.append(webView.observe(\.isLoading, options: [.new]) { [weak self] webView, _ in
            self?.isLoading = webView.isLoading
        })
        observations.append(webView.observe(\.canGoBack, options: [.new]) { [weak self] webView, _ in
            self?.canGoBack = webView.canGoBack
        })
        observations.append(webView.observe(\.canGoForward, options: [.new]) { [weak self] webView, _ in
            self?.canGoForward = webView.canGoForward
        })
        observations.append(webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
            guard let self else { return }
            let url = Self.displayURL(from: webView.url)
            if self.currentURL != url {
                self.currentURL = url
            }
        })
        observations.append(webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
            self?.pageTitle = webView.title ?? ""
        })
    }

    /// The start page is loaded as about:blank, so the app treats it as "no page".
    private static func displayURL(from url: URL?) -> URL? {
        guard let url else { return nil }
        return url.absoluteString == "about:blank" ? nil : url
    }

    private func handleFailure(_ error: Error) {
        let nsError = error as NSError

        // Cancelled loads and downloads are not errors for the user.
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 { return }

        if let text = nsError.userInfo[NSURLErrorFailingURLStringErrorKey] as? String,
           let url = URL(string: text) {
            lastFailedURL = url
        } else {
            lastFailedURL = webView.url ?? lastRequestedURL
        }

        if lastFailedURL?.absoluteString == "about:blank" { return }
        errorMessage = nsError.localizedDescription
    }
}

// MARK: - WKNavigationDelegate

extension BrowserTab: WKNavigationDelegate {
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = url.scheme?.lowercased() ?? ""
        switch scheme {
        case "http", "https":
            lastRequestedURL = url
            decisionHandler(.allow)
        case "about", "data", "blob", "file":
            decisionHandler(.allow)
        default:
            // Other links such as mailto: or tel: open in their own app.
            if UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
            }
            decisionHandler(.cancel)
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        errorMessage = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        errorMessage = nil
        lastFailedURL = nil
        pageTitle = webView.title ?? ""
        let url = Self.displayURL(from: webView.url)
        if currentURL != url {
            currentURL = url
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

// MARK: - WKUIDelegate

extension BrowserTab: WKUIDelegate {
    /// Opens links that ask for a new window (target="_blank") in the same tab.
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            lastRequestedURL = url
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}
