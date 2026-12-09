//
//  SheetConfiguration.swift
//  Zealot
//

import UIKit

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

/// Host-facing styling for the iOS 15 native update sheet. These values are
/// ignored by the iOS 12–14 alert and by the system installer. Sheet appearance
/// always follows the system; there is no interface-style override.
public struct SheetConfiguration {
    public enum Detent {
        case medium
        case large
    }

    public enum Presentation: Equatable {
        case sheet
        case fullScreen
    }

    public var detents: [Detent]
    public var tintColor: UIColor?
    public var font: UIFont?
    public var presentation: Presentation
    /// `DateFormatter` pattern for the "Released on" line. `nil` uses
    /// `MMM d, yyyy`, which renders as `Feb 19, 2028`.
    public var dateFormat: String?

    public init(
        detents: [Detent] = [.medium, .large],
        tintColor: UIColor? = nil,
        font: UIFont? = nil,
        presentation: Presentation = .sheet,
        dateFormat: String? = nil
    ) {
        self.detents = detents
        self.tintColor = tintColor
        self.font = font
        self.presentation = presentation
        self.dateFormat = dateFormat
    }

    /// Converts host UIKit values into the UIKit-free style passed to
    /// presentation decisions. Alpha is not part of the style's hex tint.
    public var style: SheetStyle {
        let name = font?.fontName
        // System fonts expose private names such as ".SFUI-Medium", which
        // UIFont(name:size:) cannot resolve reliably. Pass only the size so
        // the UIKit layer keeps using systemFont(with the requested weight).
        let isSystemFont = name?.hasPrefix(".") == true
        return SheetStyle(
            presentation: presentation == .fullScreen ? .fullScreen : .sheet,
            detents: detents.map { detent -> SheetDetent in
                switch detent {
                case .medium: return .medium
                case .large: return .large
                }
            },
            tintColorHex: tintColor?.zealotHexString(),
            fontName: isSystemFont ? nil : name,
            fontSize: font.map { Double($0.pointSize) },
            dateFormat: dateFormat
        )
    }
}

private extension UIColor {
    func zealotHexString() -> String? {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        if getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
            return String(
                format: "#%02X%02X%02X",
                zealotHexComponent(red),
                zealotHexComponent(green),
                zealotHexComponent(blue)
            )
        }

        var white: CGFloat = 0
        guard getWhite(&white, alpha: &alpha) else { return nil }
        return String(
            format: "#%02X%02X%02X",
            zealotHexComponent(white),
            zealotHexComponent(white),
            zealotHexComponent(white)
        )
    }
}

private func zealotHexComponent(_ value: CGFloat) -> Int {
    Int((min(max(value, 0), 1) * 255).rounded())
}
