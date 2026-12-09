//
//  InstallAction.swift
//  Zealot
//

import UIKit

public extension Zealot {
    /// Opens the install URL supplied by the server and closes the prompt that
    /// triggered it. Shared by the alert fallback and the iOS 15 sheet so both
    /// install paths behave the same way.
    func install(url: String) {
        openInstallURL(url, dismissOnFailure: true, completion: nil)
    }

    /// Completion-aware variant for Release History. A failed URL open leaves
    /// the history page in place so it can explain a removed build.
    func install(url: String, completion: @escaping (Bool) -> Void) {
        openInstallURL(url, dismissOnFailure: false, completion: completion)
    }

    private func openInstallURL(
        _ url: String,
        dismissOnFailure: Bool,
        completion: ((Bool) -> Void)?
    ) {
        guard let installURL = URL(string: url) else {
            completion?(false)
            return
        }

        if #available(iOS 10.0, *) {
            UIApplication.shared.open(installURL, options: [:]) { opened in
                if opened || dismissOnFailure {
                    WindowHandler.shared.dismiss()
                }
                completion?(opened)
            }
        } else {
            if dismissOnFailure { WindowHandler.shared.dismiss() }
            UIApplication.shared.openURL(installURL)
            completion?(true)
            if !dismissOnFailure { WindowHandler.shared.dismiss() }
        }
    }
}
