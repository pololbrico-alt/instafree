import Foundation
import Observation

struct ScrollAwarenessState: Equatable {
    var isVisible: Bool = false
    var intensityProgress: Double = 0.0
    var cumulativePoints: CGFloat = 0.0
    var headline: String = "Défilement actif"
    var subheadline: String = "Prends une pause ou reviens en haut."
}

/// Tracks real scroll distance on the WKWebView's UIScrollView to power
/// the progressive, non-dismissible anti-dumbscroll bar.
@Observable
@MainActor
final class ScrollAwarenessTracker {
    private(set) var state = ScrollAwarenessState()

    private var lastOffsetY: CGFloat = 0
    private var sessionStartDate: Date?

    func handleScroll(offsetY: CGFloat, sensitivity: ScrollAwarenessSensitivity) {
        guard sensitivity != .off else {
            reset()
            return
        }

        let clampedY = max(0, offsetY)

        // Reset cleanly when the user returns to the top of the page.
        if clampedY <= 16 {
            lastOffsetY = clampedY
            if state.isVisible || state.cumulativePoints > 0 {
                reset()
            }
            return
        }

        let delta = clampedY - lastOffsetY
        lastOffsetY = clampedY

        if delta > 0 {
            if sessionStartDate == nil {
                sessionStartDate = Date()
            }
            state.cumulativePoints += delta
        }

        let threshold = sensitivity.activationThresholdPoints
        guard state.cumulativePoints >= threshold else {
            return
        }

        let effectiveDistance = state.cumulativePoints - threshold
        let span = max(1, sensitivity.fullIntensityDistancePoints - threshold)
        let progress = min(1.0, max(0.05, Double(effectiveDistance / span)))

        let approxScreens = max(1, Int(round(state.cumulativePoints / 750.0)))
        let elapsedMinutes = Int((Date().timeIntervalSince(sessionStartDate ?? Date())) / 60.0)

        let headline: String
        let subheadline: String
        if progress < 0.35 {
            headline = "Défilement · \(approxScreens) écran\(approxScreens > 1 ? "s" : "")"
            subheadline = "Garde le contrôle de ton attention."
        } else if progress < 0.70 {
            headline = "Fil long · \(approxScreens) écrans parcourus"
            subheadline = elapsedMinutes >= 1 ? "\(elapsedMinutes) min de défilement continu." : "Tu descends loin dans le fil."
        } else {
            headline = "Pause conseillée · \(approxScreens) écrans"
            subheadline = "Le contenu infini peut attendre. Remonte quand tu veux."
        }

        state = ScrollAwarenessState(
            isVisible: true,
            intensityProgress: progress,
            cumulativePoints: state.cumulativePoints,
            headline: headline,
            subheadline: subheadline
        )
    }

    func reset() {
        lastOffsetY = 0
        sessionStartDate = nil
        state = ScrollAwarenessState()
    }
}
