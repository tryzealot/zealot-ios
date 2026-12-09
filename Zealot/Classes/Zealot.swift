//
//  Zealot.swift
//  Zealot
//
//  Created by icyleaf on 2020/1/7.
//

import UIKit

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

@objcMembers
public final class Zealot: NSObject {
    public let defaultEnvironment: String = "default"
    public var enviroment: String
    public var endpoint: String
    public var channelKeys: [String: String] = [:]
    public var sheetConfiguration: SheetConfiguration = SheetConfiguration()

    public init(endpoint: String, channelKey: String) {
        self.endpoint = endpoint
        self.enviroment = defaultEnvironment
        self.channelKeys[enviroment] = channelKey
        super.init()
    }

    public init(endpoint: String, channelKey: String, enviroment: String) {
        self.endpoint = endpoint
        self.enviroment = enviroment
        self.channelKeys[enviroment] = channelKey
        super.init()
    }

    public init(endpoint: String, channelKeys: [String: String], default_enviroment: String) {
        self.endpoint = endpoint
        self.enviroment = default_enviroment
        self.channelKeys = channelKeys
        super.init()
    }
}

// MARK: - Public methods
public extension Zealot {

    func setChannelKey(channelKey: String, environment: String) {
        self.channelKeys[environment] = channelKey
    }

    func checkVersion() {
        let client = try! Client(endpoint: endpoint, channelKey: useChannelKey())
        client.checkVersion { (result) in
            switch result {
            case .success(let channel):
                DispatchQueue.main.async {
                    self.handleUpdateCheck(channel)
                }
            case .failure(_): break  // ignore
            }
        }
    }
}

// MARK: - Alert
extension Zealot {
    func showAlert(_ channel: Channel) {
        guard channel.releases.count > 0 else { return }
        let alertController = createAlertVC(releases: channel.releases, channel: channel)
        WindowHandler.shared.present(viewController: alertController)
    }

    func updateAlertAction(release: Release, channel: Channel) -> UIAlertAction {
        let title = Bundle.localizedString(forKey: "Update")
        return UIAlertAction(title: title, style: .default) { [self] _ in
            install(release: release, channel: channel)
        }
    }

    func cancelAlertAction() -> UIAlertAction {
        let title = Bundle.localizedString(forKey: "Next time")
        return UIAlertAction(title: title, style: .cancel) { (UIAlertAction) in
            WindowHandler.shared.dismiss()
        }
    }

    func createAlertVC(releases: [Release], channel: Channel) -> UIAlertController {
        let release = releases[0]

        let title = Bundle.localizedString(forKey: "Update Available")
        let message = "\(release.releaseVersion) (\(release.buildVersion))"
        let changelog = numberedChangelog(releases)

        let alert = UIAlertController(title: title,
                                                message: message,
                                                preferredStyle: .alert)

        alert.setMaxHeight(UIScreen.main.bounds.height / 2)
        alert.addTextView(text: changelog)
        alert.addAction(updateAlertAction(release: release, channel: channel))
        alert.addAction(cancelAlertAction())

        return alert
    }
}

// MARK: - Helper methods
private extension Zealot {
    func useChannelKey() throws -> String {
        guard let channelKey = channelKeys[enviroment] else {
            let defaultChannelkey = channelKeys[defaultEnvironment]
            if defaultChannelkey != nil {
                return defaultChannelkey!
            }

            throw ZealotError.notFoundChannelKey
        }

        return channelKey
    }
}

enum ZealotError: Error {
    case notFoundChannelKey
    case notFoundChannel
    case invaildJson(String)
}
