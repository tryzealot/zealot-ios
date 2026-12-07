//
//  Bundle+Extensions.swift
//  Zealot
//
//  Created by Brovko Roman on 14.03.2025.
//

import Foundation

extension Bundle {
    final class func localizedString(forKey key: String) -> String {
        guard let path = zealotBundlePath() else {
            return key
        }

        return Bundle(path: path)?.localizedString(forKey: key, value: key, table: nil) ?? key
    }
    
    /// Constants used in the `Bundle` extension.
    struct Constants {
        /// Constant for the `.bundle` file extension.
        static let bundleExtension = "bundle"
    }
}

private extension Bundle {
    /// The path to Zealot's localization `Bundle`.
    ///
    /// - Returns: The bundle's path or `nil`.
    final class func zealotBundlePath() -> String? {
#if SWIFT_PACKAGE
        // SwiftPM puts the `.lproj` folders directly into the resource bundle, there is no nested `Zealot.bundle`.
        return Bundle.module.bundlePath
#else
        return Bundle(for: Zealot.self).path(forResource: "\(Zealot.self)", ofType: Constants.bundleExtension)
#endif
    }
}
