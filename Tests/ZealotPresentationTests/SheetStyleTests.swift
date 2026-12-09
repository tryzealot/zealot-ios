import XCTest
import ZealotPresentation

final class SheetStyleTests: XCTestCase {
    private let current = AppVersion(
        bundleIdentifier: "im.demo.app",
        releaseVersion: "1.1.0",
        buildVersion: "2"
    )

    func testConfiguredDetentsTintAndFontReachPromptDecision() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        let style = SheetStyle(
            detents: [.large],
            tintColorHex: "#FF6B35",
            fontName: "Menlo",
            fontSize: 18
        )

        guard case .prompt(let prompt) = decideUpdate(
            current: current,
            marker: nil,
            latest: channel,
            style: style,
            availability: .unknown
        ) else {
            return XCTFail("Expected an update prompt")
        }

        XCTAssertEqual(prompt.style.detents, [.large])
        XCTAssertEqual(prompt.style.tintColorHex, "#FF6B35")
        XCTAssertEqual(prompt.style.fontName, "Menlo")
        XCTAssertEqual(prompt.style.fontSize, 18)
        XCTAssertEqual(prompt.style, style)
    }

    func testConfiguredStyleIsPreservedForSingleObjectReleases() throws {
        let channel = try FixtureLoader.channel("update_single_release")
        let style = SheetStyle(
            detents: [.medium, .large],
            tintColorHex: "2E7D32",
            fontName: "Helvetica",
            fontSize: 14
        )

        guard case .prompt(let prompt) = decideUpdate(
            current: current,
            marker: nil,
            latest: channel,
            style: style,
            availability: .unknown
        ) else {
            return XCTFail("Expected an update prompt")
        }

        XCTAssertEqual(prompt.style, style)
    }

    func testPresentationModeAndDateFormatReachPromptDecision() throws {
        let channel = try FixtureLoader.channel("update_newer_only")
        let style = SheetStyle(
            presentation: .fullScreen,
            dateFormat: "yyyy/MM/dd"
        )

        guard case .prompt(let prompt) = decideUpdate(
            current: current,
            marker: nil,
            latest: channel,
            style: style,
            availability: .unknown
        ) else {
            return XCTFail("Expected an update prompt")
        }

        XCTAssertEqual(prompt.style.presentation, .fullScreen)
        XCTAssertEqual(prompt.style.resolvedDateFormat, "yyyy/MM/dd")
    }

    func testBlankDateFormatFallsBackToTheDefault() {
        XCTAssertEqual(SheetStyle.default.resolvedDateFormat, "MMM d, yyyy")
        XCTAssertEqual(SheetStyle(dateFormat: "   ").resolvedDateFormat, "MMM d, yyyy")
        XCTAssertEqual(SheetStyle(dateFormat: "dd MMM yyyy").resolvedDateFormat, "dd MMM yyyy")
    }
}
