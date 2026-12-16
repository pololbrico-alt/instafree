import XCTest
@testable import InstaFree

@MainActor
final class AppPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "org.instafree.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsAndPersistence() {
        let prefs = AppPreferences(defaults: defaults)
        XCTAssertTrue(prefs.hideWebNavigationAndAppPrompts)
        XCTAssertTrue(prefs.blockReelsAndLockSharedVideoScroll)
        XCTAssertTrue(prefs.reduceSponsoredAndSuggestions)
        XCTAssertFalse(prefs.hideLikeAndViewCounts)
        XCTAssertFalse(prefs.hideStoriesBar)
        XCTAssertFalse(prefs.rawModeKillSwitch)
        XCTAssertEqual(prefs.scrollAwarenessLevel, .fromFirstScroll)
        XCTAssertEqual(prefs.userAgentMode, .iphoneSafari)

        prefs.hideStoriesBar = true
        prefs.scrollAwarenessLevel = .strict
        prefs.userAgentMode = .ipadDesktop

        let reloaded = AppPreferences(defaults: defaults)
        XCTAssertTrue(reloaded.hideStoriesBar)
        XCTAssertEqual(reloaded.scrollAwarenessLevel, .strict)
        XCTAssertEqual(reloaded.userAgentMode, .ipadDesktop)
    }

    func testActiveFilterSummaryReflectsKillSwitch() {
        let prefs = AppPreferences(defaults: defaults)
        XCTAssertGreaterThan(prefs.activeFilterSummary.count, 1)

        prefs.rawModeKillSwitch = true
        XCTAssertEqual(prefs.activeFilterSummary, ["Mode Brut actif (tous filtres désactivés)"])
    }
}
