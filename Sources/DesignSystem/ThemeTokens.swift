import SwiftUI
import UIKit

/// Centralized design system tokens for InstaFree.
/// All colors, spacing, typography, radii, and motion durations must live here.
enum ThemeTokens {
    enum Colors {
        // MARK: - Core Surfaces & Text (Spec-locked hex values)
        static let backgroundPrimary = Color(hex: 0x080808)
        static let surfaceSecondary = Color(hex: 0x121212)
        static let surfaceTertiary = Color(hex: 0x1B1B1B)

        static let textPrimary = Color(hex: 0xF5F5F5)
        static let textSecondary = Color(hex: 0xA0A0A0)
        static let textMuted = Color(hex: 0x707070)

        static let separator = Color.white.opacity(0.08)
        static let separatorStrong = Color.white.opacity(0.14)

        static let accent = Color(hex: 0xF5F5F5)
        static let accentSubtle = Color(hex: 0xD4D4D8)

        // MARK: - Muted Semantic Accents
        static let warningSubtle = Color(hex: 0xD4A857)
        static let dangerSubtle = Color(hex: 0xD95C5C)

        // MARK: - UIKit Equivalents (for WKWebView & SFSafariViewController)
        static let uiBackgroundPrimary = UIColor(hex: 0x080808)
        static let uiSurfaceSecondary = UIColor(hex: 0x121212)
        static let uiTextPrimary = UIColor(hex: 0xF5F5F5)
        static let uiTextSecondary = UIColor(hex: 0xA0A0A0)
    }

    enum Typography {
        /// Main screen titles (e.g., Settings sheet header)
        static let mainTitle = Font.system(.title2, design: .default).weight(.semibold)
        /// Section headers
        static let sectionTitle = Font.system(.subheadline, design: .default).weight(.semibold)
        /// Row / card titles
        static let contentTitle = Font.system(.body, design: .default).weight(.medium)
        /// Standard readable copy
        static let body = Font.system(.subheadline, design: .default).weight(.regular)
        /// Explanatory metadata & secondary hints
        static let metadata = Font.system(.footnote, design: .default).weight(.regular)
        /// Compact labels & badges
        static let caption = Font.system(.caption2, design: .default).weight(.medium)
        /// Monospace diagnostic info
        static let mono = Font.system(.caption, design: .monospaced)
    }

    /// Strict 4pt spatial grid
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48

        static let tabBarHeight: CGFloat = 52
        static let minTouchTarget: CGFloat = 44
        static let pillHeight: CGFloat = 36
    }

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let pill: CGFloat = 999
    }

    enum Motion {
        static let fast: Double = 0.16
        static let normal: Double = 0.22
        static let calm: Double = 0.30

        static func easeOut(_ duration: Double = normal, reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: duration)
        }
    }
}

private extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

private extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}
