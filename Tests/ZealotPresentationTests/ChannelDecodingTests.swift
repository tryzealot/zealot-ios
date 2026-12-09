import XCTest
import ZealotPresentation

final class ChannelDecodingTests: XCTestCase {
    func testDecodesEndpointFixtureFields() throws {
        let channel = try FixtureLoader.channel("update_newer_only")

        XCTAssertEqual(channel.releases.count, 2)
        let latest = try XCTUnwrap(channel.releases.first)
        XCTAssertEqual(latest.id, 103)
        XCTAssertEqual(channel.app.id, 1)
        XCTAssertEqual(channel.scheme.id, 7)
        XCTAssertEqual(latest.version, 3)
        XCTAssertEqual(latest.releaseVersion, "2.0.0")
        XCTAssertEqual(latest.buildVersion, "3")
        XCTAssertEqual(latest.bundleId, "im.demo.app")
        XCTAssertEqual(latest.appName, "Demo Beta iOS")
        XCTAssertEqual(latest.installUrl, "itms-services://?action=download-manifest&url=https://tryzealot.ews.im/demo-channel-key/103/install.plist")
        XCTAssertEqual(latest.changelog.count, 3)
        XCTAssertEqual(latest.changelog[0].message, "fixes bugs")
        XCTAssertEqual(latest.changelog[0].author, "icyleaf")
        XCTAssertEqual(latest.changelog[0].date, "2024-03-01 12:00:00 +0800")
        XCTAssertEqual(latest.changelog[1].author, nil)
        XCTAssertEqual(latest.textChangelog, "- fixes bugs\n- plain entry without author/date")
        XCTAssertEqual(latest.uploadedAt, "2024-03-01T04:00:00.000Z")
    }

    func testDecodesSingleObjectReleasesQuirk() throws {
        let channel = try FixtureLoader.channel("update_single_release")

        XCTAssertEqual(channel.releases.count, 1)
        XCTAssertEqual(channel.releases[0].id, 103)
        XCTAssertEqual(channel.releases[0].releaseVersion, "2.0.0")
        XCTAssertEqual(channel.releases[0].changelog[0].message, "single object quirk")
    }

    func testErrorResponseFailsToDecode() throws {
        let data = try FixtureLoader.data("update_error")
        XCTAssertThrowsError(try JSONDecoder().decode(Channel.self, from: data))
    }
}
