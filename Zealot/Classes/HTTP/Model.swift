//
//  Model.swift
//  Zealot
//
//  Created by icyleaf on 2020/1/7.
//

import Foundation

#if SWIFT_PACKAGE
import ZealotPresentation

// The response models live in the UIKit-free presentation target. Under
// SwiftPM the two targets are separate modules, so the existing UIKit adapters
// keep their unqualified names through these aliases. CocoaPods compiles both
// source folders into one module and sees the types directly.
typealias Channel = ZealotPresentation.Channel
typealias Release = ZealotPresentation.Release
typealias ChangelogEntry = ZealotPresentation.ChangelogEntry
#endif
