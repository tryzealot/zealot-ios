//
//  Version.swift
//  Zealot
//

/// Zealot SDK version info.
enum ZealotSDK {
    /// The SDK version, reported to the server in the `sdk` query parameter.
    /// `Zealot.podspec` reads `s.version` from this line, so this is the only place to bump the version.
    static let version = "0.3.0"
}
