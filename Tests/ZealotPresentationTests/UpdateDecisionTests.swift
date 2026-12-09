import XCTest
import ZealotPresentation

final class UpdateDecisionTests: XCTestCase {
    private let current = AppVersion(
        bundleIdentifier: "im.demo.app",
        releaseVersion: "1.1.0",
        buildVersion: "2"
    )

    func testUpToDateChannelHasNoDecision() throws {
        let channel = try FixtureLoader.channel("update_empty")

        XCTAssertEqual(
            decideUpdate(current: current, marker: nil, latest: channel, style: .default, availability: .unknown),
            .none
        )
    }

    func testNewerReleasesProduceUpdatePrompt() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        guard case .prompt(let prompt) = decideUpdate(
            current: current,
            marker: nil,
            latest: channel,
            style: .default,
            availability: .unknown
        ) else {
            return XCTFail("Expected an update prompt")
        }

        XCTAssertEqual(prompt.latest.id, 103)
        XCTAssertEqual(prompt.latest.releaseVersion, "2.0.0")
        XCTAssertEqual(prompt.latest.buildVersion, "3")
        XCTAssertEqual(prompt.titleKey, "What's New")
        XCTAssertEqual(prompt.changelog, "1. fixes bugs\n2. plain entry without author/date\n3. bump 1.1")
        XCTAssertEqual(
            prompt.changelogItems,
            ["fixes bugs", "plain entry without author/date", "bump 1.1"]
        )
        XCTAssertEqual(prompt.actions, [.update, .nextTime, .viewHistory])
        XCTAssertEqual(prompt.style, .default)
    }

    func testSingleObjectChannelStillProducesUpdatePrompt() throws {
        let channel = try FixtureLoader.channel("update_single_release")

        guard case .prompt(let prompt) = decideUpdate(
            current: current,
            marker: nil,
            latest: channel,
            style: .default,
            availability: .unknown
        ) else {
            return XCTFail("Expected an update prompt")
        }

        XCTAssertEqual(prompt.changelog, "1. single object quirk")
        XCTAssertEqual(prompt.changelogItems, ["single object quirk"])
    }

    func testStaleMarkerFallsBackToTheSamePromptAsMissingMarker() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        let marker = InstalledReleaseMarker(
            appId: 1,
            schemeId: 7,
            releaseId: 102,
            bundleId: "im.demo.app",
            releaseVersion: "1.1.0",
            buildVersion: "2",
            confirmed: true
        )

        XCTAssertEqual(
            decideUpdate(
                current: current,
                marker: marker,
                latest: channel,
                style: .default,
                availability: .known([])
            ),
            decideUpdate(
                current: current,
                marker: nil,
                latest: channel,
                style: .default,
                availability: .unknown
            )
        )
    }

    func testNumberedChangelogSkipsEmptyMessages() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        XCTAssertEqual(numberedChangelog(channel.releases), "1. fixes bugs\n2. plain entry without author/date\n3. bump 1.1")
    }
}
