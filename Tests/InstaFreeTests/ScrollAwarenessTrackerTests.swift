import XCTest
@testable import InstaFree

@MainActor
final class ScrollAwarenessTrackerTests: XCTestCase {
    func testFromFirstScrollActivatesEarlyAndGrowsProgressively() {
        let tracker = ScrollAwarenessTracker()
        XCTAssertFalse(tracker.state.isVisible)

        // First real downward scroll beyond 24pt threshold
        tracker.handleScroll(offsetY: 80, sensitivity: .fromFirstScroll)
        XCTAssertTrue(tracker.state.isVisible)
        let initialProgress = tracker.state.intensityProgress
        XCTAssertGreaterThan(initialProgress, 0)

        // Continue scrolling further down
        tracker.handleScroll(offsetY: 2200, sensitivity: .fromFirstScroll)
        XCTAssertGreaterThan(tracker.state.intensityProgress, initialProgress)

        // Return to top resets cleanly
        tracker.handleScroll(offsetY: 0, sensitivity: .fromFirstScroll)
        XCTAssertFalse(tracker.state.isVisible)
        XCTAssertEqual(tracker.state.cumulativePoints, 0)
    }

    func testModerateSensitivityIgnoresShortScroll() {
        let tracker = ScrollAwarenessTracker()
        tracker.handleScroll(offsetY: 120, sensitivity: .moderate)
        XCTAssertFalse(tracker.state.isVisible)

        tracker.handleScroll(offsetY: 900, sensitivity: .moderate)
        XCTAssertTrue(tracker.state.isVisible)
    }

    func testOffSensitivityNeverAppears() {
        let tracker = ScrollAwarenessTracker()
        tracker.handleScroll(offsetY: 5000, sensitivity: .off)
        XCTAssertFalse(tracker.state.isVisible)
    }
}
