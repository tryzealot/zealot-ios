import Foundation
import XCTest
import ZealotPresentation

final class SheetHeaderTests: XCTestCase {
    private let locale = Locale(identifier: "en_US_POSIX")
    private let timeZone = TimeZone(secondsFromGMT: 0)!

    func testHeaderUsesFixedTitleVersionAndDate() throws {
        let release = try FixtureLoader.channel("history_page_1").releases[0]

        let header = sheetHeader(
            title: "What's New",
            release: release,
            versionFormat: "Version %@ (%@)",
            releasedOnFormat: "Released on %@",
            dateFormat: "MMM d, yyyy",
            locale: locale,
            timeZone: timeZone
        )

        XCTAssertEqual(header.title, "What's New")
        XCTAssertEqual(header.version, "Version 2.0.0 (5)")
        XCTAssertEqual(header.releasedOn, "Released on Apr 1, 2024")
    }

    func testHeaderHonorsTheConfiguredDateFormat() throws {
        let release = try FixtureLoader.channel("history_page_1").releases[0]

        let header = sheetHeader(
            title: "What's New",
            release: release,
            versionFormat: "Version %@ (%@)",
            releasedOnFormat: "Released on %@",
            dateFormat: "yyyy/MM/dd",
            locale: locale,
            timeZone: timeZone
        )

        XCTAssertEqual(header.releasedOn, "Released on 2024/04/01")
    }

    func testMissingDateOmitsTheLine() {
        let release = makeRelease(uploadedAt: nil)

        let header = sheetHeader(
            title: "What's New",
            release: release,
            versionFormat: "Version %@ (%@)",
            releasedOnFormat: "Released on %@",
            locale: locale,
            timeZone: timeZone
        )

        XCTAssertEqual(header.version, "Version 1.0.0 (1)")
        XCTAssertNil(header.releasedOn)
    }

    func testUnparseableDateOmitsTheLine() {
        let release = makeRelease(uploadedAt: "not a date")

        XCTAssertNil(releaseDateText(
            release.uploadedAt,
            format: "MMM d, yyyy",
            locale: locale,
            timeZone: timeZone
        ))
    }

    func testReleaseDateTextParsesTheLegacyFormat() {
        XCTAssertEqual(
            releaseDateText(
                "2024-04-01 10:00:00 +0800",
                format: "MMM d, yyyy",
                locale: locale,
                timeZone: timeZone
            ),
            "Apr 1, 2024"
        )
    }

    private func makeRelease(uploadedAt: String?) -> Release {
        Release(
            id: 1,
            version: nil,
            releaseVersion: "1.0.0",
            buildVersion: "1",
            bundleId: "im.demo.app",
            appName: "Demo",
            installUrl: "https://example.com/install",
            changelog: [],
            textChangelog: nil,
            uploadedAt: uploadedAt
        )
    }
}
