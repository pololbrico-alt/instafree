import SwiftUI

/// Progressive, non-dismissible anti-dumbscroll indicator.
/// Appears from the very first scroll and calmly grows in height and presence
/// as continuous downward scrolling increases.
struct ScrollAwarenessBar: View {
    let state: ScrollAwarenessState
    let onScrollToTop: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if state.isVisible {
            let level = state.intensityProgress
            let barHeight = 28.0 + (level * 44.0) // 28pt initially -> up to 72pt

            VStack(spacing: ThemeTokens.Spacing.xxs) {
                HStack(spacing: ThemeTokens.Spacing.xs) {
                    Circle()
                        .fill(level > 0.65 ? ThemeTokens.Colors.warningSubtle : ThemeTokens.Colors.textSecondary)
                        .frame(width: 6, height: 6)
                        .accessibilityHidden(true)

                    Text(state.headline)
                        .font(level > 0.5 ? ThemeTokens.Typography.metadata.weight(.medium) : ThemeTokens.Typography.caption)
                        .foregroundStyle(level > 0.65 ? ThemeTokens.Colors.textPrimary : ThemeTokens.Colors.textSecondary)
                        .lineLimit(1)

                    Spacer(minLength: ThemeTokens.Spacing.xs)

                    Button(action: onScrollToTop) {
                        HStack(spacing: ThemeTokens.Spacing.xxs) {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Haut")
                                .font(ThemeTokens.Typography.caption)
                        }
                        .foregroundStyle(ThemeTokens.Colors.textPrimary)
                        .padding(.horizontal, ThemeTokens.Spacing.xs)
                        .padding(.vertical, ThemeTokens.Spacing.xxs)
                        .background(ThemeTokens.Colors.surfaceTertiary)
                        .clipShape(Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Revenir en haut de la page")
                }

                if level > 0.32 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(ThemeTokens.Colors.separator)
                                .frame(height: 3)

                            Capsule()
                                .fill(level > 0.65 ? ThemeTokens.Colors.warningSubtle : ThemeTokens.Colors.accentSubtle)
                                .frame(width: max(8, geo.size.width * level), height: 3)
                        }
                    }
                    .frame(height: 3)
                    .transition(.opacity)
                }

                if level > 0.68 {
                    Text(state.subheadline)
                        .font(ThemeTokens.Typography.caption)
                        .foregroundStyle(ThemeTokens.Colors.textMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineLimit(1)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, ThemeTokens.Spacing.md)
            .padding(.vertical, ThemeTokens.Spacing.xs)
            .frame(minHeight: barHeight)
            .background(ThemeTokens.Colors.surfaceSecondary.opacity(0.96))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(ThemeTokens.Colors.separatorStrong)
                    .frame(height: 0.5)
            }
            .animation(ThemeTokens.Motion.easeOut(ThemeTokens.Motion.normal, reduceMotion: reduceMotion), value: state.intensityProgress)
            .accessibilityElement(children: .contain)
        }
    }
}
