import XCTest
@testable import InstaFree

final class URLRouterTests: XCTestCase {
    func testInstagramAndMetaCDNsStayInWebView() {
        let urls = [
            "https://www.instagram.com/",
            "https://www.instagram.com/direct/inbox/",
            "https://i.instagram.com/api/v1/",
            "https://scontent.cdninstagram.com/v/photo.jpg",
            "https://www.facebook.com/login/oauth"
        ]
        for raw in urls {
            let url = URL(string: raw)!
            XCTAssertEqual(
                URLRouter.decidePolicy(for: url, blockReelsFeed: true, rawModeKillSwitch: false),
                .allowInWebView,
                "Expected \(raw) to stay inside WKWebView"
            )
        }
    }

    func testExternalLinksOpenInSafariViewController() {
        let external = URL(string: "https://developer.apple.com/documentation")!
        XCTAssertEqual(
            URLRouter.decidePolicy(for: external, blockReelsFeed: true, rawModeKillSwitch: false),
            .openInExternalSafari(external)
        )
    }

    func testDeepLinksToOfficialAppAreBlocked() {
        let deepLinks = [
            URL(string: "instagram://app")!,
            URL(string: "itms-apps://itunes.apple.com/app/id389801252")!
        ]
        for url in deepLinks {
            XCTAssertEqual(
                URLRouter.decidePolicy(for: url, blockReelsFeed: true, rawModeKillSwitch: false),
                .blockAppDeepLink
            )
        }
    }

    func testInfiniteReelsFeedBlockedWhileSharedSingleReelAllowed() {
        let reelsFeed = URL(string: "https://www.instagram.com/reels/")!
        let reelsSubpath = URL(string: "https://www.instagram.com/reels/videos/")!
        let sharedVideo = URL(string: "https://www.instagram.com/reel/C9xYz12345/")!

        XCTAssertEqual(
            URLRouter.decidePolicy(for: reelsFeed, blockReelsFeed: true, rawModeKillSwitch: false),
            .blockInfiniteReelsFeed
        )
        XCTAssertEqual(
            URLRouter.decidePolicy(for: reelsSubpath, blockReelsFeed: true, rawModeKillSwitch: false),
            .blockInfiniteReelsFeed
        )
        XCTAssertEqual(
            URLRouter.decidePolicy(for: sharedVideo, blockReelsFeed: true, rawModeKillSwitch: false),
            .allowInWebView
        )
        XCTAssertTrue(URLRouter.isSingleSharedReel(sharedVideo))
        XCTAssertFalse(URLRouter.isSingleSharedReel(reelsFeed))
    }

    func testRawModeDisablesReelsBlocking() {
        let reelsFeed = URL(string: "https://www.instagram.com/reels/")!
        XCTAssertEqual(
            URLRouter.decidePolicy(for: reelsFeed, blockReelsFeed: true, rawModeKillSwitch: true),
            .allowInWebView
        )
    }

    func testAuthPageDetection() {
        XCTAssertTrue(URLRouter.isAuthOrChallengePage(URL(string: "https://www.instagram.com/accounts/login/")!))
        XCTAssertTrue(URLRouter.isAuthOrChallengePage(URL(string: "https://www.instagram.com/challenge/123/")!))
        XCTAssertTrue(URLRouter.isAuthOrChallengePage(URL(string: "https://www.instagram.com/two_factor/")!))
        XCTAssertFalse(URLRouter.isAuthOrChallengePage(URL(string: "https://www.instagram.com/")!))
        XCTAssertFalse(URLRouter.isAuthOrChallengePage(URL(string: "https://www.instagram.com/direct/inbox/")!))
    }

    func testSectionInference() {
        XCTAssertEqual(URLRouter.inferredSection(for: URL(string: "https://www.instagram.com/")!), .home)
        XCTAssertEqual(URLRouter.inferredSection(for: URL(string: "https://www.instagram.com/explore/")!), .search)
        XCTAssertEqual(URLRouter.inferredSection(for: URL(string: "https://www.instagram.com/direct/inbox/")!), .messages)
        XCTAssertNil(URLRouter.inferredSection(for: URL(string: "https://www.instagram.com/somefriend/")!))
    }
}
