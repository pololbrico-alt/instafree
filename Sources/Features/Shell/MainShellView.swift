import SwiftUI
import UIKit

/// Root full-screen shell (Option 1): persistent Instagram WebView edge-to-edge,
/// contextual back & Bidouille pills, progressive anti-scroll bar, and compact native tab bar.
struct MainShellView: View {
    @Bindable var preferences: AppPreferences
    @Bindable var sessionManager: WebSessionManager
    let networkMonitor: NetworkMonitor

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var activeSection: AppSection = .home
    @State private var showSettings: Bool = false
    @State private var isKeyboardVisible: Bool = false

    private var shouldShowTabBar: Bool {
        !isKeyboardVisible && !sessionManager.isAuthScreen
    }

    private var shouldShowSettingsPill: Bool {
        activeSection == .profile || sessionManager.lastErrorMessage != nil || !networkMonitor.isConnected
    }

    var body: some View {
        ZStack {
            ThemeTokens.Colors.backgroundPrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    PersistentWebView(webView: sessionManager.webView)
                        .opacity(sessionManager.isInitialRenderReady ? 1.0 : 0.0)
                        .animation(
                            ThemeTokens.Motion.easeOut(ThemeTokens.Motion.normal, reduceMotion: reduceMotion),
                            value: sessionManager.isInitialRenderReady
                        )

                    if let errorMessage = sessionManager.lastErrorMessage {
                        StateOverlayView(
                            symbolName: networkMonitor.isConnected ? "exclamationmark.triangle" : "wifi.slash",
                            title: networkMonitor.isConnected ? "Impossible de charger la page" : "Connexion interrompue",
                            message: networkMonitor.isConnected
                                ? errorMessage
                                : "Vérifie ton réseau Wi-Fi ou cellulaire puis réessaie.",
                            primaryActionTitle: "Réessayer",
                            secondaryActionTitle: "Ouvrir Réglages & Bidouille",
                            onPrimaryAction: {
                                sessionManager.reload()
                            },
                            onSecondaryAction: {
                                showSettings = true
                            }
                        )
                    } else if !networkMonitor.isConnected && !sessionManager.isInitialRenderReady {
                        StateOverlayView(
                            symbolName: "wifi.slash",
                            title: "Tu es hors connexion",
                            message: "InstaFree chargera ton fil dès que la connexion Internet reviendra.",
                            primaryActionTitle: "Réessayer",
                            secondaryActionTitle: "Ouvrir Réglages & Bidouille",
                            onPrimaryAction: {
                                sessionManager.reload()
                            },
                            onSecondaryAction: {
                                showSettings = true
                            }
                        )
                    }

                    VStack(spacing: ThemeTokens.Spacing.xs) {
                        LoadingBarView(
                            progress: sessionManager.estimatedProgress,
                            isLoading: sessionManager.isLoading
                        )

                        contextualTopControls
                    }

                    if let toast = sessionManager.toastMessage {
                        VStack {
                            Spacer()
                            CalmToastView(symbolName: "shield.lefthalf.filled", message: toast)
                                .padding(.bottom, ThemeTokens.Spacing.md)
                                .padding(.horizontal, ThemeTokens.Spacing.md)
                        }
                        .transition(.opacity)
                        .allowsHitTesting(false)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if shouldShowTabBar {
                    ScrollAwarenessBar(
                        state: sessionManager.scrollTracker.state,
                        onScrollToTop: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            sessionManager.scrollToTop()
                        }
                    )

                    NativeTabBar(
                        activeSection: $activeSection,
                        onSelectSection: { section, isReselect in
                            sessionManager.navigateToSection(section, isReselect: isReselect)
                        },
                        onLongPressProfile: {
                            showSettings = true
                        }
                    )
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView(
                preferences: preferences,
                sessionManager: sessionManager,
                networkMonitor: networkMonitor
            )
            .presentationBackground(ThemeTokens.Colors.backgroundPrimary)
        }
        .sheet(item: externalLinkBinding) { item in
            SafariSheetView(url: item.url)
                .ignoresSafeArea()
        }
        .onChange(of: sessionManager.currentURL) { _, newURL in
            if let inferred = URLRouter.inferredSection(for: newURL) {
                activeSection = inferred
            }
        }
        .onChange(of: networkMonitor.isConnected) { wasConnected, isNowConnected in
            if !wasConnected && isNowConnected && sessionManager.lastErrorMessage != nil {
                sessionManager.reload()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            DispatchQueue.main.async {
                if !isKeyboardVisible {
                    isKeyboardVisible = true
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            DispatchQueue.main.async {
                if isKeyboardVisible {
                    isKeyboardVisible = false
                }
            }
        }
    }

    private var contextualTopControls: some View {
        HStack {
            if sessionManager.canGoBack {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    sessionManager.goBack()
                } label: {
                    HStack(spacing: ThemeTokens.Spacing.xxs) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Retour")
                            .font(ThemeTokens.Typography.metadata.weight(.medium))
                    }
                    .foregroundStyle(ThemeTokens.Colors.textPrimary)
                    .padding(.horizontal, ThemeTokens.Spacing.sm)
                    .frame(minHeight: ThemeTokens.Spacing.pillHeight)
                    .background(ThemeTokens.Colors.surfaceSecondary.opacity(0.92))
                    .clipShape(Capsule(style: .continuous))
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(ThemeTokens.Colors.separatorStrong, lineWidth: 0.75)
                    )
                }
                .buttonStyle(.plain)
                .frame(minWidth: ThemeTokens.Spacing.minTouchTarget, minHeight: ThemeTokens.Spacing.minTouchTarget)
                .accessibilityLabel("Revenir à la page précédente")
                .accessibilityIdentifier("nav.backPill")
            }

            Spacer()

            if shouldShowSettingsPill {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(ThemeTokens.Colors.textPrimary)
                        .frame(width: ThemeTokens.Spacing.pillHeight, height: ThemeTokens.Spacing.pillHeight)
                        .background(ThemeTokens.Colors.surfaceSecondary.opacity(0.92))
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .stroke(ThemeTokens.Colors.separatorStrong, lineWidth: 0.75)
                        )
                }
                .buttonStyle(.plain)
                .frame(minWidth: ThemeTokens.Spacing.minTouchTarget, minHeight: ThemeTokens.Spacing.minTouchTarget)
                .accessibilityLabel("Ouvrir Réglages et Bidouille")
                .accessibilityIdentifier("nav.settingsButton")
            }
        }
        .padding(.horizontal, ThemeTokens.Spacing.md)
    }

    private var externalLinkBinding: Binding<ExternalURLItem?> {
        Binding(
            get: {
                sessionManager.externalURLToPresent.map { ExternalURLItem(url: $0) }
            },
            set: { newValue in
                sessionManager.externalURLToPresent = newValue?.url
            }
        )
    }
}

private struct ExternalURLItem: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}
