import Foundation
import XCTest
import ZealotPresentation

final class WhatsNewDecisionTests: XCTestCase {
    /// The app the user installed after tapping Update on Release 102 (1.1.0 / 2).
    private let installed = AppVersion(
        bundleIdentifier: "im.demo.app",
        releaseVersion: "1.1.0",
        buildVersion: "2"
    )

    private func marker(
        releaseId: Int = 102,
        releaseVersion: String = "1.1.0",
        buildVersion: String = "2",
        confirmed: Bool = true,
        showcaseShown: Bool = false
    ) -> InstalledReleaseMarker {
        InstalledReleaseMarker(
            appId: 1,
            schemeId: 7,
            releaseId: releaseId,
            bundleId: "im.demo.app",
            releaseVersion: releaseVersion,
            buildVersion: buildVersion,
            confirmed: confirmed,
            showcaseShown: showcaseShown
        )
    }

    func testConfirmedMarkerShowsOnlyReleasesNewerThanInstalledBuild() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        let ids = Set(channel.releases.map(\.id))

        guard case .whatsNew(let showcase) = decideUpdate(
            current: installed,
            marker: marker(),
            latest: channel,
            style: .default,
            availability: .known(ids)
        ) else {
            return XCTFail("Expected a What's New Showcase for a confirmed marker")
        }

        XCTAssertEqual(showcase.releases.map(\.id), [103])
        XCTAssertEqual(showcase.changelog, "1. fixes bugs\n2. plain entry without author/date")
        XCTAssertEqual(showcase.style, .default)
    }

    func testConfirmedMarkerWithMarkerVersionedResponseShowsNewestRelease() throws {
        let channel = try FixtureLoader.channel("whats_new_latest")
        let installedBuild = AppVersion(
            bundleIdentifier: "im.demo.app",
            releaseVersion: "2.0.0",
            buildVersion: "3"
        )

        guard case .whatsNew(let showcase) = decideUpdate(
            current: installedBuild,
            marker: marker(releaseId: 103, releaseVersion: "2.0.0", buildVersion: "3"),
            latest: channel,
            style: .default,
            availability: .known([103, 104])
        ) else {
            return XCTFail("Expected a What's New Showcase from the marker-versioned response")
        }

        XCTAssertEqual(showcase.releases.map(\.id), [104])
        XCTAssertEqual(showcase.changelog, "1. brand new")
    }

    func testShowcaseAppearsOnlyOnceThenThePromptOffersUpdate() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        let availability = ReleaseAvailability.known(Set(channel.releases.map(\.id)))

        guard case .whatsNew = decideUpdate(
            current: installed,
            marker: marker(),
            latest: channel,
            style: .default,
            availability: availability
        ) else {
            return XCTFail("The first confirmed check must show the Showcase")
        }

        let shown = markingShowcaseShown(marker())
        guard case .prompt(let prompt) = decideUpdate(
            current: installed,
            marker: shown,
            latest: channel,
            style: .default,
            availability: availability
        ) else {
            return XCTFail("A second check must use the normal update prompt")
        }

        XCTAssertEqual(prompt.latest.id, 103)
        XCTAssertTrue(prompt.actions.contains(.update))
    }

    func testMarkerSavedBeforeShowcaseFieldDefaultsToNotShown() throws {
        let legacy = """
        {"appId":1,"schemeId":7,"releaseId":102,"bundleId":"im.demo.app",
         "releaseVersion":"1.1.0","buildVersion":"2","confirmed":true}
        """

        let decoded = try JSONDecoder().decode(InstalledReleaseMarker.self, from: Data(legacy.utf8))
        XCTAssertFalse(decoded.showcaseShown)
    }

    func testMarkingShowcaseShownSurvivesMarkerEncoding() throws {
        let shown = markingShowcaseShown(marker())
        let data = try JSONEncoder().encode(shown)
        let decoded = try JSONDecoder().decode(InstalledReleaseMarker.self, from: data)

        XCTAssertTrue(decoded.showcaseShown)
        XCTAssertEqual(decoded, shown)
    }

    /// The install manifest sets `bundle-version` from `release_version`, so a
    /// mismatched marker `buildVersion` must not suppress the Showcase.
    func testBuildVersionIsNotPartOfMarkerIdentity() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        guard case .whatsNew = decideUpdate(
            current: installed,
            marker: marker(buildVersion: "999"),
            latest: channel,
            style: .default,
            availability: .known(Set(channel.releases.map(\.id)))
        ) else {
            return XCTFail("release_version is authoritative; buildVersion must be ignored")
        }
    }

    func testStaleVersionMarkerFallsBackToNormalPrompt() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        let decision = decideUpdate(
            current: installed,
            marker: marker(releaseVersion: "1.0.0"),
            latest: channel,
            style: .default,
            availability: .known(Set(channel.releases.map(\.id)))
        )

        guard case .prompt(let prompt) = decision else {
            return XCTFail("A stale marker must not suppress the normal update prompt")
        }
        XCTAssertEqual(prompt.latest.id, 103)
    }

    func testRemovedReleaseMarkerFallsBackToNormalPrompt() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        let decision = decideUpdate(
            current: installed,
            marker: marker(),
            latest: channel,
            style: .default,
            availability: .known([103])
        )

        guard case .prompt = decision else {
            return XCTFail("A marker whose Release was removed must not show a showcase")
        }
    }

    func testMissingMarkerFallsBackToNormalPrompt() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        guard case .prompt = decideUpdate(
            current: installed,
            marker: nil,
            latest: channel,
            style: .default,
            availability: .unknown
        ) else {
            return XCTFail("A missing marker must keep update checking working")
        }
    }

    func testProvisionalMarkerFallsBackToNormalPrompt() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        guard case .prompt = decideUpdate(
            current: installed,
            marker: marker(confirmed: false),
            latest: channel,
            style: .default,
            availability: .known(Set(channel.releases.map(\.id)))
        ) else {
            return XCTFail("A provisional marker must not open a showcase")
        }
    }

    func testUpToDateAppWithConfirmedMarkerHasNoDecision() throws {
        let channel = try FixtureLoader.channel("update_empty")

        XCTAssertEqual(
            decideUpdate(
                current: installed,
                marker: marker(),
                latest: channel,
                style: .default,
                availability: .known(Set(channel.releases.map(\.id)))
            ),
            .none
        )
    }

    func testWhatsNewKeyExistsInEnglishAndSimplifiedChinese() throws {
        for locale in ["en", "zh-Hans"] {
            let path = repositoryRoot
                .appendingPathComponent("Zealot/Localizable")
                .appendingPathComponent("\(locale).lproj")
                .appendingPathComponent("Localizable.strings")
            let contents = try String(contentsOf: path, encoding: .utf16)

            XCTAssertTrue(
                contents.contains("\"What's New\""),
                "Missing localized key What's New in \(locale)"
            )
        }
    }

    private var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }
}
