import SwiftUI
import UIKit

/// Native dark sheet for InstaFree modular filters, anti-dumbscroll settings,
/// advanced tweaks ("Bidouille"), diagnostics, and session-safe maintenance.
struct SettingsSheetView: View {
    @Bindable var preferences: AppPreferences
    let sessionManager: WebSessionManager
    let networkMonitor: NetworkMonitor

    @Environment(\.dismiss) private var dismiss
    @State private var showSignOutConfirm = false
    @State private var showDiagnosticDetails = false
    @State private var copiedFeedback = false

    private var bundleID: String {
        Bundle.main.bundleIdentifier ?? "org.instafree.app"
    }

    private var versionLabel: String {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(ver) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: ThemeTokens.Spacing.lg) {
                    if preferences.rawModeKillSwitch {
                        rawModeBanner
                    }

                    sectionCard(title: "Filtres visuels (Option B)") {
                        filterToggleRow(
                            title: "Masquer la barre web & popups « Ouvrir l’app »",
                            description: "Évite la double barre de navigation et coupe les bannières qui poussent vers l’app officielle.",
                            isOn: $preferences.hideWebNavigationAndAppPrompts
                        )
                        divider
                        filterToggleRow(
                            title: "Couper Reels & bloquer le scroll vidéo infini",
                            description: "Bloque l’onglet Reels, tout en laissant lire les vidéos partagées par tes amis sans passer à la suivante.",
                            isOn: $preferences.blockReelsAndLockSharedVideoScroll
                        )
                        divider
                        filterToggleRow(
                            title: "Réduire « Sponsorisé » et « Suggestions »",
                            description: "Masque dans le fil les blocs identifiés comme sponsorisés ou suggérés.",
                            badge: "Expérimental",
                            isOn: $preferences.reduceSponsoredAndSuggestions
                        )
                        divider
                        filterToggleRow(
                            title: "Masquer les compteurs de likes et de vues",
                            description: "Retire les chiffres de popularité visibles tout en gardant les boutons d’interaction actifs.",
                            isOn: $preferences.hideLikeAndViewCounts
                        )
                        divider
                        filterToggleRow(
                            title: "Masquer la rangée des Stories",
                            description: "Active un accueil ultra-calme sans le bandeau de Stories en haut du fil.",
                            isOn: $preferences.hideStoriesBar
                        )
                    }

                    sectionCard(title: "Anti-dumbscrolling & Lecture") {
                        VStack(alignment: .leading, spacing: ThemeTokens.Spacing.xs) {
                            Text("Rappel anti-scroll progressif")
                                .font(ThemeTokens.Typography.contentTitle)
                                .foregroundStyle(ThemeTokens.Colors.textPrimary)

                            Text(preferences.scrollAwarenessLevel.description)
                                .font(ThemeTokens.Typography.metadata)
                                .foregroundStyle(ThemeTokens.Colors.textSecondary)

                            Picker("Sensibilité", selection: $preferences.scrollAwarenessLevel) {
                                ForEach(ScrollAwarenessSensitivity.allCases) { level in
                                    Text(level.title).tag(level)
                                }
                            }
                            .pickerStyle(.segmented)
                            .padding(.top, ThemeTokens.Spacing.xxs)
                        }
                        .padding(ThemeTokens.Spacing.md)

                        divider

                        filterToggleRow(
                            title: "Désactiver la lecture automatique vidéo",
                            description: "Empêche les vidéos de démarrer toutes seules tant que tu ne les touches pas.",
                            isOn: $preferences.disableVideoAutoplay
                        )
                    }

                    sectionCard(title: "Bidouilles avancées") {
                        filterToggleRow(
                            title: "Mode Brut (Tout désactiver)",
                            description: "Coupe instantanément tous les scripts CSS/JS si une mise à jour d’Instagram Web casse un bouton.",
                            badge: "Secours",
                            isOn: $preferences.rawModeKillSwitch
                        )

                        divider

                        VStack(alignment: .leading, spacing: ThemeTokens.Spacing.xs) {
                            Text("Identité navigateur (User-Agent)")
                                .font(ThemeTokens.Typography.contentTitle)
                                .foregroundStyle(ThemeTokens.Colors.textPrimary)

                            Text("Passe en mode iPad/Bureau si Instagram Web limite un envoi ou un message sur mobile. Recharge la page.")
                                .font(ThemeTokens.Typography.metadata)
                                .foregroundStyle(ThemeTokens.Colors.textSecondary)

                            Picker("User-Agent", selection: $preferences.userAgentMode) {
                                ForEach(UserAgentMode.allCases) { mode in
                                    Text(mode.title).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                            .padding(.top, ThemeTokens.Spacing.xxs)
                        }
                        .padding(ThemeTokens.Spacing.md)

                        divider

                        diagnosticBlock
                    }

                    sectionCard(title: "Maintenance & Session") {
                        actionRow(
                            symbol: "arrow.clockwise",
                            title: "Recharger la page active",
                            subtitle: "Actualise Instagram Web sans toucher aux réglages."
                        ) {
                            sessionManager.reload()
                            dismiss()
                        }

                        divider

                        actionRow(
                            symbol: "house",
                            title: "Revenir à l’Accueil",
                            subtitle: "Force le retour propre sur instagram.com."
                        ) {
                            sessionManager.navigate(to: URLRouter.homeURL)
                            dismiss()
                        }

                        divider

                        actionRow(
                            symbol: "internaldrive",
                            title: "Vider le cache images et scripts",
                            subtitle: "Libère du stockage tout en gardant ta session connectée."
                        ) {
                            Task {
                                await sessionManager.clearAssetCachePreservingSession()
                            }
                            dismiss()
                        }

                        divider

                        actionRow(
                            symbol: "rectangle.portrait.and.arrow.right",
                            title: "Se déconnecter d’Instagram",
                            subtitle: "Efface les cookies et le stockage local de cet iPhone.",
                            isDestructive: true
                        ) {
                            showSignOutConfirm = true
                        }
                    }

                    technicalNotesFooter
                }
                .padding(.horizontal, ThemeTokens.Spacing.md)
                .padding(.vertical, ThemeTokens.Spacing.md)
            }
            .background(ThemeTokens.Colors.backgroundPrimary.ignoresSafeArea())
            .navigationTitle("Réglages & Bidouille")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fermer") {
                        dismiss()
                    }
                    .font(ThemeTokens.Typography.contentTitle)
                    .foregroundStyle(ThemeTokens.Colors.textPrimary)
                    .accessibilityIdentifier("settings.closeButton")
                }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: preferences.hideWebNavigationAndAppPrompts) { _, _ in sessionManager.applyCurrentFilters() }
        .onChange(of: preferences.blockReelsAndLockSharedVideoScroll) { _, _ in sessionManager.applyCurrentFilters() }
        .onChange(of: preferences.reduceSponsoredAndSuggestions) { _, _ in sessionManager.applyCurrentFilters() }
        .onChange(of: preferences.hideLikeAndViewCounts) { _, _ in sessionManager.applyCurrentFilters() }
        .onChange(of: preferences.hideStoriesBar) { _, _ in sessionManager.applyCurrentFilters() }
        .onChange(of: preferences.disableVideoAutoplay) { _, _ in sessionManager.applyCurrentFilters() }
        .onChange(of: preferences.rawModeKillSwitch) { _, _ in sessionManager.applyCurrentFilters() }
        .onChange(of: preferences.userAgentMode) { _, _ in sessionManager.applyUserAgentAndReload() }
        .onChange(of: preferences.scrollAwarenessLevel) { _, newValue in
            if newValue == .off {
                sessionManager.scrollTracker.reset()
            }
        }
        .alert("Se déconnecter d’Instagram ?", isPresented: $showSignOutConfirm) {
            Button("Annuler", role: .cancel) {}
            Button("Effacer la session", role: .destructive) {
                Task {
                    await sessionManager.signOutAndClearSession()
                }
                dismiss()
            }
        } message: {
            Text("Tu devras te reconnecter sur instagram.com au prochain lancement.")
        }
    }

    private var rawModeBanner: some View {
        HStack(spacing: ThemeTokens.Spacing.sm) {
            Image(systemName: "wrench.and.screwdriver")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(ThemeTokens.Colors.warningSubtle)

            VStack(alignment: .leading, spacing: 2) {
                Text("Mode Brut activé")
                    .font(ThemeTokens.Typography.contentTitle)
                    .foregroundStyle(ThemeTokens.Colors.textPrimary)
                Text("Tous les filtres sont coupés. Seul le thème sombre anti-flash reste actif.")
                    .font(ThemeTokens.Typography.metadata)
                    .foregroundStyle(ThemeTokens.Colors.textSecondary)
            }
        }
        .padding(ThemeTokens.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ThemeTokens.Colors.surfaceTertiary)
        .clipShape(RoundedRectangle(cornerRadius: ThemeTokens.Radius.md, style: .continuous))
    }

    private var diagnosticBlock: some View {
        VStack(alignment: .leading, spacing: ThemeTokens.Spacing.xs) {
            Button {
                showDiagnosticDetails.toggle()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Console de diagnostic")
                            .font(ThemeTokens.Typography.contentTitle)
                            .foregroundStyle(ThemeTokens.Colors.textPrimary)
                        Text("Inspecte l’URL active, le Bundle ID et les règles injectées.")
                            .font(ThemeTokens.Typography.metadata)
                            .foregroundStyle(ThemeTokens.Colors.textSecondary)
                    }
                    Spacer()
                    Image(systemName: showDiagnosticDetails ? "chevron.up" : "chevron.down")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ThemeTokens.Colors.textMuted)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showDiagnosticDetails {
                VStack(alignment: .leading, spacing: ThemeTokens.Spacing.xxs) {
                    Text("Version : \(versionLabel)")
                    Text("Bundle ID : \(bundleID)")
                    Text("Réseau : \(networkMonitor.interfaceDescription)")
                    Text("URL : \(sessionManager.currentURL.absoluteString)")
                        .lineLimit(2)
                }
                .font(ThemeTokens.Typography.mono)
                .foregroundStyle(ThemeTokens.Colors.textSecondary)
                .padding(ThemeTokens.Spacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ThemeTokens.Colors.backgroundPrimary)
                .clipShape(RoundedRectangle(cornerRadius: ThemeTokens.Radius.sm, style: .continuous))

                Button {
                    UIPasteboard.general.string = sessionManager.buildDiagnosticReport(
                        networkDescription: networkMonitor.interfaceDescription
                    )
                    copiedFeedback = true
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        copiedFeedback = false
                    }
                } label: {
                    Label(
                        copiedFeedback ? "Rapport copié" : "Copier le rapport",
                        systemImage: copiedFeedback ? "checkmark" : "doc.on.doc"
                    )
                    .font(ThemeTokens.Typography.metadata.weight(.medium))
                    .foregroundStyle(ThemeTokens.Colors.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 38)
                    .background(ThemeTokens.Colors.surfaceTertiary)
                    .clipShape(RoundedRectangle(cornerRadius: ThemeTokens.Radius.sm, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, ThemeTokens.Spacing.xxs)
            }
        }
        .padding(ThemeTokens.Spacing.md)
    }

    private var technicalNotesFooter: some View {
        VStack(alignment: .leading, spacing: ThemeTokens.Spacing.xs) {
            Text("Transparence technique")
                .font(ThemeTokens.Typography.sectionTitle)
                .foregroundStyle(ThemeTokens.Colors.textSecondary)

            Text("• Connexion conservée entre mises à jour iloader tant que le Bundle ID (\(bundleID)) et ton Apple ID de signature restent identiques et que tu installes par-dessus l’app existante.\n• Notifications push en arrière-plan non prises en charge sur compte personnel via WKWebView.\n• Aucun identifiant, cookie ou mot de passe n’est lu ni transmis hors instagram.com.")
                .font(ThemeTokens.Typography.metadata)
                .foregroundStyle(ThemeTokens.Colors.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, ThemeTokens.Spacing.xxs)
        .padding(.bottom, ThemeTokens.Spacing.lg)
    }

    private func sectionCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: ThemeTokens.Spacing.xs) {
            Text(title.uppercased())
                .font(ThemeTokens.Typography.caption)
                .foregroundStyle(ThemeTokens.Colors.textMuted)
                .padding(.horizontal, ThemeTokens.Spacing.xxs)

            VStack(spacing: 0) {
                content()
            }
            .background(ThemeTokens.Colors.surfaceSecondary)
            .clipShape(RoundedRectangle(cornerRadius: ThemeTokens.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: ThemeTokens.Radius.md, style: .continuous)
                    .stroke(ThemeTokens.Colors.separator, lineWidth: 0.5)
            )
        }
    }

    private func filterToggleRow(
        title: String,
        description: String,
        badge: String? = nil,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: ThemeTokens.Spacing.xxs) {
                HStack(spacing: ThemeTokens.Spacing.xs) {
                    Text(title)
                        .font(ThemeTokens.Typography.contentTitle)
                        .foregroundStyle(ThemeTokens.Colors.textPrimary)

                    if let badge {
                        Text(badge)
                            .font(ThemeTokens.Typography.caption)
                            .foregroundStyle(ThemeTokens.Colors.warningSubtle)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(ThemeTokens.Colors.surfaceTertiary)
                            .clipShape(Capsule(style: .continuous))
                    }
                }

                Text(description)
                    .font(ThemeTokens.Typography.metadata)
                    .foregroundStyle(ThemeTokens.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 2)
        }
        .tint(ThemeTokens.Colors.accentSubtle)
        .padding(ThemeTokens.Spacing.md)
    }

    private func actionRow(
        symbol: String,
        title: String,
        subtitle: String,
        isDestructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: ThemeTokens.Spacing.sm) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(isDestructive ? ThemeTokens.Colors.dangerSubtle : ThemeTokens.Colors.textSecondary)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(ThemeTokens.Typography.contentTitle)
                        .foregroundStyle(isDestructive ? ThemeTokens.Colors.dangerSubtle : ThemeTokens.Colors.textPrimary)
                    Text(subtitle)
                        .font(ThemeTokens.Typography.metadata)
                        .foregroundStyle(ThemeTokens.Colors.textSecondary)
                }

                Spacer()
            }
            .padding(ThemeTokens.Spacing.md)
            .frame(minHeight: ThemeTokens.Spacing.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var divider: some View {
        Rectangle()
            .fill(ThemeTokens.Colors.separator)
            .frame(height: 0.5)
            .padding(.leading, ThemeTokens.Spacing.md)
    }
}
