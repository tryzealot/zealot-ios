import Foundation

public enum PromptAction: Equatable, Sendable {
    case update
    case nextTime
    case viewHistory
}

public struct PromptPresentation: Equatable, Sendable {
    public let latest: Release
    public let titleKey: String
    public let changelog: String
    /// The same changes as `changelog`, already split into one item per line
    /// for the sheet. `changelog` stays available for the iOS 12-14 alert.
    public let changelogItems: [String]
    public let actions: [PromptAction]
    public let style: SheetStyle

    public init(
        latest: Release,
        titleKey: String,
        changelog: String,
        changelogItems: [String],
        actions: [PromptAction],
        style: SheetStyle
    ) {
        self.latest = latest
        self.titleKey = titleKey
        self.changelog = changelog
        self.changelogItems = changelogItems
        self.actions = actions
        self.style = style
    }
}

public struct WhatsNewPresentation: Equatable, Sendable {
    public let releases: [Release]
    public let changelog: String
    public let changelogItems: [String]
    public let style: SheetStyle

    public init(
        releases: [Release],
        changelog: String,
        changelogItems: [String],
        style: SheetStyle
    ) {
        self.releases = releases
        self.changelog = changelog
        self.changelogItems = changelogItems
        self.style = style
    }
}

public enum UpdateDecision: Equatable, Sendable {
    case none
    case prompt(PromptPresentation)
    case whatsNew(WhatsNewPresentation)
}

/// Aggregates non-empty changelog messages into a single numbered list.
public func numberedChangelog(_ releases: [Release]) -> String {
    var lines: [String] = []
    for release in releases {
        for entry in release.changelog where !entry.message.isEmpty {
            lines.append("\(lines.count + 1). \(entry.message)")
        }
    }
    return lines.joined(separator: "\n")
}

/// Checks the stored marker before deciding. A confirmed marker whose Release
/// is still available turns the newer-Release response into a What's New
/// Showcase once; stale, provisional, missing and already-showcased markers
/// keep the normal prompt.
public func decideUpdate(
    current: AppVersion,
    marker: InstalledReleaseMarker?,
    latest: Channel,
    style: SheetStyle,
    availability: ReleaseAvailability
) -> UpdateDecision {
    switch evaluateMarker(marker, current: current, availability: availability) {
    case .confirmed(let confirmed) where !confirmed.showcaseShown:
        guard !latest.releases.isEmpty else { return .none }
        // `/api/apps/latest` is requested with the marker's versions, so the
        // response should only contain newer Releases. Filtering by upload id
        // keeps the showcase correct even if an older Release sneaks in.
        let between = latest.releases.filter { $0.id > confirmed.releaseId }
        guard !between.isEmpty else { return .none }
        return .whatsNew(
            WhatsNewPresentation(
                releases: between,
                changelog: numberedChangelog(between),
                changelogItems: changelogItems(for: between),
                style: style
            )
        )
    case .absent, .provisional, .stale, .confirmed:
        return normalPrompt(latest: latest, style: style)
    }
}

/// The update endpoint only returns builds newer than the running app. An empty
/// response therefore means the app is up to date.
private func normalPrompt(latest: Channel, style: SheetStyle) -> UpdateDecision {
    guard let newest = latest.releases.first else { return .none }

    return .prompt(
        PromptPresentation(
            latest: newest,
            titleKey: "What's New",
            changelog: numberedChangelog(latest.releases),
            changelogItems: changelogItems(for: latest.releases),
            actions: [.update, .nextTime, .viewHistory],
            style: style
        )
    )
}
