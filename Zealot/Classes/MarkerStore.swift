//
//  MarkerStore.swift
//  Zealot
//

import Foundation

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

/// Storage stays outside the presentation seam: adapters swap implementations,
/// tests never need real preferences.
protocol MarkerStore {
    func load() -> InstalledReleaseMarker?
    func save(_ marker: InstalledReleaseMarker?)
}

/// Persists only the marker's encoded identity fields. Channel Keys and
/// install URLs are never part of this value.
final class UserDefaultsMarkerStore: MarkerStore {
    private static let key = "zealot.installed_release_marker"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> InstalledReleaseMarker? {
        guard let data = defaults.data(forKey: UserDefaultsMarkerStore.key) else { return nil }
        return try? JSONDecoder().decode(InstalledReleaseMarker.self, from: data)
    }

    func save(_ marker: InstalledReleaseMarker?) {
        guard let marker = marker else {
            defaults.removeObject(forKey: UserDefaultsMarkerStore.key)
            return
        }
        guard let data = try? JSONEncoder().encode(marker) else { return }
        defaults.set(data, forKey: UserDefaultsMarkerStore.key)
    }
}

/// Single place the UI adapters use so storage can be replaced without
/// changing install or update-check code.
enum ZealotMarkerStorage {
    static var store: MarkerStore = UserDefaultsMarkerStore()
}
