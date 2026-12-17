import Foundation
import UIKit
import WebKit

/// Weak proxy preventing retain cycles with WKUserContentController.
@MainActor
private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}

/// Coordinates WKNavigationDelegate, WKUIDelegate, KVO observers,
/// pull-to-refresh, and scroll tracking for the single persistent WKWebView.
@MainActor
final class InstagramWebCoordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private let preferences: AppPreferences
    private let scrollTracker: ScrollAwarenessTracker

    private weak var webView: WKWebView?
    private weak var sessionManager: WebSessionManager?

    private var progressObservation: NSKeyValueObservation?
    private var loadingObservation: NSKeyValueObservation?
    private var canGoBackObservation: NSKeyValueObservation?
    private var urlObservation: NSKeyValueObservation?
    private var contentOffsetObservation: NSKeyValueObservation?
    private var lastObservedScrollY: CGFloat = 0

    private var lastSharedReelLockToastDate: Date = .distantPast

    init(preferences: AppPreferences, scrollTracker: ScrollAwarenessTracker) {
        self.preferences = preferences
        self.scrollTracker = scrollTracker
        super.init()
    }

    func attach(to webView: WKWebView, sessionManager: WebSessionManager) {
        self.webView = webView
        self.sessionManager = sessionManager

        webView.navigationDelegate = self
        webView.uiDelegate = self

        let contentController = webView.configuration.userContentController
        contentController.removeScriptMessageHandler(forName: FilterEngine.messageHandlerName)
        contentController.add(WeakScriptMessageHandler(delegate: self), name: FilterEngine.messageHandlerName)

        let refreshControl = UIRefreshControl()
        refreshControl.tintColor = ThemeTokens.Colors.uiTextPrimary
        refreshControl.backgroundColor = ThemeTokens.Colors.uiBackgroundPrimary
        refreshControl.addTarget(self, action: #selector(handlePullToRefresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refreshControl

        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
            Task { @MainActor [weak self] in
                self?.sessionManager?.estimatedProgress = wv.estimatedProgress
            }
        }

        loadingObservation = webView.observe(\.isLoading, options: [.new]) { [weak self] wv, _ in
            Task { @MainActor [weak self] in
                self?.sessionManager?.isLoading = wv.isLoading
                if !wv.isLoading {
                    wv.scrollView.refreshControl?.endRefreshing()
                }
            }
        }

        canGoBackObservation = webView.observe(\.canGoBack, options: [.new]) { [weak self] wv, _ in
            Task { @MainActor [weak self] in
                self?.sessionManager?.canGoBack = wv.canGoBack
            }
        }

        urlObservation = webView.observe(\.url, options: [.new]) { [weak self] wv, _ in
            Task { @MainActor [weak self] in
                guard let url = wv.url else { return }
                self?.syncURLState(url)
            }
        }

        // Observe contentOffset via KVO instead of hijacking WKWebView.scrollView.delegate,
        // preserving WebKit's internal scroll/touch/zoom delegate chain on iOS.
        contentOffsetObservation = webView.scrollView.observe(\.contentOffset, options: [.new]) { [weak self] scrollView, _ in
            let offsetY = scrollView.contentOffset.y
            Task { @MainActor [weak self] in
                self?.handleScrollOffsetChange(offsetY)
            }
        }
    }

    @objc private func handlePullToRefresh(_ sender: UIRefreshControl) {
        let feedback = UIImpactFeedbackGenerator(style: .light)
        feedback.impactOccurred()
        sessionManager?.reload()
    }

    private func syncURLState(_ url: URL) {
        sessionManager?.currentURL = url
        sessionManager?.isAuthScreen = URLRouter.isAuthOrChallengePage(url)
    }

    // MARK: - WKNavigationDelegate

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        // Only intercept top-level frame navigations for routing/blocking decisions.
        if let targetFrame = navigationAction.targetFrame, !targetFrame.isMainFrame {
            decisionHandler(.allow)
            return
        }

        let decision = URLRouter.decidePolicy(
            for: url,
            blockReelsFeed: preferences.blockReelsAndLockSharedVideoScroll,
            rawModeKillSwitch: preferences.rawModeKillSwitch
        )

        switch decision {
        case .allowInWebView:
            decisionHandler(.allow)
        case .blockAppDeepLink:
            decisionHandler(.cancel)
        case .blockInfiniteReelsFeed:
            decisionHandler(.cancel)
            sessionManager?.showToast("Onglet Reels bloqué (anti-dumbscrolling)")
            if webView.url == nil || URLRouter.isInfiniteReelsFeed(webView.url!) {
                webView.load(URLRequest(url: URLRouter.homeURL))
            }
        case .openInExternalSafari(let externalURL):
            decisionHandler(.cancel)
            sessionManager?.externalURLToPresent = externalURL
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        sessionManager?.lastErrorMessage = nil
        sessionManager?.applyCurrentFilters()
        if let url = webView.url {
            syncURLState(url)
        }
        sessionManager?.isInitialRenderReady = true
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleNavigationError(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleNavigationError(error)
    }

    private func handleNavigationError(_ error: Error) {
        let nsError = error as NSError
        // Ignore cancelled requests caused by rapid tab switching or SPA routing.
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 {
            return
        }
        sessionManager?.isInitialRenderReady = true
        sessionManager?.lastErrorMessage = error.localizedDescription
    }

    // MARK: - WKUIDelegate

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let url = navigationAction.request.url else { return nil }
        let decision = URLRouter.decidePolicy(
            for: url,
            blockReelsFeed: preferences.blockReelsAndLockSharedVideoScroll,
            rawModeKillSwitch: preferences.rawModeKillSwitch
        )
        switch decision {
        case .allowInWebView:
            webView.load(URLRequest(url: url))
        case .openInExternalSafari(let externalURL):
            sessionManager?.externalURLToPresent = externalURL
        case .blockInfiniteReelsFeed:
            sessionManager?.showToast("Onglet Reels bloqué (anti-dumbscrolling)")
        case .blockAppDeepLink:
            break
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        if URLRouter.isInstagramHost(origin.host) {
            decisionHandler(.prompt)
        } else {
            decisionHandler(.deny)
        }
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == FilterEngine.messageHandlerName,
              let body = message.body as? [String: Any],
              let type = body["type"] as? String else {
            return
        }

        switch type {
        case "reelsBlocked":
            sessionManager?.showToast("Reels infinis bloqués · Retour à l’Accueil")
        case "sharedReelScrollLocked":
            let now = Date()
            if now.timeIntervalSince(lastSharedReelLockToastDate) > 4.0 {
                lastSharedReelLockToastDate = now
                sessionManager?.showToast("Vidéo partagée · enchaînement bloqué")
            }
        case "urlChanged":
            if let urlString = body["url"] as? String, let url = URL(string: urlString) {
                syncURLState(url)
                scrollTracker.reset()
            }
        default:
            break
        }
    }

    // MARK: - Scroll Tracking (KVO)

    private func handleScrollOffsetChange(_ offsetY: CGFloat) {
        if abs(offsetY - lastObservedScrollY) < 4 && offsetY > 16 {
            return
        }
        lastObservedScrollY = offsetY

        // Skip scroll tracking on auth/login screens or single-reel locked views.
        if sessionManager?.isAuthScreen == true {
            scrollTracker.reset()
            return
        }
        if let url = webView?.url, URLRouter.isSingleSharedReel(url) {
            return
        }
        scrollTracker.handleScroll(offsetY: offsetY, sensitivity: preferences.scrollAwarenessLevel)
    }

    deinit {
        progressObservation?.invalidate()
        loadingObservation?.invalidate()
        canGoBackObservation?.invalidate()
        urlObservation?.invalidate()
        contentOffsetObservation?.invalidate()
    }
}
