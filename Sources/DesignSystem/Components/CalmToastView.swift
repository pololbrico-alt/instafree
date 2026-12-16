import SwiftUI

/// Calm, non-intrusive inline toast banner for feed/reel/settings feedback.
struct CalmToastView: View {
    let symbolName: String
    let message: String

    var body: some View {
        HStack(spacing: ThemeTokens.Spacing.xs) {
            Image(systemName: symbolName)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ThemeTokens.Colors.textSecondary)

            Text(message)
                .font(ThemeTokens.Typography.metadata)
                .foregroundStyle(ThemeTokens.Colors.textPrimary)
                .lineLimit(2)
        }
        .padding(.horizontal, ThemeTokens.Spacing.md)
        .padding(.vertical, ThemeTokens.Spacing.xs)
        .background(ThemeTokens.Colors.surfaceTertiary.opacity(0.96))
        .clipShape(Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .stroke(ThemeTokens.Colors.separatorStrong, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}
