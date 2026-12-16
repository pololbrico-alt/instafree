import Foundation

enum URLRouteDecision: Equatable {
    case allowInWebView
    case blockInfiniteReelsFeed
    case blockAppDeepLink
    case openInExternalSafari(URL)
}

/// Pure URL classification and routing helper for Instagram Web.
enum URLRouter {
    static let homeURL = URL(string: "https://www.instagram.com/")!
    static let exploreURL = URL(string: "https://www.instagram.com/explore/")!
    static let messagesURL = URL(string: "https://www.instagram.com/direct/inbox/")!

    private static let allowedWebViewHostSuffixes = [
        "instagram.com",
        "cdninstagram.com",
        "fbcdn.net",
        "facebook.com",
        "fbsbx.com",
        "meta.com"
    ]

    private static let blockedDeepLinkSchemes = [
        "instagram",
        "itms-apps",
        "itms-appss"
    ]

    static func decidePolicy(
        for url: URL,
        blockReelsFeed: Bool,
        rawModeKillSwitch: Bool
    ) -> URLRouteDecision {
        let scheme = (url.scheme ?? "").lowercased()

        if blockedDeepLinkSchemes.contains(scheme) {
            return .blockAppDeepLink
        }

        if scheme == "about" || scheme == "blob" || scheme == "data" {
            return .allowInWebView
        }

        guard scheme == "http" || scheme == "https" else {
            return .blockAppDeepLink
        }

        guard isAllowedWebViewHost(url.host) else {
            return .openInExternalSafari(url)
        }

        if !rawModeKillSwitch && blockReelsFeed && isInfiniteReelsFeed(url) {
            return .blockInfiniteReelsFeed
        }

        return .allowInWebView
    }

    static func isAllowedWebViewHost(_ host: String?) -> Bool {
        guard let host = host?.lowercased(), !host.isEmpty else { return false }
        return allowedWebViewHostSuffixes.contains { suffix in
            host == suffix || host.hasSuffix("." + suffix)
        }
    }

    /// True ONLY for the infinite Reels discovery feed (`/reels` or `/reels/...`),
    /// preserving `/reel/<ID>` for friend-shared single videos.
    static func isInfiniteReelsFeed(_ url: URL) -> Bool {
        guard isInstagramHost(url.host) else { return false }
        let path = normalizedPath(url)
        return path == "/reels" || path.hasPrefix("/reels/")
    }

    /// True for a single video permalink (`/reel/<ID>`), where playback is allowed
    /// while anti-scroll chaining is enforced.
    static func isSingleSharedReel(_ url: URL) -> Bool {
        guard isInstagramHost(url.host) else { return false }
        let path = normalizedPath(url)
        return path.hasPrefix("/reel/") && path.count > "/reel/".count
    }

    static func isAuthOrChallengePage(_ url: URL) -> Bool {
        guard isInstagramHost(url.host) else { return false }
        let path = normalizedPath(url)
        let authPrefixes = [
            "/accounts/login",
            "/accounts/emailsignup",
            "/accounts/onetap",
            "/accounts/password",
            "/challenge",
            "/two_factor",
            "/consent"
        ]
        return authPrefixes.contains { path == $0 || path.hasPrefix($0 + "/") }
    }

    static func inferredSection(for url: URL) -> AppSection? {
        guard isInstagramHost(url.host) else { return nil }
        let path = normalizedPath(url)

        if path == "/" || path.isEmpty {
            return .home
        }
        if path == "/explore" || path.hasPrefix("/explore/") {
            return .search
        }
        if path == "/direct" || path.hasPrefix("/direct/") {
            return .messages
        }
        if path == "/create" || path.hasPrefix("/create/") {
            return .create
        }
        return nil
    }

    static func isInstagramHost(_ host: String?) -> Bool {
        guard let host = host?.lowercased() else { return false }
        return host == "instagram.com" || host.hasSuffix(".instagram.com")
    }

    private static func normalizedPath(_ url: URL) -> String {
        let path = url.path.lowercased()
        if path.count > 1 && path.hasSuffix("/") {
            return String(path.dropLast())
        }
        return path
    }
}
