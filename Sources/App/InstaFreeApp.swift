import SwiftUI

@main
struct InstaFreeApp: App {
    @State private var preferences: AppPreferences
    @State private var networkMonitor: NetworkMonitor
    @State private var sessionManager: WebSessionManager

    init() {
        let skipInitialLoad = ProcessInfo.processInfo.arguments.contains("-UITestSkipInitialLoad")
        let prefs = AppPreferences()
        let net = NetworkMonitor(startMonitoring: !skipInitialLoad)
        let session = WebSessionManager(preferences: prefs, skipInitialLoad: skipInitialLoad)

        _preferences = State(initialValue: prefs)
        _networkMonitor = State(initialValue: net)
        _sessionManager = State(initialValue: session)
    }

    var body: some Scene {
        WindowGroup {
            MainShellView(
                preferences: preferences,
                sessionManager: sessionManager,
                networkMonitor: networkMonitor
            )
            .preferredColorScheme(.dark)
            .tint(ThemeTokens.Colors.accent)
        }
    }
}
