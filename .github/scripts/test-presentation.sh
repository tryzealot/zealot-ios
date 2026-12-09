#!/bin/bash
# Run the UIKit-free presentation tests on macOS. The repository's Package.swift
# targets iOS because the UIKit sources need it, so CI uses this disposable
# manifest that builds only the presentation module.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/Zealot/Presentation" "$WORK/Zealot/Localizable" "$WORK/Tests/ZealotPresentationTests"
cp -R "$ROOT/Zealot/Presentation/." "$WORK/Zealot/Presentation/"
cp -R "$ROOT/Zealot/Localizable/." "$WORK/Zealot/Localizable/"
cp -R "$ROOT/Tests/ZealotPresentationTests/." "$WORK/Tests/ZealotPresentationTests/"

cat > "$WORK/Package.swift" <<'SWIFT'
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ZealotPresentationVerification",
    defaultLocalization: "en",
    platforms: [.macOS(.v10_15)],
    products: [
        .library(name: "ZealotPresentation", targets: ["ZealotPresentation"]),
    ],
    targets: [
        .target(name: "ZealotPresentation", path: "Zealot/Presentation"),
        .testTarget(
            name: "ZealotPresentationTests",
            dependencies: ["ZealotPresentation"],
            path: "Tests/ZealotPresentationTests",
            resources: [.process("Fixtures")]
        ),
    ]
)
SWIFT

cd "$WORK"
swift test
