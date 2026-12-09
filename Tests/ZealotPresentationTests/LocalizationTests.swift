import Foundation
import XCTest

final class LocalizationTests: XCTestCase {
    private let newKeys = [
        "Release notes", "View history",
        "Release History", "Refresh", "Loading release history",
        "No releases to show", "Failed to load release history",
        "Retry", "Load more",
        "Install", "Older build warning", "Install anyway",
        "Build no longer available", "OK", "Cancel",
        "What's New", "Version %@ (%@)", "Released on %@",
        "Later", "Installed", "Close", "Continue",
    ]

    func testNewKeysExistInEnglishAndSimplifiedChinese() throws {
        for locale in ["en", "zh-Hans"] {
            let path = repositoryRoot
                .appendingPathComponent("Zealot/Localizable")
                .appendingPathComponent("\(locale).lproj")
                .appendingPathComponent("Localizable.strings")
            let contents = try String(contentsOf: path, encoding: .utf16)

            for key in newKeys {
                XCTAssertTrue(
                    contents.contains("\"\(key)\""),
                    "Missing localized key \(key) in \(locale)"
                )
            }
        }
    }

    private var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }
}
