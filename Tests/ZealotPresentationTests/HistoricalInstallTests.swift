import XCTest
import ZealotPresentation

final class HistoricalInstallTests: XCTestCase {
    private let current = AppVersion(
        bundleIdentifier: "im.demo.app",
        releaseVersion: "1.1.0",
        buildVersion: "3"
    )

    func testCurrentBuildInstallsWithoutAWarning() throws {
        let channel = try FixtureLoader.channel("history_page_1")
        let release = try XCTUnwrap(channel.releases.first { $0.id == 103 })

        XCTAssertEqual(
            historicalInstallDecision(for: release, current: current, availableReleaseIds: nil),
            .install
        )
    }

    func testNewerBuildInstallsWithoutAWarning() throws {
        let channel = try FixtureLoader.channel("history_page_1")
        let release = try XCTUnwrap(channel.releases.first { $0.id == 105 })

        XCTAssertEqual(
            historicalInstallDecision(for: release, current: current, availableReleaseIds: nil),
            .install
        )
    }

    func testOlderBuildWarnsButCanStillBeInstalled() throws {
        let channel = try FixtureLoader.channel("history_page_2")
        let release = try XCTUnwrap(channel.releases.first { $0.id == 101 })

        XCTAssertEqual(
            historicalInstallDecision(for: release, current: current, availableReleaseIds: nil),
            .warnThenInstall
        )
    }

    func testBuildRemovedByRetentionIsUnavailable() throws {
        let removed = try FixtureLoader.channel("history_page_2")
        let release = try XCTUnwrap(removed.releases.first { $0.id == 101 })
        let retained = try FixtureLoader.channel("history_after_retention")
        let availableIDs = Set(retained.releases.map(\.id))

        XCTAssertEqual(
            historicalInstallDecision(for: release, current: current, availableReleaseIds: availableIDs),
            .unavailable
        )
    }
}
