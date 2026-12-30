import SwiftUI
import WebKit

/// Shows one tab's WKWebView inside SwiftUI.
/// Each tab keeps its own web view, so switching tabs keeps the page state.
struct WebView: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // The web view updates itself. No work is needed here.
    }
}
