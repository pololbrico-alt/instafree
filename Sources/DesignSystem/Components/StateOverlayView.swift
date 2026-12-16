import SwiftUI

/// Reusable editorial dark overlay for offline, error, or empty states.
struct StateOverlayView: View {
    let symbolName: String
    let title: String
    let message: String
    let primaryActionTitle: String
    let secondaryActionTitle: String?
    let onPrimaryAction: () -> Void
    let onSecondaryAction: (() -> Void)?

    init(
        symbolName: String,
        title: String,
        message: String,
        primaryActionTitle: String,
        secondaryActionTitle: String? = nil,
        onPrimaryAction: @escaping () -> Void,
        onSecondaryAction: (() -> Void)? = nil
    ) {
        self.symbolName = symbolName
        self.title = title
        self.message = message
        self.primaryActionTitle = primaryActionTitle
        self.secondaryActionTitle = secondaryActionTitle
        self.onPrimaryAction = onPrimaryAction
        self.onSecondaryAction = onSecondaryAction
    }

    var body: some View {
        ZStack {
            ThemeTokens.Colors.backgroundPrimary
                .ignoresSafeArea()

            VStack(spacing: ThemeTokens.Spacing.lg) {
                Image(systemName: symbolName)
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(ThemeTokens.Colors.textSecondary)
                    .accessibilityHidden(true)

                VStack(spacing: ThemeTokens.Spacing.xs) {
                    Text(title)
                        .font(ThemeTokens.Typography.mainTitle)
                        .foregroundStyle(ThemeTokens.Colors.textPrimary)
                        .multilineTextAlignment(.center)

                    Text(message)
                        .font(ThemeTokens.Typography.body)
                        .foregroundStyle(ThemeTokens.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, ThemeTokens.Spacing.lg)

                VStack(spacing: ThemeTokens.Spacing.sm) {
                    Button(action: onPrimaryAction) {
                        Text(primaryActionTitle)
                            .font(ThemeTokens.Typography.contentTitle)
                            .foregroundStyle(ThemeTokens.Colors.backgroundPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: ThemeTokens.Spacing.minTouchTarget)
                            .background(ThemeTokens.Colors.accent)
                            .clipShape(RoundedRectangle(cornerRadius: ThemeTokens.Radius.md, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    if let secondaryActionTitle, let onSecondaryAction {
                        Button(action: onSecondaryAction) {
                            Text(secondaryActionTitle)
                                .font(ThemeTokens.Typography.body)
                                .foregroundStyle(ThemeTokens.Colors.textSecondary)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: ThemeTokens.Spacing.minTouchTarget)
                                .background(ThemeTokens.Colors.surfaceSecondary)
                                .clipShape(RoundedRectangle(cornerRadius: ThemeTokens.Radius.md, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: ThemeTokens.Radius.md, style: .continuous)
                                        .stroke(ThemeTokens.Colors.separator, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: 280)
            }
            .padding(ThemeTokens.Spacing.lg)
        }
        .accessibilityElement(children: .contain)
    }
}
