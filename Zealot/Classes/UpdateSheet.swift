//
//  UpdateSheet.swift
//  Zealot
//

import UIKit

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

@available(iOS 15.0, *)
final class UpdateSheetViewController: UIViewController {
    private let presentation: PromptPresentation
    private let installAction: (Release) -> Void
    private let dismissAction: () -> Void
    private let viewHistoryAction: () -> Void

    init(
        presentation: PromptPresentation,
        installAction: @escaping (Release) -> Void,
        dismissAction: @escaping () -> Void,
        viewHistoryAction: @escaping () -> Void
    ) {
        self.presentation = presentation
        self.installAction = installAction
        self.dismissAction = dismissAction
        self.viewHistoryAction = viewHistoryAction
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The root page draws its own header, so the navigation bar stays out
        // of the way. The history page restores it for its back button.
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        // System colours keep the sheet readable in both appearances; no
        // interface-style override is exposed by the SDK.
        view.backgroundColor = SheetUIHelpers.sheetBackgroundColor

        let style = presentation.style
        let tint = SheetUIHelpers.tintColor(for: style)

        let header = sheetHeader(
            title: Bundle.localizedString(forKey: presentation.titleKey),
            release: presentation.latest,
            versionFormat: Bundle.localizedString(forKey: "Version %@ (%@)"),
            releasedOnFormat: Bundle.localizedString(forKey: "Released on %@"),
            dateFormat: style.resolvedDateFormat
        )

        var trailingButtons: [UIButton] = []
        if presentation.actions.contains(.viewHistory) {
            trailingButtons.append(SheetUIHelpers.makeHistoryButton(
                tintColor: tint,
                target: self,
                action: #selector(viewHistoryTapped)
            ))
        }
        if style.presentation == .fullScreen {
            trailingButtons.append(SheetUIHelpers.makeCloseButton(
                target: self,
                action: #selector(doneTapped)
            ))
        }

        let layout = SheetUIHelpers.makeSheetLayout(in: view, spacing: 16)
        layout.content.addArrangedSubview(SheetUIHelpers.makeHeader(
            header,
            style: style,
            trailingButtons: trailingButtons
        ))
        layout.content.addArrangedSubview(SheetUIHelpers.makeChangelogText(
            items: presentation.changelogItems,
            style: style
        ))

        let update = SheetUIHelpers.makeFilledButton(
            title: Bundle.localizedString(forKey: "Update"),
            tintColor: tint
        )
        update.addTarget(self, action: #selector(updateTapped), for: .touchUpInside)
        layout.actions.addArrangedSubview(update)

        let later = SheetUIHelpers.makeTextButton(
            title: Bundle.localizedString(forKey: "Later"),
            tintColor: tint
        )
        later.addTarget(self, action: #selector(nextTimeTapped), for: .touchUpInside)
        layout.actions.addArrangedSubview(later)
    }

    @objc private func updateTapped() {
        installAction(presentation.latest)
    }

    @objc private func nextTimeTapped() {
        dismissAction()
    }

    @objc private func viewHistoryTapped() {
        viewHistoryAction()
    }

    @objc private func doneTapped() {
        dismissAction()
    }
}
