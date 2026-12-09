import Foundation

/// The running app's identity as reported by its bundle.
public struct AppVersion: Equatable, Codable, Sendable {
    public let bundleIdentifier: String
    /// `CFBundleShortVersionString`. The install manifest's `bundle-version` is the
    /// Release's `release_version`, so this is the value used for marker identity.
    public let releaseVersion: String
    /// `CFBundleVersion`, used for display and downgrade checks only.
    public let buildVersion: String

    public init(bundleIdentifier: String, releaseVersion: String, buildVersion: String) {
        self.bundleIdentifier = bundleIdentifier
        self.releaseVersion = releaseVersion
        self.buildVersion = buildVersion
    }
}

public struct AppReference: Codable, Equatable, Sendable {
    public let id: Int

    public init(id: Int) {
        self.id = id
    }
}

public struct SchemeReference: Codable, Equatable, Sendable {
    public let id: Int

    public init(id: Int) {
        self.id = id
    }
}

public struct ChangelogEntry: Decodable, Equatable, Sendable {
    public let message: String
    public let author: String?
    public let date: String?

    public init(message: String, author: String? = nil, date: String? = nil) {
        self.message = message
        self.author = author
        self.date = date
    }
}

/// A single uploaded build of a Channel.
public struct Release: Decodable, Equatable, Sendable, Identifiable {
    public let id: Int
    public let version: Int?
    public let releaseVersion: String
    public let buildVersion: String
    public let bundleId: String
    public let appName: String
    public let installUrl: String
    public let changelog: [ChangelogEntry]
    public let textChangelog: String?
    public let uploadedAt: String?

    private enum CodingKeys: String, CodingKey {
        case id
        case version
        case releaseVersion = "release_version"
        case buildVersion = "build_version"
        case bundleId = "bundle_id"
        case appName = "app_name"
        case installUrl = "install_url"
        case changelog
        case textChangelog = "text_changelog"
        case uploadedAt = "created_at"
        case legacyUploadedAt = "uploaded_at"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        version = try container.decodeIfPresent(Int.self, forKey: .version)
        releaseVersion = try container.decode(String.self, forKey: .releaseVersion)
        buildVersion = try container.decode(String.self, forKey: .buildVersion)
        bundleId = try container.decode(String.self, forKey: .bundleId)
        appName = try container.decode(String.self, forKey: .appName)
        installUrl = try container.decode(String.self, forKey: .installUrl)
        changelog = try container.decodeIfPresent([ChangelogEntry].self, forKey: .changelog) ?? []
        textChangelog = try container.decodeIfPresent(String.self, forKey: .textChangelog)
        uploadedAt = try container.decodeIfPresent(String.self, forKey: .uploadedAt)
            ?? container.decodeIfPresent(String.self, forKey: .legacyUploadedAt)
    }

    public init(
        id: Int,
        version: Int?,
        releaseVersion: String,
        buildVersion: String,
        bundleId: String,
        appName: String,
        installUrl: String,
        changelog: [ChangelogEntry],
        textChangelog: String?,
        uploadedAt: String?
    ) {
        self.id = id
        self.version = version
        self.releaseVersion = releaseVersion
        self.buildVersion = buildVersion
        self.bundleId = bundleId
        self.appName = appName
        self.installUrl = installUrl
        self.changelog = changelog
        self.textChangelog = textChangelog
        self.uploadedAt = uploadedAt
    }
}

/// Flat response envelope shared by `/api/apps/latest` and `/api/apps/versions`.
/// `app`, `scheme`, `appName` and `bundleId` are root fields; they are not part
/// of each Release.
public struct Channel: Decodable, Equatable, Sendable {
    public let app: AppReference
    public let scheme: SchemeReference
    public let appName: String?
    public let bundleId: String?
    public let releases: [Release]

    private enum CodingKeys: String, CodingKey {
        case app
        case scheme
        case appName = "app_name"
        case bundleId = "bundle_id"
        case releases
    }

    public init(
        app: AppReference,
        scheme: SchemeReference,
        appName: String?,
        bundleId: String?,
        releases: [Release]
    ) {
        self.app = app
        self.scheme = scheme
        self.appName = appName
        self.bundleId = bundleId
        self.releases = releases
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        app = try container.decode(AppReference.self, forKey: .app)
        scheme = try container.decode(SchemeReference.self, forKey: .scheme)
        appName = try container.decodeIfPresent(String.self, forKey: .appName)
        bundleId = try container.decodeIfPresent(String.self, forKey: .bundleId)

        if let releases = try? container.decode([Release].self, forKey: .releases) {
            self.releases = releases
        } else {
            // The update endpoint can return a single Release instead of an array
            // when only a bundle id is supplied.
            let release = try container.decode(Release.self, forKey: .releases)
            self.releases = [release]
        }
    }
}
