import Foundation

/// The fixed header shared by the update prompt and the What's New Showcase:
/// a title, a version line and an optional release date line.
public struct SheetHeaderPresentation: Equatable, Sendable {
    public let title: String
    public let version: String
    public let releasedOn: String?

    public init(title: String, version: String, releasedOn: String?) {
        self.title = title
        self.version = version
        self.releasedOn = releasedOn
    }
}

/// Builds the header from the Release. Localized format strings are supplied by
/// the UIKit layer because this target carries no localization bundle.
public func sheetHeader(
    title: String,
    release: Release,
    versionFormat: String,
    releasedOnFormat: String,
    dateFormat: String = SheetStyle.defaultDateFormat,
    locale: Locale = .current,
    timeZone: TimeZone = .current
) -> SheetHeaderPresentation {
    let version = String(format: versionFormat, release.releaseVersion, release.buildVersion)
    let releasedOn = releaseDateText(
        release.uploadedAt,
        format: dateFormat,
        locale: locale,
        timeZone: timeZone
    ).map { String(format: releasedOnFormat, $0) }

    return SheetHeaderPresentation(title: title, version: version, releasedOn: releasedOn)
}

/// Formats the API's `created_at` value. Missing or unparseable dates return
/// nil so the header can omit the line instead of showing an empty label.
public func releaseDateText(
    _ raw: String?,
    format: String = SheetStyle.defaultDateFormat,
    locale: Locale = .current,
    timeZone: TimeZone = .current
) -> String? {
    guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
        return nil
    }
    guard let date = parseReleaseDate(raw) else { return nil }

    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.timeZone = timeZone
    formatter.dateFormat = format
    return formatter.string(from: date)
}

private func parseReleaseDate(_ value: String) -> Date? {
    let iso = ISO8601DateFormatter()
    iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = iso.date(from: value) { return date }

    iso.formatOptions = [.withInternetDateTime]
    if let date = iso.date(from: value) { return date }

    // Some servers return `yyyy-MM-dd HH:mm:ss Z` instead of ISO 8601.
    let legacy = DateFormatter()
    legacy.locale = Locale(identifier: "en_US_POSIX")
    legacy.timeZone = TimeZone(secondsFromGMT: 0)
    legacy.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
    return legacy.date(from: value)
}
