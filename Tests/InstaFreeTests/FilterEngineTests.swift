import XCTest
@testable import InstaFree

final class FilterEngineTests: XCTestCase {
    func testAntiFlashbangForcesDarkBackground() {
        let script = FilterEngine.antiFlashbangScript()
        XCTAssertTrue(script.contains("#080808"))
        XCTAssertTrue(script.contains("color-scheme: dark"))
    }

    func testRawModeKillSwitchDisablesAllFiltersCleanly() {
        let snapshot = FilterSnapshot(rawModeKillSwitch: true)
        let script = FilterEngine.buildFilterScript(preferences: snapshot)
        XCTAssertTrue(script.contains("window.__instafreeFiltersActive = false"))
        XCTAssertTrue(script.contains("st.remove()"))
        XCTAssertTrue(script.contains("removeProperty('overscroll-behavior-y')"))
        XCTAssertFalse(script.contains("MutationObserver"))
    }

    func testModularFilterFlagsPropagateIntoScript() {
        let snapshot = FilterSnapshot(
            hideWebNavigationAndAppPrompts: true,
            blockReelsAndLockSharedVideoScroll: true,
            reduceSponsoredAndSuggestions: false,
            hideLikeAndViewCounts: true,
            hideStoriesBar: true,
            disableVideoAutoplay: true,
            rawModeKillSwitch: false
        )
        let script = FilterEngine.buildFilterScript(preferences: snapshot)
        XCTAssertTrue(script.contains("window.__instafreeFiltersActive = true"))
        XCTAssertTrue(script.contains("a[href=\"/reels/\"]"))
        XCTAssertTrue(script.contains("hideCounts: true"))
        XCTAssertTrue(script.contains("hideStories: true"))
        XCTAssertTrue(script.contains("disableAutoplay: true"))
        XCTAssertTrue(script.contains("reduceSponsored: false"))
    }
}
