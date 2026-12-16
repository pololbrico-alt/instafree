import SafariServices
import SwiftUI

/// Presents external non-Instagram links in an in-app dark SFSafariViewController
/// without disrupting the persistent Instagram session.
struct SafariSheetView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredBarTintColor = ThemeTokens.Colors.uiBackgroundPrimary
        controller.preferredControlTintColor = ThemeTokens.Colors.uiTextPrimary
        controller.dismissButtonStyle = .close
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
