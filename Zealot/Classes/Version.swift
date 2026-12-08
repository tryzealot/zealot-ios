//
//  Version.swift
//  Zealot
//

/// Zealot SDK version info.
public enum ZealotSDK {
    /// The SDK version, reported to the server in the `sdk` query parameter.
    /// `Zealot.podspec` reads `s.version` from this line, so this is the only place to bump the version.
    public static let version = "0.3.0"
}
