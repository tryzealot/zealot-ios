import XCTest
import ZealotPresentation

final class HistoryTests: XCTestCase {
    private let current = AppVersion(
        bundleIdentifier: "im.demo.app",
        releaseVersion: "1.1.0",
        buildVersion: "3"
    )

    func testGroupsReleasesByVersionWithNewestUploadFirst() throws {
        let channel = try FixtureLoader.channel("history_page_1")

        let groups = groupReleases(channel.releases)

        XCTAssertEqual(groups.map { $0.releaseVersion }, ["2.0.0", "1.1.0"])
        XCTAssertEqual(groups[0].releases.map { $0.id }, [105, 104])
        XCTAssertEqual(groups[1].releases.map { $0.id }, [103])
    }

    func testMergesTheSecondPageIntoExistingVersionGroups() throws {
        let first = try FixtureLoader.channel("history_page_1")
        let second = try FixtureLoader.channel("history_page_2")

        let merged = mergeHistory(groupReleases(first.releases), with: second.releases)

        XCTAssertEqual(merged.map { $0.releaseVersion }, ["2.0.0", "1.1.0", "1.0.0"])
        XCTAssertEqual(merged[0].releases.map { $0.id }, [105, 104])
        XCTAssertEqual(merged[1].releases.map { $0.id }, [103, 102])
        XCTAssertEqual(merged[2].releases.map { $0.id }, [101])
    }

    func testMergingARepeatedPageDoesNotDuplicateReleases() throws {
        let channel = try FixtureLoader.channel("history_page_1")

        let once = mergeHistory([], with: channel.releases)
        let twice = mergeHistory(once, with: channel.releases)

        XCTAssertEqual(twice, once)
    }

    func testEmptyHistoryFixtureDecodesAsAnEmptyPage() throws {
        let channel = try FixtureLoader.channel("history_empty")

        XCTAssertTrue(channel.releases.isEmpty)
        XCTAssertEqual(groupReleases(channel.releases), [])
    }

    func testStructuredChangelogIncludesAuthorAndDate() throws {
        let channel = try FixtureLoader.channel("history_page_1")
        let release = try XCTUnwrap(channel.releases.first)

        XCTAssertEqual(
            changelogText(for: release),
            "newest build (icyleaf · 2024-04-01 10:00:00 +0800)"
        )
    }

    func testTextChangelogIsUsedWhenStructuredEntriesAreAbsent() throws {
        let channel = try FixtureLoader.channel("history_page_2")
        let release = try XCTUnwrap(channel.releases.first)

        XCTAssertEqual(changelogText(for: release), "- plain text only")
    }

    func testAuthorWithoutDateIsStillShown() throws {
        let channel = try FixtureLoader.channel("history_page_2")
        XCTAssertEqual(channel.releases.count, 2)

        XCTAssertEqual(changelogText(for: channel.releases[1]), "first release (icyleaf)")
    }

    func testLoadingEmptyFailedAndLoadedStatesAreDistinct() throws {
        let channel = try FixtureLoader.channel("history_page_1")

        XCTAssertEqual(historyPresentation(releases: [], isLoading: true, errorMessage: nil), .loading)
        XCTAssertEqual(historyPresentation(releases: [], isLoading: false, errorMessage: nil), .empty)
        XCTAssertEqual(
            historyPresentation(releases: [], isLoading: false, errorMessage: "offline"),
            .failed("offline")
        )
        XCTAssertEqual(
            historyPresentation(releases: channel.releases, isLoading: false, errorMessage: nil),
            .loaded(groupReleases(channel.releases))
        )
    }

    func testFailureOverridesALoadedPageUntilRetry() throws {
        let channel = try FixtureLoader.channel("history_page_1")

        XCTAssertEqual(
            historyPresentation(releases: channel.releases, isLoading: false, errorMessage: "offline"),
            .failed("offline")
        )
    }

    func testDowngradeComparesReleaseAndBuildVersions() throws {
        let first = try FixtureLoader.channel("history_page_1")
        let second = try FixtureLoader.channel("history_page_2")

        XCTAssertTrue(isDowngrade(second.releases[0], comparedTo: current))
        XCTAssertTrue(isDowngrade(second.releases[1], comparedTo: current))
        XCTAssertFalse(isDowngrade(first.releases[0], comparedTo: current))
        XCTAssertFalse(isDowngrade(first.releases[2], comparedTo: current))
    }
}
