//
//  MarkerReleaseAvailability.swift
//  Zealot
//

import Foundation

/// Confirms that the Release named by an Installed Release Marker is still on
/// the server. `/api/apps/versions` has no pagination metadata and returns
/// newest uploads first, so pages are walked until the id appears or an empty
/// page is reached. Paging uses the shared `HistoryClient`; this helper only
/// decides when to stop and what to return.
struct MarkerReleaseAvailability {
    private let client: Client

    init(client: Client) {
        self.client = client
    }

    /// Returns every Release id observed while searching. If the marker id is
    /// absent the caller discards the marker silently.
    func ids(including releaseId: Int, completion: @escaping (Set<Int>) -> Void) {
        fetch(page: 1, target: releaseId, seen: [], completion: completion)
    }

    private func fetch(page: Int, target: Int, seen: Set<Int>, completion: @escaping (Set<Int>) -> Void) {
        client.fetchHistory(page: page, perPage: 100) { result in
            switch result {
            case .success(let channel):
                let releases = channel.releases
                let collected = seen.union(releases.map(\.id))
                if collected.contains(target) || releases.isEmpty {
                    completion(collected)
                } else {
                    self.fetch(page: page + 1, target: target, seen: collected, completion: completion)
                }
            case .failure:
                completion(seen)
            }
        }
    }
}
