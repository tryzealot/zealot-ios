import Foundation
import XCTest
import ZealotPresentation

final class ReleaseRowTests: XCTestCase {
    private let current = AppVersion(
        bundleIdentifier: "im.demo.app",
        releaseVersion: "1.1.0",
        buildVersion: "3"
    )
    private let locale = Locale(identifier: "en_US_POSIX")
    private let timeZone = TimeZone(secondsFromGMT: 0)!

    func testInstalledReleaseMatchesTheRunningVersion() throws {
        let release = try release(id: 103, from: "history_page_1")

        let row = releaseRow(
            for: release,
            current: current,
            dateFormat: "MMM d, yyyy",
            locale: locale,
            timeZone: timeZone
        )

        XCTAssertTrue(row.isInstalled)
        XCTAssertEqual(row.version, "1.1.0")
        XCTAssertEqual(row.build, "3")
        XCTAssertEqual(row.dateText, "Mar 1, 2024")
        XCTAssertEqual(row.notes, ["bump 1.1"])
    }

    func testAnotherBuildOfTheSameVersionIsNotInstalled() throws {
        let release = try release(id: 104, from: "history_page_1")

        let row = releaseRow(
            for: release,
            current: current,
            dateFormat: "MMM d, yyyy",
            locale: locale,
            timeZone: timeZone
        )

        XCTAssertFalse(row.isInstalled)
        XCTAssertEqual(row.notes, ["second build"])
    }

    func testMissingDateLeavesDateTextNil() {
        let release = Release(
            id: 1,
            version: nil,
            releaseVersion: "1.0.0",
            buildVersion: "1",
            bundleId: "im.demo.app",
            appName: "Demo",
            installUrl: "https://example.com/install",
            changelog: [],
            textChangelog: nil,
            uploadedAt: nil
        )

        let row = releaseRow(for: release, current: current)

        XCTAssertNil(row.dateText)
        XCTAssertEqual(row.notes, [])
    }

    private func release(id: Int, from fixture: String) throws -> Release {
        let channel = try FixtureLoader.channel(fixture)
        return try XCTUnwrap(channel.releases.first { $0.id == id })
    }
}
