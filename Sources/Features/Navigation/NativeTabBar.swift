import SwiftUI
import UIKit

/// Compact, native bottom navigation bar mirroring Instagram's 5-slot layout without Reels.
/// Long-pressing the Profile tab opens the Bidouille / Settings sheet from anywhere.
struct NativeTabBar: View {
    @Binding var activeSection: AppSection
    let onSelectSection: (AppSection, Bool) -> Void
    let onLongPressProfile: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppSection.allCases) { section in
                let isSelected = (activeSection == section)

                Button {
                    triggerLightHaptic()
                    let isReselect = (activeSection == section)
                    if section != .create {
                        activeSection = section
                    }
                    onSelectSection(section, isReselect)
                } label: {
                    VStack(spacing: ThemeTokens.Spacing.xxs) {
                        Image(systemName: section.symbolName(isSelected: isSelected))
                            .font(.system(size: isSelected ? 21 : 20, weight: isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? ThemeTokens.Colors.textPrimary : ThemeTokens.Colors.textSecondary)
                            .frame(height: 24)

                        Circle()
                            .fill(isSelected ? ThemeTokens.Colors.accent : .clear)
                            .frame(width: 4, height: 4)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: ThemeTokens.Spacing.tabBarHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.45)
                        .onEnded { _ in
                            if section == .profile {
                                triggerMediumHaptic()
                                onLongPressProfile()
                            }
                        }
                )
                .accessibilityIdentifier(section.accessibilityIdentifier)
                .accessibilityLabel(section.title)
                .accessibilityHint(section == .profile ? "Appui long pour ouvrir les réglages InstaFree" : "")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.horizontal, ThemeTokens.Spacing.xs)
        .background(ThemeTokens.Colors.backgroundPrimary)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(ThemeTokens.Colors.separator)
                .frame(height: 0.5)
        }
        .animation(ThemeTokens.Motion.easeOut(ThemeTokens.Motion.fast, reduceMotion: reduceMotion), value: activeSection)
    }

    private func triggerLightHaptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func triggerMediumHaptic() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}
