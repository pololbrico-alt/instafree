import SwiftUI
import WebKit

/// SwiftUI wrapper around the single persistent WKWebView instance.
struct PersistentWebView: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // Intentionally lightweight: navigation and filter updates are driven by WebSessionManager
        // to avoid unnecessary reloads or SwiftUI re-layout glitches.
    }
}
