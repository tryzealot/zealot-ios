//
//  HistoryClient.swift
//  Zealot
//

import Foundation

extension Client {
    /// Fetches one page of the Channel's Release History. The endpoint carries
    /// no pagination metadata, so callers keep track of pages themselves. The
    /// root Channel is returned so installs can record the Installed Release
    /// Marker with the same app and scheme identity as the update prompt.
    func fetchHistory(page: Int, perPage: Int = 100, completion: Client.CompletionHandler?) {
        var components = URLComponents(string: "\(endpoint)/api/apps/versions")!
        components.queryItems = [
            URLQueryItem(name: "channel_key", value: channelKey),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "per_page", value: String(perPage)),
        ]

        let request = URLRequest(url: components.url!)
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data, let http = response as? HTTPURLResponse,
                  http.statusCode == 200, error == nil else {
                completion?(.failure(.notFoundChannel))
                return
            }

            do {
                let channel = try JSONDecoder().decode(Channel.self, from: data)
                completion?(.success(channel))
            } catch let parsingError {
                completion?(.failure(.invaildJson(parsingError.localizedDescription)))
            }
        }
        task.resume()
    }
}
