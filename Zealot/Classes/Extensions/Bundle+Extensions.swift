//
//  Bundle+Extensions.swift
//  Zealot
//
//  Created by Brovko Roman on 14.03.2025.
//

import Foundation

extension Bundle {
    final class func localizedString(forKey key: String) -> String {
        return zealotBundle?.localizedString(forKey: key, value: key, table: nil) ?? key
    }
    
    /// Constants used in the `Bundle` extension.
    struct Constants {
        /// Constant for the `.bundle` file extension.
        static let bundleExtension = "bundle"
    }
}

private extension Bundle {
    /// Zealot's localization `Bundle`, or `nil` if it cannot be found.
    static var zealotBundle: Bundle? {
#if SWIFT_PACKAGE
        // SwiftPM puts the `.lproj` folders directly into the resource bundle, there is no nested `Zealot.bundle`.
        return Bundle.module
#else
        return Bundle(for: Zealot.self)
            .path(forResource: "\(Zealot.self)", ofType: Constants.bundleExtension)
            .flatMap(Bundle.init(path:))
#endif
    }
}
