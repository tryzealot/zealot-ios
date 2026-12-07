// swift-tools-version:5.5
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Zealot",
    defaultLocalization: "en",
    platforms: [
        // Keep in sync with `s.ios.deployment_target` in Zealot.podspec.
        .iOS(.v12),
    ],
    products: [
        .library(
            name: "Zealot",
            targets: ["Zealot"]
        ),
    ],
    targets: [
        .target(
            name: "Zealot",
            path: "Zealot",
            exclude: ["Assets"],
            sources: ["Classes"],
            resources: [.process("Localizable")]
        ),
    ],
    swiftLanguageVersions: [.v5]
)
