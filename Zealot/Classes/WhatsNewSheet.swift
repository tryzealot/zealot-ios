//
//  WhatsNewSheet.swift
//  Zealot
//

import UIKit

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

/// Presents the What's New Showcase inside a native iOS 15 sheet. The decision
/// and all its data come from the UIKit-free `WhatsNewPresentation`.
@available(iOS 15.0, *)
extension Zealot {
    func presentWhatsNewSheet(_ presentation: WhatsNewPresentation) {
        let controller = WhatsNewSheetViewController(presentation: presentation) {
            WindowHandler.shared.dismiss()
        }
        SheetUIHelpers.presentSheet(style: presentation.style, root: controller)
    }
}

@available(iOS 15.0, *)
final class WhatsNewSheetViewController: UIViewController {
    private let presentation: WhatsNewPresentation
    private let dismissAction: () -> Void

    init(presentation: WhatsNewPresentation, dismissAction: @escaping () -> Void) {
        self.presentation = presentation
        self.dismissAction = dismissAction
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = SheetUIHelpers.sheetBackgroundColor

        let style = presentation.style
        let tint = SheetUIHelpers.tintColor(for: style)
        let layout = SheetUIHelpers.makeSheetLayout(in: view, spacing: 16)

        if let newest = presentation.releases.first {
            let header = sheetHeader(
                title: Bundle.localizedString(forKey: "What's New"),
                release: newest,
                versionFormat: Bundle.localizedString(forKey: "Version %@ (%@)"),
                releasedOnFormat: Bundle.localizedString(forKey: "Released on %@"),
                dateFormat: style.resolvedDateFormat
            )
            let trailingButtons: [UIButton] = style.presentation == .fullScreen
                ? [SheetUIHelpers.makeCloseButton(
                    target: self,
                    action: #selector(doneTapped)
                )]
                : []
            layout.content.addArrangedSubview(SheetUIHelpers.makeHeader(
                header,
                style: style,
                trailingButtons: trailingButtons
            ))
        }

        layout.content.addArrangedSubview(SheetUIHelpers.makeChangelogText(
            items: presentation.changelogItems,
            style: style
        ))

        let done = SheetUIHelpers.makeFilledButton(
            title: Bundle.localizedString(forKey: "Continue"),
            tintColor: tint
        )
        done.addTarget(self, action: #selector(doneTapped), for: .touchUpInside)
        layout.actions.addArrangedSubview(done)
    }

    @objc private func doneTapped() {
        dismissAction()
    }
}
