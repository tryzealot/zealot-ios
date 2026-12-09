import Foundation

/// Everything one Release card in Release History needs. The view layer only
/// renders these values; grouping and pagination stay outside the card.
public struct ReleaseRowPresentation: Equatable, Sendable {
    public let version: String
    public let build: String
    public let dateText: String?
    public let notes: [String]
    public let isInstalled: Bool

    public init(
        version: String,
        build: String,
        dateText: String?,
        notes: [String],
        isInstalled: Bool
    ) {
        self.version = version
        self.build = build
        self.dateText = dateText
        self.notes = notes
        self.isInstalled = isInstalled
    }
}

/// The running app's version identifies the installed Release. Both strings are
/// compared so another build of the same release version stays installable.
public func releaseRow(
    for release: Release,
    current: AppVersion,
    dateFormat: String = SheetStyle.defaultDateFormat,
    locale: Locale = .current,
    timeZone: TimeZone = .current
) -> ReleaseRowPresentation {
    ReleaseRowPresentation(
        version: release.releaseVersion,
        build: release.buildVersion,
        dateText: releaseDateText(
            release.uploadedAt,
            format: dateFormat,
            locale: locale,
            timeZone: timeZone
        ),
        notes: changelogItems(for: release),
        isInstalled: release.releaseVersion == current.releaseVersion
            && release.buildVersion == current.buildVersion
    )
}
