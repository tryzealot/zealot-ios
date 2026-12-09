import Foundation
import XCTest
import ZealotPresentation

final class MarkerTests: XCTestCase {
    /// The fixture's newest Release is the build the user would install.
    private let current = AppVersion(
        bundleIdentifier: "im.demo.app",
        releaseVersion: "2.0.0",
        buildVersion: "3"
    )

    func testInstalledMarkerCarriesOnlyIdentityFields() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        let release = try XCTUnwrap(channel.releases.first)

        let marker = makeProvisionalMarker(
            release: release,
            channel: channel,
            bundleId: "im.demo.app"
        )

        XCTAssertEqual(marker.appId, 1)
        XCTAssertEqual(marker.schemeId, 7)
        XCTAssertEqual(marker.releaseId, 103)
        XCTAssertEqual(marker.bundleId, "im.demo.app")
        XCTAssertEqual(marker.releaseVersion, "2.0.0")
        XCTAssertEqual(marker.buildVersion, "3")
        XCTAssertFalse(marker.confirmed)
        XCTAssertFalse(marker.showcaseShown)

        let payload = String(decoding: try JSONEncoder().encode(marker), as: UTF8.self)
        XCTAssertFalse(payload.localizedCaseInsensitiveContains("channel"))
        XCTAssertFalse(payload.localizedCaseInsensitiveContains("install"))
        XCTAssertFalse(payload.contains("demo-channel-key"))
    }

    func testProvisionalMarkerDoesNotTriggerWhatsNew() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        let marker = makeProvisionalMarker(
            release: channel.releases[0],
            channel: channel,
            bundleId: "im.demo.app"
        )
        let availability = ReleaseAvailability.known(Set(channel.releases.map(\.id)))

        XCTAssertEqual(
            evaluateMarker(marker, current: current, availability: availability),
            .provisional(marker)
        )
        XCTAssertEqual(
            decideUpdate(current: current, marker: marker, latest: channel, style: .default, availability: .unknown),
            decideUpdate(current: current, marker: nil, latest: channel, style: .default, availability: .unknown)
        )
        if case .whatsNew = decideUpdate(
            current: current,
            marker: marker,
            latest: channel,
            style: .default,
            availability: availability
        ) {
            XCTFail("A provisional marker must not open a What's New Showcase")
        }
    }

    func testMissingMarkerIsAbsentAndUpdateStillPrompts() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        XCTAssertEqual(
            evaluateMarker(nil, current: current, availability: .unknown),
            .absent
        )
        if case .prompt = decideUpdate(
            current: current,
            marker: nil,
            latest: channel,
            style: .default,
            availability: .unknown
        ) {
            return
        }
        XCTFail("A missing marker must not suppress the normal update prompt")
    }

    func testConfirmedMarkerMatchesReleaseVersionNotBuildVersion() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        var marker = makeProvisionalMarker(
            release: channel.releases[0],
            channel: channel,
            bundleId: "im.demo.app"
        )
        marker.confirmed = true
        // The install manifest's bundle-version comes from release_version.
        marker.buildVersion = "1"

        XCTAssertEqual(
            evaluateMarker(marker, current: current, availability: .unknown),
            .confirmed(marker)
        )
    }

    func testMarkerForAnotherReleaseVersionIsStale() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        var marker = makeProvisionalMarker(
            release: channel.releases[0],
            channel: channel,
            bundleId: "im.demo.app"
        )
        marker.releaseVersion = "1.0.0"
        marker.confirmed = true

        XCTAssertEqual(
            evaluateMarker(marker, current: current, availability: .unknown),
            .stale
        )
    }

    func testMarkerForRemovedReleaseIsStale() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        let marker = makeProvisionalMarker(
            release: channel.releases[0],
            channel: channel,
            bundleId: "im.demo.app"
        )

        // Retention removed the Release; its id is no longer offered by the server.
        XCTAssertEqual(
            evaluateMarker(marker, current: current, availability: .known([102])),
            .stale
        )
    }
}
