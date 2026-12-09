# Changelog

Check [GitHub Releases](https://github.com/tryzealot/zealot-ios/releases)
for published versions.

## Unreleased

- Add a native iOS 15 update sheet with a plain-text, icon-free changelog,
  pinned actions, 16pt padding and a configurable large or full-screen
  presentation. iOS 12–14 keeps the original system alert.
- Add Release History as rounded release cards with an install action and a
  one-shot What's New showcase driven by a local Installed Release Marker.
- Move version decisions into a UIKit-free `ZealotPresentation` module with
  fixture-driven tests. Network, storage and UI remain thin adapters.
- Switch the Example app from CocoaPods to a local Swift Package reference, so
  it builds without `pod install` and CI can use the same Xcode project.
- Remove the stale `_Pods.xcodeproj` symlink and pin the CocoaPods install
  example to the released tag, matching SwiftPM and the podspec.
- Document the iOS 12–14 fallback and the sheet configuration in the README.

## 0.3.0

- Add Swift Package Manager support alongside CocoaPods.
- Expose `ZealotSDK.version` and read the podspec version from that single
  source of truth.
- Localize the built-in prompt in English and Simplified Chinese, with English
  fallback for other locales.
- Keep the deployment target at iOS 12.0.
