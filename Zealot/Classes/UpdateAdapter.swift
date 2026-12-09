//
//  UpdateAdapter.swift
//  Zealot
//

import Foundation
import UIKit

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

extension Zealot {
    /// Keeps the public `checkVersion()` entry point while choosing the
    /// platform-appropriate prompt. iOS 12–14 keeps the original alert.
    func handleUpdateCheck(_ channel: Channel) {
        if #available(iOS 15.0, *) {
            handleMarkerAwareCheck(channel)
        } else {
            showAlert(channel)
        }
    }

    /// iOS 12–14 never enters this path: the marker and the What's New
    /// Showcase are iOS 15+ capabilities.
    @available(iOS 15.0, *)
    private func handleMarkerAwareCheck(_ channel: Channel) {
        let store = ZealotMarkerStorage.store
        let current = currentAppVersion()

        switch evaluateMarker(store.load(), current: current, availability: .unknown) {
        case .stale:
            store.save(nil)
            presentDecision(normalDecision(current: current, channel: channel), channel: channel)
        case .absent:
            presentDecision(normalDecision(current: current, channel: channel), channel: channel)
        case .provisional(let marker):
            var confirmed = marker
            confirmed.confirmed = true
            store.save(confirmed)
            continueCheck(with: confirmed, current: current, channel: channel)
        case .confirmed(let marker):
            continueCheck(with: marker, current: current, channel: channel)
        }
    }

    @available(iOS 15.0, *)
    private func normalDecision(current: AppVersion, channel: Channel) -> UpdateDecision {
        decideUpdate(
            current: current,
            marker: nil,
            latest: channel,
            style: sheetConfiguration.style,
            availability: .unknown
        )
    }

    /// Confirms the marker's Release still exists, then asks for only the
    /// Releases newer than the installed build. A stale marker is discarded
    /// silently and the check falls back to the response already received.
    @available(iOS 15.0, *)
    private func continueCheck(with marker: InstalledReleaseMarker, current: AppVersion, channel: Channel) {
        let key = channelKeys[enviroment] ?? channelKeys[defaultEnvironment] ?? ""
        let client = Client(endpoint: endpoint, channelKey: key)
        let availability = MarkerReleaseAvailability(client: client)
        availability.ids(including: marker.releaseId) { [weak self] ids in
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard ids.contains(marker.releaseId) else {
                    ZealotMarkerStorage.store.save(nil)
                    self.presentDecision(self.normalDecision(current: current, channel: channel), channel: channel)
                    return
                }

                let client = Client(endpoint: self.endpoint, channelKey: key)
                client.checkVersion(
                    releaseVersion: marker.releaseVersion,
                    buildVersion: marker.buildVersion
                ) { [weak self] result in
                    DispatchQueue.main.async {
                        guard let self = self else { return }
                        switch result {
                        case .success(let latest):
                            let decision = decideUpdate(
                                current: current,
                                marker: marker,
                                latest: latest,
                                style: self.sheetConfiguration.style,
                                availability: .known(ids)
                            )
                            if case .whatsNew = decision {
                                // The Showcase is a one-time event for this install.
                                // Persist before presenting so a later check shows
                                // the normal prompt with its Update action.
                                ZealotMarkerStorage.store.save(markingShowcaseShown(marker))
                            }
                            self.presentDecision(decision, channel: channel)
                        case .failure:
                            self.presentDecision(self.normalDecision(current: current, channel: channel), channel: channel)
                        }
                    }
                }
            }
        }
    }

    @available(iOS 15.0, *)
    private func presentDecision(_ decision: UpdateDecision, channel: Channel) {
        switch decision {
        case .prompt(let prompt):
            presentUpdateSheet(prompt, channel: channel)
        case .whatsNew(let showcase):
            presentWhatsNewSheet(showcase)
        case .none:
            break
        }
    }

    func currentAppVersion() -> AppVersion {
        let info = Bundle.main.infoDictionary
        return AppVersion(
            bundleIdentifier: info?["CFBundleIdentifier"] as? String ?? "",
            // The install manifest's bundle-version comes from the Release's
            // release_version, so this is the value that identifies an install.
            releaseVersion: info?["CFBundleShortVersionString"] as? String ?? "",
            buildVersion: info?["CFBundleVersion"] as? String ?? ""
        )
    }

    @available(iOS 15.0, *)
    private func presentUpdateSheet(_ prompt: PromptPresentation, channel: Channel) {
        let navigationBox = SheetNavigationBox()
        let controller = UpdateSheetViewController(
            presentation: prompt,
            installAction: { [self] release in install(release: release, channel: channel) },
            dismissAction: { WindowHandler.shared.dismiss() },
            viewHistoryAction: { [weak self, navigationBox] in
                guard let self = self, let navigationController = navigationBox.controller else { return }
                self.pushReleaseHistory(into: navigationController)
            }
        )
        let navigationController = SheetUIHelpers.presentSheet(style: prompt.style, root: controller)
        navigationBox.controller = navigationController
    }

    @available(iOS 15.0, *)
    private func pushReleaseHistory(into navigationController: UINavigationController) {
        guard let channelKey = channelKeys[enviroment] ?? channelKeys[defaultEnvironment] else { return }

        let client = Client(endpoint: endpoint, channelKey: channelKey)
        navigationController.pushViewController(
            HistoryViewController(
                client: client,
                current: currentAppVersion(),
                installAction: { [weak self] release, channel, completion in
                    guard let self = self, let completion = completion else { return }
                    self.install(release: release, channel: channel, completion: completion)
                },
                style: sheetConfiguration.style
            ),
            animated: true
        )

        if let sheet = navigationController.sheetPresentationController {
            // Detent.identifier is iOS 16+; the configured style already tells
            // us whether a large detent is present.
            if !sheetConfiguration.style.detents.contains(.large) {
                sheet.detents.append(.large())
            }
            sheet.selectedDetentIdentifier = .large
        }
    }
}

@available(iOS 15.0, *)
private final class SheetNavigationBox {
    weak var controller: UINavigationController?
}
