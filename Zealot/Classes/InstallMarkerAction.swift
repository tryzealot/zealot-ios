//
//  InstallMarkerAction.swift
//  Zealot
//

import Foundation

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

extension Zealot {
    /// Shared install entry point for the iOS 15 sheet and the iOS 12–14 alert.
    /// The provisional marker is written before the server-supplied URL opens,
    /// so both paths record the same Release identity.
    func install(release: Release, channel: Channel) {
        recordProvisionalMarker(for: release, channel: channel)
        install(url: release.installUrl)
    }

    /// Completion-aware overload used only by Release History. Marker recording
    /// is identical to the prompt path; the result only decides whether the
    /// history page shows the retention-policy message.
    func install(release: Release, channel: Channel, completion: @escaping (Bool) -> Void) {
        recordProvisionalMarker(for: release, channel: channel)
        install(url: release.installUrl, completion: completion)
    }

    private func recordProvisionalMarker(for release: Release, channel: Channel) {
        let bundleId = release.bundleId.isEmpty ? (channel.bundleId ?? "") : release.bundleId
        let marker = makeProvisionalMarker(
            release: release,
            channel: channel,
            bundleId: bundleId
        )
        ZealotMarkerStorage.store.save(marker)
    }
}
