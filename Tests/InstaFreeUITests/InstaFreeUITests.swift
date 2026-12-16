import XCTest

final class InstaFreeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testNativeTabBarAndSettingsSheetInteraction() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestSkipInitialLoad"]
        app.launch()

        let homeTab = app.buttons["tab.home"]
        let searchTab = app.buttons["tab.search"]
        let createTab = app.buttons["tab.create"]
        let messagesTab = app.buttons["tab.messages"]
        let profileTab = app.buttons["tab.profile"]

        XCTAssertTrue(homeTab.waitForExistence(timeout: 5))
        XCTAssertTrue(searchTab.exists)
        XCTAssertTrue(createTab.exists)
        XCTAssertTrue(messagesTab.exists)
        XCTAssertTrue(profileTab.exists)

        // Settings button stays hidden on Home to keep full-screen purity
        XCTAssertFalse(app.buttons["nav.settingsButton"].exists)

        // Selecting Profile reveals the contextual Settings button
        profileTab.tap()
        let settingsButton = app.buttons["nav.settingsButton"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 3))

        settingsButton.tap()
        XCTAssertTrue(app.navigationBars["Réglages & Bidouille"].waitForExistence(timeout: 3))

        let closeButton = app.buttons["settings.closeButton"]
        XCTAssertTrue(closeButton.exists)
        closeButton.tap()

        // Long pressing Profile from Home also opens Settings
        homeTab.tap()
        profileTab.press(forDuration: 0.7)
        XCTAssertTrue(app.navigationBars["Réglages & Bidouille"].waitForExistence(timeout: 3))
    }
}
