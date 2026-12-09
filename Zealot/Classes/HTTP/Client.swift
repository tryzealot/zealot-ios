//
//  Client.swift
//  Zealot
//
//  Created by icyleaf on 2020/1/8.
//

import Foundation

@objcMembers
public final class Client {
    var endpoint: String
    var channelKey: String

    typealias CompletionHandler = (Result<Channel, ZealotError>) -> Void

    public init(endpoint: String, channelKey: String) {
        self.endpoint = endpoint
        self.channelKey = channelKey
    }

    func checkVersion(completion: CompletionHandler?) {
        requestLatest(releaseVersion: version, buildVersion: buildVersion, completion: completion)
    }

    /// Requests only Releases newer than the confirmed marker's installed build.
    /// The Channel Key stays in the request only; it is never persisted.
    func checkVersion(releaseVersion: String, buildVersion: String, completion: CompletionHandler?) {
        requestLatest(releaseVersion: releaseVersion, buildVersion: buildVersion, completion: completion)
    }

    private func requestLatest(releaseVersion: String, buildVersion: String, completion: CompletionHandler?) {
        var component = URLComponents(string: "\(endpoint)/api/apps/latest")!
        component.queryItems = buildQuery(releaseVersion: releaseVersion, buildVersion: buildVersion)

        let request = URLRequest(url: component.url!)
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data, let response = response as? HTTPURLResponse,
                response.statusCode == 200, error == nil else {
                    completion?(.failure(.notFoundChannel))
                    return
            }

            do {
                let decoder = JSONDecoder()
                let channel = try decoder.decode(Channel.self, from: data)
                completion?(.success(channel))
            } catch let parsingError {
                completion?(.failure(.invaildJson(parsingError.localizedDescription)))
            }
        }
        task.resume()
    }

    func buildQuery() -> [URLQueryItem] {
        return buildQuery(releaseVersion: version, buildVersion: buildVersion)
    }

    private func buildQuery(releaseVersion: String, buildVersion: String) -> [URLQueryItem] {
        return [
            URLQueryItem(name: "channel_key", value: channelKey),
            URLQueryItem(name: "bundle_id", value: bundleId),
            URLQueryItem(name: "release_version", value: releaseVersion),
            URLQueryItem(name: "build_version", value: buildVersion),
            URLQueryItem(name: "sdk", value: sdkInfo)
        ]
    }
}

extension Client {
    var bundleId: String {
        return Bundle.main.infoDictionary?["CFBundleIdentifier"] as! String
    }

    var version: String {
        return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as! String
    }

    var buildVersion: String {
        return Bundle.main.infoDictionary?["CFBundleVersion"] as! String
    }

    var sdkInfo: String {
        return "ios-\(ZealotSDK.version)"
    }
}
