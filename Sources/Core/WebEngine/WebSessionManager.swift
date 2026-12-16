import Foundation
import Observation
import UIKit
import WebKit

/// Owns the single persistent WKWebView and manages session-safe configuration,
/// dark styling, User-Agent switching, and cache maintenance.
@Observable
@MainActor
final class WebSessionManager {
    let webView: WKWebView
    let coordinator: InstagramWebCoordinator
    let scrollTracker = ScrollAwarenessTracker()

    var currentURL: URL = URLRouter.homeURL
    var isLoading: Bool = false
    var estimatedProgress: Double = 0.0
    var canGoBack: Bool = false
    var isInitialRenderReady: Bool = false
    var isAuthScreen: Bool = false
    var lastErrorMessage: String?
    var toastMessage: String?
    var externalURLToPresent: URL?

    private let preferences: AppPreferences
    private let skipInitialLoad: Bool
    private var toastDismissTask: Task<Void, Never>?

    init(preferences: AppPreferences, skipInitialLoad: Bool = false) {
        self.preferences = preferences
        self.skipInitialLoad = skipInitialLoad

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = preferences.disableVideoAutoplay ? .all : []

        let contentController = WKUserContentController()
        let antiFlashScript = WKUserScript(
            source: FilterEngine.antiFlashbangScript(),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
        contentController.addUserScript(antiFlashScript)
        config.userContentController = contentController

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isOpaque = false
        wv.backgroundColor = ThemeTokens.Colors.uiBackgroundPrimary
        wv.scrollView.backgroundColor = ThemeTokens.Colors.uiBackgroundPrimary
        wv.scrollView.indicatorStyle = .white
        wv.overrideUserInterfaceStyle = .dark
        wv.allowsBackForwardNavigationGestures = true
        wv.customUserAgent = preferences.userAgentMode.userAgentString
        if #available(iOS 16.4, *) {
            wv.isInspectable = true
        }

        self.webView = wv
        self.coordinator = InstagramWebCoordinator(preferences: preferences, scrollTracker: scrollTracker)
        self.coordinator.attach(to: wv, sessionManager: self)

        if !skipInitialLoad {
            loadInitialPage()
        } else {
            isInitialRenderReady = true
        }
    }

    func loadInitialPage() {
        lastErrorMessage = nil
        webView.load(URLRequest(url: URLRouter.homeURL))
    }

    func navigate(to url: URL) {
        lastErrorMessage = nil
        webView.load(URLRequest(url: url))
    }

    func reload() {
        lastErrorMessage = nil
        if webView.url == nil {
            loadInitialPage()
        } else {
            webView.reload()
        }
    }

    func goBack() {
        if webView.canGoBack {
            webView.goBack()
        }
    }

    func scrollToTop() {
        scrollTracker.reset()
        webView.evaluateJavaScript(FilterEngine.scrollToTopScript, completionHandler: nil)
        webView.scrollView.setContentOffset(.zero, animated: true)
    }

    func navigateToSection(_ section: AppSection, isReselect: Bool) {
        switch section {
        case .home:
            if isReselect {
                if URLRouter.inferredSection(for: currentURL) == .home {
                    scrollToTop()
                } else {
                    navigate(to: URLRouter.homeURL)
                }
            } else {
                navigate(to: URLRouter.homeURL)
            }
        case .search:
            if isReselect && URLRouter.inferredSection(for: currentURL) == .search {
                webView.evaluateJavaScript(FilterEngine.focusSearchFromDOMScript, completionHandler: nil)
            } else {
                navigate(to: URLRouter.exploreURL)
            }
        case .create:
            webView.evaluateJavaScript(FilterEngine.openCreateFromDOMScript) { [weak self] result, _ in
                let handled = (result as? Bool) ?? false
                if !handled {
                    self?.showToast("Ouvre l’Accueil pour accéder au bouton Créer (+)")
                }
            }
        case .messages:
            if isReselect && URLRouter.inferredSection(for: currentURL) == .messages {
                scrollToTop()
            } else {
                navigate(to: URLRouter.messagesURL)
            }
        case .profile:
            webView.evaluateJavaScript(FilterEngine.openProfileFromDOMScript) { [weak self] result, _ in
                let handled = (result as? Bool) ?? false
                if !handled {
                    self?.showToast("Profil accessible depuis le bouton Profil de la page")
                }
            }
        }
    }

    /// Re-injects CSS/JS filters immediately without reloading the page.
    func applyCurrentFilters() {
        let snapshot = FilterSnapshot(preferences: preferences)
        let js = FilterEngine.buildFilterScript(preferences: snapshot)
        webView.evaluateJavaScript(js, completionHandler: nil)

        // Update future document-end user script injection while keeping anti-flashbang script.
        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()
        controller.addUserScript(WKUserScript(
            source: FilterEngine.antiFlashbangScript(),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        ))
        controller.addUserScript(WKUserScript(
            source: js,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        ))

        webView.configuration.mediaTypesRequiringUserActionForPlayback = preferences.disableVideoAutoplay ? .all : []
    }

    /// Applies User-Agent change and reloads the active page cleanly.
    func applyUserAgentAndReload() {
        webView.customUserAgent = preferences.userAgentMode.userAgentString
        reload()
    }

    /// Clears ONLY disk and memory caches — preserves login cookies and web storage!
    func clearAssetCachePreservingSession() async {
        let cacheTypes: Set<String> = [
            WKWebsiteDataTypeDiskCache,
            WKWebsiteDataTypeMemoryCache,
            WKWebsiteDataTypeOfflineWebApplicationCache
        ]
        let store = WKWebsiteDataStore.default()
        let records = await store.dataRecords(ofTypes: cacheTypes)
        await store.removeData(ofTypes: cacheTypes, for: records)
        showToast("Cache vidé · session conservée")
        reload()
    }

    /// Full sign-out removing cookies and site storage, then returning to login.
    func signOutAndClearSession() async {
        let store = WKWebsiteDataStore.default()
        let allTypes = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await store.dataRecords(ofTypes: allTypes)
        await store.removeData(ofTypes: allTypes, for: records)
        scrollTracker.reset()
        showToast("Session effacée")
        navigate(to: URLRouter.homeURL)
    }

    func showToast(_ message: String) {
        toastDismissTask?.cancel()
        toastMessage = message
        toastDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(3.0))
            guard !Task.isCancelled else { return }
            self?.toastMessage = nil
        }
    }

    func buildDiagnosticReport(networkDescription: String) -> String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let bundleID = Bundle.main.bundleIdentifier ?? "org.instafree.app"
        let rules = preferences.activeFilterSummary.joined(separator: "\n  - ")

        return """
        InstaFree Diagnostic Report
        Version: \(version) (\(build))
        Bundle ID: \(bundleID)
        iOS: \(UIDevice.current.systemVersion)
        Réseau: \(networkDescription)
        User-Agent: \(preferences.userAgentMode.title)
        URL active: \(currentURL.absoluteString)
        Règles actives:
          - \(rules)
        """
    }
}
