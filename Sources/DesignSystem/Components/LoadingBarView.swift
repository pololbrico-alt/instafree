import SwiftUI

/// Ultra-minimal 2pt progress bar displayed subtly during real page loads.
struct LoadingBarView: View {
    let progress: Double
    let isLoading: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let clamped = min(max(progress, 0.05), 1.0)
            Rectangle()
                .fill(ThemeTokens.Colors.accentSubtle.opacity(isLoading ? 0.72 : 0.0))
                .frame(width: geometry.size.width * clamped, height: 2)
                .animation(ThemeTokens.Motion.easeOut(ThemeTokens.Motion.fast, reduceMotion: reduceMotion), value: clamped)
                .animation(ThemeTokens.Motion.easeOut(ThemeTokens.Motion.normal, reduceMotion: reduceMotion), value: isLoading)
        }
        .frame(height: 2)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
