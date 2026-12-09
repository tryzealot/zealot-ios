import Foundation

/// Releases of one `release_version`, ordered by upload id descending.
public struct ReleaseGroup: Equatable, Sendable {
    public let releaseVersion: String
    public let releases: [Release]

    public init(releaseVersion: String, releases: [Release]) {
        self.releaseVersion = releaseVersion
        self.releases = releases
    }
}

/// The observable state of the Release History page.
public enum HistoryPresentation: Equatable, Sendable {
    case loading
    case empty
    case failed(String)
    case loaded([ReleaseGroup])
}

/// Groups a page of Releases by release version. Groups and the Releases inside
/// them follow upload id order, which is what the versions endpoint returns.
public func groupReleases(_ releases: [Release]) -> [ReleaseGroup] {
    let ordered = releases.sorted { $0.id > $1.id }
    var groups: [ReleaseGroup] = []
    var indexByVersion: [String: Int] = [:]

    for release in ordered {
        if let index = indexByVersion[release.releaseVersion] {
            let group = groups[index]
            groups[index] = ReleaseGroup(
                releaseVersion: group.releaseVersion,
                releases: group.releases + [release]
            )
        } else {
            indexByVersion[release.releaseVersion] = groups.count
            groups.append(ReleaseGroup(releaseVersion: release.releaseVersion, releases: [release]))
        }
    }

    return groups
}

/// Merges another page into already grouped history. Re-appearing upload ids are
/// kept once, so a refresh or a retried page cannot duplicate a Release.
public func mergeHistory(_ current: [ReleaseGroup], with page: [Release]) -> [ReleaseGroup] {
    var seenIds = Set<Int>()
    var merged: [Release] = []

    for release in current.flatMap({ $0.releases }) + page {
        guard seenIds.insert(release.id).inserted else { continue }
        merged.append(release)
    }

    return groupReleases(merged)
}

/// Structured messages take precedence. Author and date are appended in
/// parentheses when present; the text changelog is the fallback for Releases
/// uploaded without structured entries.
public func changelogText(for release: Release) -> String {
    let entries = release.changelog.filter { !$0.message.isEmpty }
    guard !entries.isEmpty else { return release.textChangelog ?? "" }

    return entries.map { entry in
        var metadata: [String] = []
        if let author = entry.author, !author.isEmpty { metadata.append(author) }
        if let date = entry.date, !date.isEmpty { metadata.append(date) }
        return metadata.isEmpty
            ? entry.message
            : "\(entry.message) (\(metadata.joined(separator: " · ")))"
    }.joined(separator: "\n")
}

/// A Release is a downgrade when its release version, or its build version
/// within the same release version, is older than the running app.
public func isDowngrade(_ release: Release, comparedTo current: AppVersion) -> Bool {
    let versionOrder = compareVersionPart(release.releaseVersion, current.releaseVersion)
    if versionOrder != .orderedSame { return versionOrder == .orderedAscending }
    return compareVersionPart(release.buildVersion, current.buildVersion) == .orderedAscending
}

/// How the history page handles a chosen Release. An older build is still
/// installable because iOS makes the final decision; an unavailable build has
/// no usable install URL after the Channel's retention policy removed it.
public enum HistoricalInstallDecision: Equatable, Sendable {
    case install
    case warnThenInstall
    case unavailable
}

/// Decides what to do before opening a historical Release's install URL.
/// `availableReleaseIds` is the set of Releases still present in a Channel
/// response; callers without that information can pass nil.
public func historicalInstallDecision(
    for release: Release,
    current: AppVersion,
    availableReleaseIds: Set<Int>? = nil
) -> HistoricalInstallDecision {
    if let availableIDs = availableReleaseIds, !availableIDs.contains(release.id) {
        return .unavailable
    }
    return isDowngrade(release, comparedTo: current) ? .warnThenInstall : .install
}

/// Turns the page's fetch state into a single presentation value. An error wins
/// over loaded Releases until retry succeeds; loading only replaces an empty
/// page so a load-more request keeps the existing list visible.
public func historyPresentation(
    releases: [Release],
    isLoading: Bool,
    errorMessage: String?
) -> HistoryPresentation {
    if let message = errorMessage, !message.isEmpty { return .failed(message) }
    if releases.isEmpty {
        return isLoading ? .loading : .empty
    }
    return .loaded(groupReleases(releases))
}

private func compareVersionPart(_ lhs: String, _ rhs: String) -> ComparisonResult {
    let left = lhs.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
    let right = rhs.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
    let count = max(left.count, right.count)

    for index in 0..<count {
        let leftPart = index < left.count ? left[index] : "0"
        let rightPart = index < right.count ? right[index] : "0"

        if let leftNumber = Int(leftPart), let rightNumber = Int(rightPart) {
            if leftNumber != rightNumber {
                return leftNumber < rightNumber ? .orderedAscending : .orderedDescending
            }
        } else {
            let order = leftPart.compare(rightPart, options: [.caseInsensitive])
            if order != .orderedSame { return order }
        }
    }

    return .orderedSame
}
