import Foundation
import XCTest
import ZealotPresentation

final class ChangelogItemsTests: XCTestCase {
    func testStructuredEntriesWinAndSkipEmptyMessages() throws {
        let release = try FixtureLoader.channel("update_newer_only").releases[0]

        XCTAssertEqual(
            changelogItems(for: release),
            ["fixes bugs", "plain entry without author/date"]
        )
    }

    func testTextChangelogIsUsedWhenStructuredEntriesAreAbsent() throws {
        let release = try FixtureLoader.channel("history_page_2").releases[0]

        XCTAssertEqual(changelogItems(for: release), ["plain text only"])
    }

    func testMultipleReleasesFlattenIntoOneList() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        XCTAssertEqual(
            changelogItems(for: channel.releases),
            ["fixes bugs", "plain entry without author/date", "bump 1.1"]
        )
    }

    func testTextChangelogSplitsLinesAndStripsBulletMarkers() {
        let release = makeRelease(text: "- one\n* two\n• three\nfour\n\n")

        XCTAssertEqual(changelogItems(for: release), ["one", "two", "three", "four"])
    }

    func testEmptyChangelogProducesNoItems() {
        XCTAssertEqual(changelogItems(for: makeRelease(text: nil)), [])
        XCTAssertEqual(changelogItems(for: makeRelease(text: "  \n ")), [])
    }

    private func makeRelease(text: String?) -> Release {
        Release(
            id: 1,
            version: nil,
            releaseVersion: "1.0.0",
            buildVersion: "1",
            bundleId: "im.demo.app",
            appName: "Demo",
            installUrl: "https://example.com/install",
            changelog: [],
            textChangelog: text,
            uploadedAt: nil
        )
    }
}
