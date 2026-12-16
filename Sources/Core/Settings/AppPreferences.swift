import Foundation
import Observation

enum ScrollAwarenessSensitivity: String, CaseIterable, Identifiable {
    case fromFirstScroll
    case moderate
    case strict
    case off

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fromFirstScroll: return "Dès le 1er scroll"
        case .moderate: return "Modéré"
        case .strict: return "Agressif"
        case .off: return "Désactivé"
        }
    }

    var description: String {
        switch self {
        case .fromFirstScroll:
            return "Affiche un repère discret dès le début du défilement, puis grandit progressivement."
        case .moderate:
            return "Apparaît après quelques publications et augmente lentement."
        case .strict:
            return "S’agrandit rapidement dès les premiers mouvements pour casser le réflexe."
        case .off:
            return "N’affiche aucun rappel de défilement."
        }
    }

    /// Scroll offset (in points) required before the indicator appears.
    var activationThresholdPoints: CGFloat {
        switch self {
        case .fromFirstScroll: return 24
        case .moderate: return 650
        case .strict: return 12
        case .off: return .greatestFiniteMagnitude
        }
    }

    /// Cumulative scroll distance (in points) to reach 100% presence.
    var fullIntensityDistancePoints: CGFloat {
        switch self {
        case .fromFirstScroll: return 4200
        case .moderate: return 6500
        case .strict: return 1800
        case .off: return .greatestFiniteMagnitude
        }
    }
}

enum UserAgentMode: String, CaseIterable, Identifiable {
    case iphoneSafari
    case ipadDesktop

    var id: String { rawValue }

    var title: String {
        switch self {
        case .iphoneSafari: return "iPhone Safari (Défaut)"
        case .ipadDesktop: return "iPad / Bureau"
        }
    }

    var userAgentString: String {
        switch self {
        case .iphoneSafari:
            return "Mozilla/5.0 (iPhone; CPU iPhone OS 17_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Mobile/15E148 Safari/604.1"
        case .ipadDesktop:
            return "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15"
        }
    }
}

/// Persistent user preferences for InstaFree filters, anti-dumbscroll, and advanced tweaks.
@Observable
@MainActor
final class AppPreferences {
    private enum Keys {
        static let hideWebNavigationAndAppPrompts = "pref.hideWebNavigationAndAppPrompts"
        static let blockReelsAndLockSharedVideoScroll = "pref.blockReelsAndLockSharedVideoScroll"
        static let reduceSponsoredAndSuggestions = "pref.reduceSponsoredAndSuggestions"
        static let hideLikeAndViewCounts = "pref.hideLikeAndViewCounts"
        static let hideStoriesBar = "pref.hideStoriesBar"
        static let disableVideoAutoplay = "pref.disableVideoAutoplay"
        static let rawModeKillSwitch = "pref.rawModeKillSwitch"
        static let scrollAwarenessLevel = "pref.scrollAwarenessLevel"
        static let userAgentMode = "pref.userAgentMode"
    }

    private let defaults: UserDefaults

    var hideWebNavigationAndAppPrompts: Bool {
        didSet { defaults.set(hideWebNavigationAndAppPrompts, forKey: Keys.hideWebNavigationAndAppPrompts) }
    }

    var blockReelsAndLockSharedVideoScroll: Bool {
        didSet { defaults.set(blockReelsAndLockSharedVideoScroll, forKey: Keys.blockReelsAndLockSharedVideoScroll) }
    }

    var reduceSponsoredAndSuggestions: Bool {
        didSet { defaults.set(reduceSponsoredAndSuggestions, forKey: Keys.reduceSponsoredAndSuggestions) }
    }

    var hideLikeAndViewCounts: Bool {
        didSet { defaults.set(hideLikeAndViewCounts, forKey: Keys.hideLikeAndViewCounts) }
    }

    var hideStoriesBar: Bool {
        didSet { defaults.set(hideStoriesBar, forKey: Keys.hideStoriesBar) }
    }

    var disableVideoAutoplay: Bool {
        didSet { defaults.set(disableVideoAutoplay, forKey: Keys.disableVideoAutoplay) }
    }

    var rawModeKillSwitch: Bool {
        didSet { defaults.set(rawModeKillSwitch, forKey: Keys.rawModeKillSwitch) }
    }

    var scrollAwarenessLevel: ScrollAwarenessSensitivity {
        didSet { defaults.set(scrollAwarenessLevel.rawValue, forKey: Keys.scrollAwarenessLevel) }
    }

    var userAgentMode: UserAgentMode {
        didSet { defaults.set(userAgentMode.rawValue, forKey: Keys.userAgentMode) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.hideWebNavigationAndAppPrompts = defaults.object(forKey: Keys.hideWebNavigationAndAppPrompts) as? Bool ?? true
        self.blockReelsAndLockSharedVideoScroll = defaults.object(forKey: Keys.blockReelsAndLockSharedVideoScroll) as? Bool ?? true
        self.reduceSponsoredAndSuggestions = defaults.object(forKey: Keys.reduceSponsoredAndSuggestions) as? Bool ?? true
        self.hideLikeAndViewCounts = defaults.object(forKey: Keys.hideLikeAndViewCounts) as? Bool ?? false
        self.hideStoriesBar = defaults.object(forKey: Keys.hideStoriesBar) as? Bool ?? false
        self.disableVideoAutoplay = defaults.object(forKey: Keys.disableVideoAutoplay) as? Bool ?? false
        self.rawModeKillSwitch = defaults.object(forKey: Keys.rawModeKillSwitch) as? Bool ?? false

        if let rawSensitivity = defaults.string(forKey: Keys.scrollAwarenessLevel),
           let parsed = ScrollAwarenessSensitivity(rawValue: rawSensitivity) {
            self.scrollAwarenessLevel = parsed
        } else {
            self.scrollAwarenessLevel = .fromFirstScroll
        }

        if let rawUA = defaults.string(forKey: Keys.userAgentMode),
           let parsedUA = UserAgentMode(rawValue: rawUA) {
            self.userAgentMode = parsedUA
        } else {
            self.userAgentMode = .iphoneSafari
        }
    }

    /// Summary of active rules for the diagnostic report.
    var activeFilterSummary: [String] {
        if rawModeKillSwitch {
            return ["Mode Brut actif (tous filtres désactivés)"]
        }
        var items: [String] = []
        if hideWebNavigationAndAppPrompts { items.append("Masquage nav web & popups app") }
        if blockReelsAndLockSharedVideoScroll { items.append("Blocage Reels & anti-scroll /reel/ID") }
        if reduceSponsoredAndSuggestions { items.append("Réduction Sponsorisé/Suggestions (Exp.)") }
        if hideLikeAndViewCounts { items.append("Masquage compteurs likes/vues") }
        if hideStoriesBar { items.append("Masquage Stories") }
        if disableVideoAutoplay { items.append("Autoplay vidéo bloqué") }
        items.append("Rappel scroll: \(scrollAwarenessLevel.title)")
        return items
    }
}
