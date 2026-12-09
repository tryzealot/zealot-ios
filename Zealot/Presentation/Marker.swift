import Foundation

/// The marker carries only the identity of an installed Release plus whether
/// its Showcase has been displayed. It stays separate from the bearer
/// credential and the install URL; `decideUpdate` uses no other marker state.
public struct InstalledReleaseMarker: Codable, Equatable, Sendable {
    public var appId: Int
    public var schemeId: Int
    public var releaseId: Int
    public var bundleId: String
    public var releaseVersion: String
    public var buildVersion: String
    public var confirmed: Bool
    /// A Showcase is shown once per confirmed install; older payloads lack this
    /// key and decode as `false`.
    public var showcaseShown: Bool

    private enum CodingKeys: String, CodingKey {
        case appId
        case schemeId
        case releaseId
        case bundleId
        case releaseVersion
        case buildVersion
        case confirmed
        case showcaseShown
    }

    public init(
        appId: Int,
        schemeId: Int,
        releaseId: Int,
        bundleId: String,
        releaseVersion: String,
        buildVersion: String,
        confirmed: Bool,
        showcaseShown: Bool = false
    ) {
        self.appId = appId
        self.schemeId = schemeId
        self.releaseId = releaseId
        self.bundleId = bundleId
        self.releaseVersion = releaseVersion
        self.buildVersion = buildVersion
        self.confirmed = confirmed
        self.showcaseShown = showcaseShown
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        appId = try container.decode(Int.self, forKey: .appId)
        schemeId = try container.decode(Int.self, forKey: .schemeId)
        releaseId = try container.decode(Int.self, forKey: .releaseId)
        bundleId = try container.decode(String.self, forKey: .bundleId)
        releaseVersion = try container.decode(String.self, forKey: .releaseVersion)
        buildVersion = try container.decode(String.self, forKey: .buildVersion)
        confirmed = try container.decode(Bool.self, forKey: .confirmed)
        showcaseShown = try container.decodeIfPresent(Bool.self, forKey: .showcaseShown) ?? false
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(appId, forKey: .appId)
        try container.encode(schemeId, forKey: .schemeId)
        try container.encode(releaseId, forKey: .releaseId)
        try container.encode(bundleId, forKey: .bundleId)
        try container.encode(releaseVersion, forKey: .releaseVersion)
        try container.encode(buildVersion, forKey: .buildVersion)
        try container.encode(confirmed, forKey: .confirmed)
        try container.encode(showcaseShown, forKey: .showcaseShown)
    }
}

/// Whether the ids the server still offers are known. `.unknown` skips the
/// existence check for callers that have not fetched a Channel yet.
public enum ReleaseAvailability: Equatable, Sendable {
    case unknown
    case known(Set<Int>)
}

/// Result of checking a stored marker against the running app.
public enum MarkerEvaluation: Equatable {
    case absent
    case provisional(InstalledReleaseMarker)
    case confirmed(InstalledReleaseMarker)
    case stale
}

/// Validates a stored marker on launch. The install manifest sets
/// `bundle-version` from `release_version`, so that is the field compared with
/// `CFBundleShortVersionString`; `buildVersion` stays on the marker for display
/// and downgrade checks. Unknown availability skips the server-side existence
/// check for callers that have not fetched a Channel yet.
public func evaluateMarker(
    _ marker: InstalledReleaseMarker?,
    current: AppVersion,
    availability: ReleaseAvailability
) -> MarkerEvaluation {
    guard let marker = marker else { return .absent }
    guard marker.bundleId == current.bundleIdentifier,
          marker.releaseVersion == current.releaseVersion else {
        return .stale
    }
    if case .known(let ids) = availability, !ids.contains(marker.releaseId) {
        return .stale
    }
    return marker.confirmed ? .confirmed(marker) : .provisional(marker)
}

/// Records that the Showcase was presented for this installed Release. The
/// next check therefore falls back to the normal update prompt.
public func markingShowcaseShown(_ marker: InstalledReleaseMarker) -> InstalledReleaseMarker {
    var marker = marker
    marker.showcaseShown = true
    return marker
}

/// Records the Release the user chose to install. `channel.app` and
/// `channel.scheme` are root fields of the response; a Release carries neither.
/// The marker is unconfirmed until a later launch validates it against the
/// running app.
public func makeProvisionalMarker(
    release: Release,
    channel: Channel,
    bundleId: String
) -> InstalledReleaseMarker {
    InstalledReleaseMarker(
        appId: channel.app.id,
        schemeId: channel.scheme.id,
        releaseId: release.id,
        bundleId: bundleId,
        releaseVersion: release.releaseVersion,
        buildVersion: release.buildVersion,
        confirmed: false,
        showcaseShown: false
    )
}
