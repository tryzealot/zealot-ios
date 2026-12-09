//
//  SheetUIHelpers.swift
//  Zealot
//

import UIKit

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

/// The scrollable body and the bottom-pinned actions of a sheet. Keeping the
/// actions out of the scroll view means a long changelog can never push
/// `Update` off screen; keeping the metadata inside the scroll view means a
/// tall version string cannot overlap the actions on a short sheet.
@available(iOS 15.0, *)
struct SheetLayout {
    let content: UIStackView
    let actions: UIStackView
}

/// UIKit pieces shared by the native iOS 15 update and showcase sheets.
@available(iOS 15.0, *)
enum SheetUIHelpers {
    /// ReleaseNotesKit wraps its whole layout in SwiftUI's default `.padding()`.
    static let sheetInset: CGFloat = 16

    /// A plain, trait-aware sheet background. `UIColor.systemBackground` is a
    /// dynamic system color that iOS 26 can leave undrawn inside a scroll
    /// view, which punches a transparent hole through the sheet. A provider
    /// that resolves to plain white/black keeps the sheet opaque and still
    /// follows the system appearance.
    static let sheetBackgroundColor = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 0, alpha: 1)
            : UIColor(white: 1, alpha: 1)
    }

    // MARK: - Text

    /// Dynamic-type-aware label used by every sheet. The metadata caps its
    /// scaling so a very large accessibility size cannot push the changelog
    /// out of the sheet; the changelog itself is scrollable and uncapped.
    static func makeLabel(
        _ text: String,
        size: Double,
        weight: UIFont.Weight = .regular,
        maximumPointSize: CGFloat? = nil,
        style: SheetStyle
    ) -> UILabel {
        let pointSize = CGFloat(size)
        let base: UIFont
        if let name = style.fontName, let custom = UIFont(name: name, size: pointSize) {
            base = custom
        } else {
            base = .systemFont(ofSize: pointSize, weight: weight)
        }

        let label = UILabel()
        if let maximumPointSize {
            label.font = UIFontMetrics.default.scaledFont(
                for: base,
                maximumPointSize: maximumPointSize
            )
        } else {
            label.font = UIFontMetrics.default.scaledFont(for: base)
        }
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 0
        label.text = text
        return label
    }

    /// The configured tint, independent of view-hierarchy timing. Sheet
    /// controllers may load before the navigation controller applies its tint.
    static func tintColor(for style: SheetStyle) -> UIColor {
        guard let hex = style.tintColorHex else { return .systemBlue }
        return UIColor(zealotHex: hex) ?? .systemBlue
    }

    // MARK: - Header

    /// The title, its secondary version/date lines and the trailing icon
    /// buttons share one header row, so `View history` sits beside the title
    /// block instead of floating above it in a navigation bar. The divider
    /// follows the row; the caller's stack spacing supplies 16pt under it.
    static func makeHeader(
        _ header: SheetHeaderPresentation,
        style: SheetStyle,
        trailingButtons: [UIButton] = []
    ) -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .top
        row.spacing = 12

        let labels = UIStackView()
        labels.axis = .vertical
        labels.spacing = 4

        let preferredSize = style.fontSize ?? 15
        let title = makeLabel(
            header.title,
            size: preferredSize + 15,
            weight: .bold,
            maximumPointSize: 46,
            style: style
        )
        title.accessibilityTraits.insert(.header)
        labels.addArrangedSubview(title)

        let version = makeLabel(
            header.version,
            size: preferredSize,
            maximumPointSize: 24,
            style: style
        )
        version.textColor = .secondaryLabel
        labels.addArrangedSubview(version)

        if let releasedOn = header.releasedOn {
            let date = makeLabel(
                releasedOn,
                size: preferredSize,
                maximumPointSize: 24,
                style: style
            )
            date.textColor = .secondaryLabel
            labels.addArrangedSubview(date)
        }

        labels.setContentHuggingPriority(.defaultLow, for: .horizontal)
        labels.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(labels)

        if !trailingButtons.isEmpty {
            let trailing = UIStackView(arrangedSubviews: trailingButtons)
            trailing.axis = .horizontal
            trailing.alignment = .top
            trailing.spacing = 4
            trailing.setContentHuggingPriority(.required, for: .horizontal)
            trailing.setContentCompressionResistancePriority(.required, for: .horizontal)
            row.addArrangedSubview(trailing)
        }

        let column = UIStackView()
        column.axis = .vertical
        column.spacing = sheetInset
        column.addArrangedSubview(row)
        column.addArrangedSubview(makeDivider())
        return column
    }

    /// The release-history action shown at the header's trailing edge.
    static func makeHistoryButton(
        tintColor: UIColor,
        target: Any?,
        action: Selector
    ) -> UIButton {
        makeSymbolButton(
            systemName: "clock.arrow.circlepath",
            accessibilityLabel: Bundle.localizedString(forKey: "View history"),
            tintColor: tintColor,
            pointSize: 20,
            target: target,
            action: action
        )
    }

    static func makeCloseButton(target: Any?, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        let symbol = UIImage(
            systemName: "xmark",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        )
        button.setImage(symbol, for: .normal)
        button.tintColor = .secondaryLabel
        button.backgroundColor = .tertiarySystemFill
        button.layer.cornerRadius = 22
        button.layer.cornerCurve = .continuous
        button.accessibilityLabel = Bundle.localizedString(forKey: "Close")
        button.addTarget(target, action: action, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 44),
            button.heightAnchor.constraint(equalToConstant: 44),
        ])
        return button
    }

    // MARK: - Changelog

    /// The changelog as plain text in the headline face, matching
    /// ReleaseNotesKit's `Text(releaseNotes).font(.headline)`. No per-entry
    /// icon: the body aligns with the header's leading edge.
    static func makeChangelogText(
        items: [String],
        style: SheetStyle,
        compact: Bool = false
    ) -> UILabel {
        let preferredSize = style.fontSize ?? 15
        let isEmpty = items.isEmpty
        let text = isEmpty
            ? Bundle.localizedString(forKey: "Changelog is empty")
            : items.map { "- \($0)" }.joined(separator: "\n")

        let label = makeLabel(
            text,
            size: compact ? preferredSize : preferredSize + 2,
            weight: compact ? .regular : .semibold,
            style: style
        )
        if isEmpty { label.textColor = .secondaryLabel }
        label.setContentHuggingPriority(.required, for: .vertical)
        return label
    }

    // MARK: - Release cards

    /// One Release in Release History. The version header carries the install
    /// action as a trailing icon so a long history is not a wall of buttons.
    static func makeReleaseCard(
        _ row: ReleaseRowPresentation,
        style: SheetStyle,
        installTitle: String,
        installedTitle: String,
        installTarget: Any?,
        installAction: Selector?,
        tag: Int
    ) -> UIView {
        let card = makeCard(cornerRadius: 16)
        card.setContentHuggingPriority(.required, for: .vertical)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.setContentHuggingPriority(.required, for: .vertical)
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
        ])

        let preferredSize = style.fontSize ?? 15

        let header = UIStackView()
        header.axis = .horizontal
        header.alignment = .center
        header.spacing = 12

        let labels = UIStackView()
        labels.axis = .vertical
        labels.spacing = 2

        let version = makeLabel(
            "\(row.version) (\(row.build))",
            size: preferredSize + 1,
            weight: .semibold,
            style: style
        )
        version.accessibilityLabel = "\(row.version), build \(row.build)"
        labels.addArrangedSubview(version)

        if let dateText = row.dateText {
            let date = makeLabel(dateText, size: preferredSize - 1, style: style)
            date.textColor = .secondaryLabel
            labels.addArrangedSubview(date)
        }

        labels.setContentHuggingPriority(.defaultLow, for: .horizontal)
        labels.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        header.addArrangedSubview(labels)

        if row.isInstalled {
            let installed = UIImageView(image: UIImage(
                systemName: "checkmark.circle.fill",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 20, weight: .regular)
            ))
            installed.tintColor = .secondaryLabel
            installed.contentMode = .center
            installed.isAccessibilityElement = true
            installed.accessibilityLabel = installedTitle
            installed.setContentHuggingPriority(.required, for: .horizontal)
            installed.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                installed.widthAnchor.constraint(equalToConstant: 44),
                installed.heightAnchor.constraint(equalToConstant: 44),
            ])
            header.addArrangedSubview(installed)
        } else if let action = installAction {
            let install = makeSymbolButton(
                systemName: "arrow.down.circle",
                accessibilityLabel: "\(installTitle) \(row.version) (\(row.build))",
                tintColor: tintColor(for: style),
                pointSize: 20,
                target: installTarget,
                action: action
            )
            install.tag = tag
            header.addArrangedSubview(install)
        }

        stack.addArrangedSubview(header)
        stack.addArrangedSubview(makeChangelogText(
            items: row.notes,
            style: style,
            compact: true
        ))
        return card
    }

    // MARK: - Buttons

    /// The full-width filled action, matching ReleaseNotesKit's button: 55pt
    /// tall with a 10pt corner radius.
    static func makeFilledButton(title: String, tintColor: UIColor) -> UIButton {
        let button = UIButton(type: .system)
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.baseBackgroundColor = tintColor
        configuration.baseForegroundColor = .white
        configuration.cornerStyle = .fixed
        configuration.background.cornerRadius = 10
        configuration.contentInsets = NSDirectionalEdgeInsets(
            top: 16, leading: 10, bottom: 16, trailing: 10
        )
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFontMetrics.default.scaledFont(
                for: .systemFont(ofSize: 17, weight: .bold)
            )
            return outgoing
        }
        button.configuration = configuration
        button.accessibilityLabel = title
        button.translatesAutoresizingMaskIntoConstraints = false
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 55).isActive = true
        return button
    }

    /// A centered text action, used for Later below the filled button.
    static func makeTextButton(title: String, tintColor: UIColor) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(tintColor, for: .normal)
        button.titleLabel?.font = UIFontMetrics.default.scaledFont(
            for: .systemFont(ofSize: 17, weight: .semibold)
        )
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.accessibilityLabel = title
        button.translatesAutoresizingMaskIntoConstraints = false
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        return button
    }

    /// A square icon-only action. The 44pt frame keeps the hit target.
    static func makeSymbolButton(
        systemName: String,
        accessibilityLabel: String,
        tintColor: UIColor,
        pointSize: CGFloat = 20,
        weight: UIImage.SymbolWeight = .regular,
        target: Any?,
        action: Selector
    ) -> UIButton {
        let button = UIButton(type: .system)
        let symbol = UIImage(
            systemName: systemName,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        )
        button.setImage(symbol, for: .normal)
        button.tintColor = tintColor
        button.accessibilityLabel = accessibilityLabel
        button.addTarget(target, action: action, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 44),
            button.heightAnchor.constraint(equalToConstant: 44),
        ])
        return button
    }

    // MARK: - Layout

    /// Builds the scrollable body and the bottom-pinned actions. Every edge
    /// uses ReleaseNotesKit's 16pt `.padding()`. The metadata and changelog
    /// share the scroll view; a tall version string cannot overlap the actions
    /// and a long changelog cannot push them off screen.
    static func makeSheetLayout(in view: UIView, spacing: CGFloat) -> SheetLayout {
        let actionContainer = UIView()
        actionContainer.backgroundColor = sheetBackgroundColor
        actionContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(actionContainer)

        let actions = UIStackView()
        actions.axis = .vertical
        actions.spacing = 8
        actions.translatesAutoresizingMaskIntoConstraints = false
        actionContainer.addSubview(actions)

        let scrollView = UIScrollView()
        scrollView.backgroundColor = sheetBackgroundColor
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        let content = UIStackView()
        content.axis = .vertical
        content.spacing = spacing
        content.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(content)

        NSLayoutConstraint.activate([
            actionContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: sheetInset),
            actionContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -sheetInset),
            actionContainer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -sheetInset),

            actions.topAnchor.constraint(equalTo: actionContainer.topAnchor),
            actions.leadingAnchor.constraint(equalTo: actionContainer.leadingAnchor),
            actions.trailingAnchor.constraint(equalTo: actionContainer.trailingAnchor),
            actions.bottomAnchor.constraint(equalTo: actionContainer.bottomAnchor),

            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: sheetInset),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: actionContainer.topAnchor, constant: -sheetInset),

            content.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: sheetInset),
            content.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -sheetInset),
            content.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            content.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -sheetInset),
            content.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -2 * sheetInset),
        ])

        return SheetLayout(content: content, actions: actions)
    }

    /// A scrollable stack with no fixed footer, used by Release History under
    /// its navigation bar.
    static func makeScrollableStack(in view: UIView, spacing: CGFloat) -> UIStackView {
        let scrollView = UIScrollView()
        scrollView.backgroundColor = sheetBackgroundColor
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: sheetInset),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -sheetInset),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: sheetInset),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -sheetInset),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -2 * sheetInset),
        ])
        return stack
    }

    // MARK: - Presentation

    /// Applies the configured presentation mode, detents, tint and grabber,
    /// then presents the sheet. ReleaseNotesKit presents a full-height page
    /// sheet, so the large detent is selected when it is available.
    @discardableResult
    static func presentSheet(style: SheetStyle, root: UIViewController) -> UINavigationController {
        let navigationController = UINavigationController(rootViewController: root)
        navigationController.navigationBar.prefersLargeTitles = true

        switch style.presentation {
        case .fullScreen:
            navigationController.modalPresentationStyle = .fullScreen
        case .sheet:
            navigationController.modalPresentationStyle = .pageSheet
            if let sheet = navigationController.sheetPresentationController {
                var detents: [UISheetPresentationController.Detent] = []
                if style.detents.contains(.medium) { detents.append(.medium()) }
                if style.detents.contains(.large) { detents.append(.large()) }
                sheet.detents = detents.isEmpty ? [.medium()] : detents
                if style.detents.contains(.large) {
                    sheet.selectedDetentIdentifier = .large
                } else {
                    sheet.selectedDetentIdentifier = .medium
                }
                sheet.prefersGrabberVisible = true
                sheet.prefersEdgeAttachedInCompactHeight = true
            }
        }

        navigationController.view.tintColor = tintColor(for: style)

        WindowHandler.shared.present(viewController: navigationController)
        return navigationController
    }

    // MARK: - Helpers

    private static func makeDivider() -> UIView {
        let divider = UIView()
        divider.backgroundColor = .separator
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.heightAnchor.constraint(equalToConstant: 1.0 / UIScreen.main.scale).isActive = true
        return divider
    }

    private static func makeCard(cornerRadius: CGFloat) -> UIView {
        let card = UIView()
        card.backgroundColor = .secondarySystemBackground
        card.layer.cornerRadius = cornerRadius
        card.layer.cornerCurve = .continuous
        return card
    }
}

extension UIColor {
    convenience init?(zealotHex: String) {
        var hex = zealotHex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hex.hasPrefix("#") { hex.removeFirst() }
        guard hex.count == 6, let value = Int(hex, radix: 16) else { return nil }

        self.init(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }
}
