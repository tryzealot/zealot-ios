import Foundation

public enum SheetDetent: Equatable, Sendable {
    case medium
    case large
}

/// How the native iOS 15 sheet is presented. `sheet` keeps the platform
/// bottom sheet; `fullScreen` covers the host app. The host chooses; the SDK
/// does not special-case a page.
public enum SheetPresentation: Equatable, Sendable {
    case sheet
    case fullScreen
}

public struct SheetStyle: Equatable, Sendable {
    public var presentation: SheetPresentation
    public var detents: [SheetDetent]
    public var tintColorHex: String?
    public var fontName: String?
    public var fontSize: Double?
    /// `DateFormatter` pattern for the "Released on" line. `nil` uses
    /// `SheetStyle.defaultDateFormat`.
    public var dateFormat: String?

    public init(
        presentation: SheetPresentation = .sheet,
        detents: [SheetDetent] = [.medium, .large],
        tintColorHex: String? = nil,
        fontName: String? = nil,
        fontSize: Double? = nil,
        dateFormat: String? = nil
    ) {
        self.presentation = presentation
        self.detents = detents
        self.tintColorHex = tintColorHex
        self.fontName = fontName
        self.fontSize = fontSize
        self.dateFormat = dateFormat
    }

    public static let `default` = SheetStyle()

    /// Produces `Feb 19, 2028`.
    public static let defaultDateFormat = "MMM d, yyyy"

    public var resolvedDateFormat: String {
        let trimmed = dateFormat?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? SheetStyle.defaultDateFormat : trimmed
    }
}
