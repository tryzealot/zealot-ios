// swift-tools-version:5.5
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
        .library(
            name: "ZealotPresentation",
            targets: ["ZealotPresentation"]
        ),
    ],
    targets: [
        .target(
            name: "ZealotPresentation",
            path: "Zealot/Presentation"
        ),
        .target(
            name: "Zealot",
            dependencies: ["ZealotPresentation"],
            path: "Zealot",
            exclude: ["Assets", "Presentation"],
            sources: ["Classes"],
            resources: [.process("Localizable")]
        ),
        .testTarget(
            name: "ZealotPresentationTests",
            dependencies: ["ZealotPresentation"],
            path: "Tests/ZealotPresentationTests",
            resources: [.process("Fixtures")]
        ),
    ],
    swiftLanguageVersions: [.v5]
)
