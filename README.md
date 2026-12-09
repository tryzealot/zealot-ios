# Zealot iOS SDK

| Update prompt (iOS 15+) | Release History (iOS 15+) |
| :---: | :---: |
| <img src="documentation/images/update-sheet-v4.png" width="288" alt="Full-height iOS sheet with a large What's New title, version and release date, a trailing history icon in the header, a plain-text changelog with no icons, and a bottom-pinned Update button with Later underneath"> | <img src="documentation/images/release-history-v4.png" width="288" alt="Release History with a large title, close and refresh buttons, one rounded card per release, plain-text notes and a trailing install icon"> |

## Install

**Version 0.3.0** · iOS 12+ · Swift 5.1+

### CocoaPods

Add the SDK to your `Podfile`:

```ruby
pod 'Zealot', :git => 'https://github.com/tryzealot/zealot-ios.git', :branch => 'master'
```

Then install:

```sh
pod install
```

### Swift Package Manager

In Xcode, choose **File > Add Package Dependencies…** and enter
`https://github.com/tryzealot/zealot-ios.git`.

Or add it to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/tryzealot/zealot-ios.git", from: "0.3.0")
]
```

## Quickstart

Import `Zealot` and call `checkVersion()` from
`application:didFinishLaunchingWithOptions:`.

```swift
import Zealot

let zealot = Zealot(endpoint: "https://zealot.example.com", channelKey: "your-channel-key")
zealot.checkVersion()
```

For multiple channels, pass `channelKeys` with a default environment:

```swift
let zealot = Zealot(
    endpoint: "https://zealot.example.com",
    channelKeys: [
        "beta": "beta-channel-key",
        "test": "test-channel-key"
    ],
    default_enviroment: "beta"
)
zealot.checkVersion()
```

Objective-C:

```objective-c
#import <Zealot/Zealot-Swift.h>

Zealot *zealot = [[Zealot alloc] initWithEndpoint:@"https://zealot.example.com"
                                        channelKey:@"your-channel-key"];
[zealot checkVersion];
```

Use your server's base URL and the **Channel KEY** from its iOS channel. To see
the prompt, run an older build of the same app and publish a build with a higher
`CFBundleShortVersionString` to that channel.

## Native update sheet (iOS 15+)

On iOS 15+, `checkVersion()` presents a native sheet that opens at the large
detent, matching ReleaseNotesKit's full-height page sheet. Its custom header
shows the title **What's New** in a large bold face, with the version and
release date in secondary text below it and a `clock.arrow.circlepath` SF Symbol
at the header's trailing edge. A hairline divider separates the header from the
changelog, which is plain text with one `- ` line per change and no per-entry
icons. Every edge uses 16pt padding. The header and changelog scroll together;
`Update` is a full-width filled button pinned to the bottom, with `Later` as a
text button underneath, so a long changelog never pushes the actions off
screen. The history button opens Release History. iOS 12–14 keeps the system
alert and installer flow.

Release History has a large `Release History` title, refresh and close buttons,
and one rounded card per build, with its version, build, date, notes and a
trailing install icon; the running build shows a checkmark. There are no group
headings, so the version is not repeated. Installing an older build warns but
does not block. After an install succeeds, the next `checkVersion()` shows a
one-shot What's New showcase from the installed release marker. Both features
require iOS 15+.

### iOS 12–14

The deployment target stays iOS 12.0. On iOS 12–14, `checkVersion()` keeps the
original system alert instead of the sheet:

- A `UIAlertController` with the title **Update Available** and the message
  `version (build)`.
- A scrollable text view with a numbered changelog of all newer Releases
  (`1. ...`, `2. ...`), capped at half the screen height. Entries are plain
  text, without the sheet's header, divider, date line or SF Symbols.
- **Update** runs the existing installer flow; **Next time** dismisses the
  alert.

Detents, tint and font configuration, `dateFormat`, `.fullScreen`, Release
History, the What's New showcase and the Installed Release Marker are all iOS
15+ only. Older versions keep exactly the prompt and install path they had
before, so existing consumers are unaffected.

Configure the sheet (iOS 15+) before calling `checkVersion()`:

```swift
zealot.sheetConfiguration = SheetConfiguration(
    detents: [.medium, .large],
    tintColor: .systemOrange,
    font: .systemFont(ofSize: 17, weight: .medium),
    presentation: .sheet,
    dateFormat: "MMM d, yyyy"
)
```

`presentation` is `.sheet` (the default) or `.fullScreen`; full screen shows a
close button and ignores detents. `dateFormat` is any `DateFormatter` pattern
and defaults to `MMM d, yyyy`, which renders as `Feb 19, 2028`. A missing or
unparseable release date omits the date line.

Omitted values use the system defaults. The appearance always follows the
system; there is no interface-style override. English and Simplified Chinese
strings are bundled; other locales fall back to English.

### Releasing

The SDK version is declared once in `Zealot/Classes/Version.swift`; the podspec
reads it from there. To publish a release:

1. Move the `Unreleased` entries in `CHANGELOG.md` under a new `## X.Y.Z`
   heading, keeping any entries that are still pending in `Unreleased`.
2. Bump `ZealotSDK.version` to the same `X.Y.Z`.
3. Commit the changes, then run `git tag vX.Y.Z && git push origin vX.Y.Z`.

The tag push triggers `.github/workflows/release.yml`. It runs the presentation
tests and builds the Example app, then publishes a GitHub Release using the
matching `## X.Y.Z` section of `CHANGELOG.md` plus installation snippets. The
tag must match `Version.swift` and have a non-empty changelog section; an
existing published release for the same tag is left alone.

## Documentation

| Guide | What it covers |
| --- | --- |
| [Changelog](CHANGELOG.md) | Unreleased changes and published version notes |
| [Example app](Example) | Run the local Swift Package sample, enter a server URL and Channel KEY, and preview the prompt |
| [Releases](https://github.com/tryzealot/zealot-ios/releases) | Versions and release notes |

## Author

icyleaf, icyleaf.cn@gmail.com

## License

Zealot is available under the MIT license. See the LICENSE file for more info.
