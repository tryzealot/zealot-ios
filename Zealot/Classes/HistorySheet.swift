//
//  HistorySheet.swift
//  Zealot
//

import UIKit

#if SWIFT_PACKAGE
import ZealotPresentation
#endif

@available(iOS 15.0, *)
final class HistoryViewController: UIViewController {
    private let client: Client
    private let current: AppVersion
    private let style: SheetStyle
    private let installAction: (Release, Channel, ((Bool) -> Void)?) -> Void
    private let dismissAction: () -> Void
    private var channel: Channel?
    private var groups: [ReleaseGroup] = []
    private var installTargets: [Int: Release] = [:]
    private var currentPage = 1
    private var isLoading = false
    private var hasMore = false
    private var errorMessage: String?
    private var stack: UIStackView!

    private var preferredSize: Double { style.fontSize ?? 15 }

    init(
        client: Client,
        current: AppVersion,
        installAction: @escaping (Release, Channel, ((Bool) -> Void)?) -> Void,
        dismissAction: @escaping () -> Void = { WindowHandler.shared.dismiss() },
        style: SheetStyle = .default
    ) {
        self.client = client
        self.current = current
        self.style = style
        self.installAction = installAction
        self.dismissAction = dismissAction
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The root sheet hides the navigation bar for its custom header; the
        // history page keeps the native back button.
        navigationController?.setNavigationBarHidden(false, animated: animated)
        navigationController?.navigationBar.prefersLargeTitles = true
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = SheetUIHelpers.sheetBackgroundColor
        title = Bundle.localizedString(forKey: "Release History")
        navigationItem.largeTitleDisplayMode = .always

        let refresh = UIBarButtonItem(
            barButtonSystemItem: .refresh,
            target: self,
            action: #selector(refreshTapped)
        )
        refresh.accessibilityLabel = Bundle.localizedString(forKey: "Refresh")
        let close = UIBarButtonItem(
            image: UIImage(
                systemName: "xmark",
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
            ),
            style: .plain,
            target: self,
            action: #selector(closeTapped)
        )
        close.accessibilityLabel = Bundle.localizedString(forKey: "Close")
        navigationItem.rightBarButtonItems = [close, refresh]

        stack = SheetUIHelpers.makeScrollableStack(in: view, spacing: 16)

        load(page: 1)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Detent.identifier is iOS 16+; the configured style tells us whether a
        // medium detent exists to return to when leaving the history page.
        guard isMovingFromParent,
              let sheet = navigationController?.sheetPresentationController else { return }
        sheet.selectedDetentIdentifier = style.detents.contains(.large) ? .large : .medium
    }

    private func load(page: Int) {
        guard !isLoading else { return }
        isLoading = true
        currentPage = page
        errorMessage = nil
        render()

        client.fetchHistory(page: page, perPage: 100) { [weak self] result in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.isLoading = false
                switch result {
                case .success(let fetchedChannel):
                    self.channel = fetchedChannel
                    let releases = fetchedChannel.releases
                    self.hasMore = releases.count == 100
                    self.groups = page == 1
                        ? groupReleases(releases)
                        : mergeHistory(self.groups, with: releases)
                case .failure:
                    self.errorMessage = Bundle.localizedString(forKey: "Failed to load release history")
                }
                self.render()
            }
        }
    }

    private func render() {
        let releases = groups.flatMap { $0.releases }
        let presentation = historyPresentation(
            releases: releases,
            isLoading: isLoading,
            errorMessage: errorMessage
        )

        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        installTargets.removeAll()

        switch presentation {
        case .loading:
            stack.addArrangedSubview(makeMessage(Bundle.localizedString(forKey: "Loading release history")))
        case .empty:
            stack.addArrangedSubview(makeMessage(Bundle.localizedString(forKey: "No releases to show")))
        case .failed(let message):
            stack.addArrangedSubview(makeMessage(message))
            let retry = makeButton(title: Bundle.localizedString(forKey: "Retry"))
            retry.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)
            stack.addArrangedSubview(retry)
        case .loaded(let loadedGroups):
            for group in loadedGroups {
                for release in group.releases {
                    installTargets[release.id] = release
                    let card = SheetUIHelpers.makeReleaseCard(
                        releaseRow(
                            for: release,
                            current: current,
                            dateFormat: style.resolvedDateFormat
                        ),
                        style: style,
                        installTitle: Bundle.localizedString(forKey: "Install"),
                        installedTitle: Bundle.localizedString(forKey: "Installed"),
                        installTarget: self,
                        installAction: #selector(installTapped(_:)),
                        tag: release.id
                    )
                    stack.addArrangedSubview(card)
                }
            }

            if isLoading {
                stack.addArrangedSubview(makeMessage(Bundle.localizedString(forKey: "Loading release history")))
            } else if hasMore {
                let more = makeButton(title: Bundle.localizedString(forKey: "Load more"))
                more.addTarget(self, action: #selector(loadMoreTapped), for: .touchUpInside)
                stack.addArrangedSubview(more)
            }
        }
    }

    private func makeLabel(
        _ text: String,
        size: Double? = nil,
        weight: UIFont.Weight = .regular
    ) -> UILabel {
        SheetUIHelpers.makeLabel(text, size: size ?? preferredSize, weight: weight, style: style)
    }

    private func makeMessage(_ text: String) -> UILabel {
        let label = makeLabel(text)
        label.textColor = .secondaryLabel
        return label
    }

    private func makeButton(title: String) -> UIButton {
        SheetUIHelpers.makeFilledButton(
            title: title,
            tintColor: SheetUIHelpers.tintColor(for: style)
        )
    }

    @objc private func refreshTapped() {
        load(page: 1)
    }

    @objc private func closeTapped() {
        dismissAction()
    }

    @objc private func retryTapped() {
        load(page: currentPage)
    }

    @objc private func loadMoreTapped() {
        load(page: currentPage + 1)
    }

    @objc private func installTapped(_ sender: UIButton) {
        guard let release = installTargets[sender.tag], let channel = channel else { return }

        switch historicalInstallDecision(for: release, current: current, availableReleaseIds: nil) {
        case .install:
            beginInstall(release: release, channel: channel)
        case .warnThenInstall:
            warnAndInstall(release: release, channel: channel)
        case .unavailable:
            showRetentionMessage()
        }
    }

    private func beginInstall(release: Release, channel: Channel) {
        installAction(release, channel) { [weak self] opened in
            guard let self = self, !opened else { return }
            DispatchQueue.main.async {
                self.showRetentionMessage()
            }
        }
    }

    private func warnAndInstall(release: Release, channel: Channel) {
        let alert = UIAlertController(
            title: Bundle.localizedString(forKey: "Install"),
            message: Bundle.localizedString(forKey: "Older build warning"),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(
            title: Bundle.localizedString(forKey: "Cancel"),
            style: .cancel
        ))
        alert.addAction(UIAlertAction(
            title: Bundle.localizedString(forKey: "Install anyway"),
            style: .default
        ) { [weak self] _ in
            self?.beginInstall(release: release, channel: channel)
        })
        present(alert, animated: true)
    }

    private func showRetentionMessage() {
        let alert = UIAlertController(
            title: Bundle.localizedString(forKey: "Install"),
            message: Bundle.localizedString(forKey: "Build no longer available"),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(
            title: Bundle.localizedString(forKey: "OK"),
            style: .default
        ))
        present(alert, animated: true)
    }
}
