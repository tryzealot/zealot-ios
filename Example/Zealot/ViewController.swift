//
//  ViewController.swift
//  Zealot
//

#if canImport(Zealot)
import Zealot
#endif
import UIKit

final class ViewController: UIViewController {

    private let endpointField = UITextField()
    private let channelKeyField = UITextField()
    private let detentsSwitch = UISwitch()
    private let tintSwitch = UISwitch()
    private let fontSwitch = UISwitch()
    private let fullScreenSwitch = UISwitch()
    private let dateFormatField = UITextField()
    private let statusLabel = UILabel()

    private var zealot: Zealot?

    override func loadView() {
        let scrollView = UIScrollView()
        scrollView.backgroundColor = SampleColors.background
        view = scrollView

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: scrollView.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -48),
        ])

        stack.addArrangedSubview(makeTitle("Zealot SDK sample", size: 26, weight: .bold))
        stack.addArrangedSubview(makeLabel("Connect an iOS channel to preview the in-app update prompt."))
        stack.addArrangedSubview(spacer(height: 8))

        stack.addArrangedSubview(makeLabel("Server URL"))
        endpointField.text = "http://localhost:3000"
        endpointField.borderStyle = .roundedRect
        endpointField.autocapitalizationType = .none
        endpointField.keyboardType = .URL
        endpointField.accessibilityLabel = "Server URL"
        stack.addArrangedSubview(endpointField)

        stack.addArrangedSubview(makeLabel("Channel key"))
        channelKeyField.borderStyle = .roundedRect
        channelKeyField.isSecureTextEntry = true
        channelKeyField.accessibilityLabel = "Channel key"
        stack.addArrangedSubview(channelKeyField)

        stack.addArrangedSubview(makeLabel("Update prompt language"))
        let language = makeLabel("Use app language")
        language.textColor = SampleColors.secondaryLabel
        stack.addArrangedSubview(language)

        detentsSwitch.isOn = true
        stack.addArrangedSubview(makeSwitchRow("Preview larger detent", detentsSwitch))
        stack.addArrangedSubview(makeSwitchRow("Preview custom tint color", tintSwitch))
        stack.addArrangedSubview(makeSwitchRow("Preview custom font", fontSwitch))
        stack.addArrangedSubview(makeSwitchRow("Preview full screen", fullScreenSwitch))

        stack.addArrangedSubview(makeLabel("Release date format"))
        dateFormatField.text = "MMM d, yyyy"
        dateFormatField.borderStyle = .roundedRect
        dateFormatField.autocapitalizationType = .none
        dateFormatField.autocorrectionType = .no
        dateFormatField.accessibilityLabel = "Release date format"
        stack.addArrangedSubview(dateFormatField)

        let enable = makeButton(title: "Enable update prompts")
        enable.addTarget(self, action: #selector(enableTapped), for: .touchUpInside)
        stack.addArrangedSubview(enable)

        let check = makeButton(title: "Check now")
        check.addTarget(self, action: #selector(checkTapped), for: .touchUpInside)
        stack.addArrangedSubview(check)

        statusLabel.numberOfLines = 0
        stack.addArrangedSubview(statusLabel)
    }

    @objc private func enableTapped() {
        setStatus(configure() == nil
            ? "Enter both the server URL and channel key."
            : "Update prompts enabled")
    }

    @objc private func checkTapped() {
        guard configure() != nil else {
            setStatus("Enter both the server URL and channel key.")
            return
        }
        zealot?.checkVersion()
    }

    private func setStatus(_ message: String) {
        statusLabel.text = message
        UIAccessibility.post(notification: .announcement, argument: message)
    }

    @discardableResult
    private func configure() -> Zealot? {
        let endpoint = endpointField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let key = channelKeyField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !endpoint.isEmpty, !key.isEmpty else { return nil }

        view.endEditing(true)

        let configuration = SheetConfiguration(
            detents: detentsSwitch.isOn ? [.medium, .large] : [.medium],
            tintColor: tintSwitch.isOn ? .systemOrange : nil,
            font: fontSwitch.isOn ? .systemFont(ofSize: 17, weight: .medium) : nil,
            presentation: fullScreenSwitch.isOn ? .fullScreen : .sheet,
            dateFormat: dateFormatField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        let client = zealot ?? Zealot(endpoint: endpoint, channelKey: key)
        client.endpoint = endpoint
        client.setChannelKey(channelKey: key, environment: client.enviroment)
        client.sheetConfiguration = configuration
        zealot = client
        return client
    }

    private func makeTitle(_ text: String, size: Double, weight: UIFont.Weight) -> UILabel {
        let label = makeLabel(text)
        label.font = .systemFont(ofSize: CGFloat(size), weight: weight)
        return label
    }

    private func makeLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 16)
        label.textColor = SampleColors.label
        label.numberOfLines = 0
        return label
    }

    private func spacer(height: CGFloat) -> UIView {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
        return view
    }

    private func makeSwitchRow(_ title: String, _ control: UISwitch) -> UIStackView {
        let label = makeLabel(title)
        control.accessibilityLabel = title
        let row = UIStackView(arrangedSubviews: [label, control])
        row.axis = .horizontal
        row.spacing = 12
        return row
    }

    private func makeButton(title: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.accessibilityLabel = title
        if #available(iOS 15, *) {
            var configuration = UIButton.Configuration.filled()
            configuration.title = title
            button.configuration = configuration
        } else {
            button.backgroundColor = .systemBlue
            button.setTitleColor(.white, for: .normal)
            button.layer.cornerRadius = 8
        }
        button.translatesAutoresizingMaskIntoConstraints = false
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        return button
    }
}

/// Semantic colours with iOS 12 fallbacks, since the sample supports iOS 12+.
private enum SampleColors {
    static var background: UIColor {
        if #available(iOS 13, *) { return .systemBackground }
        return .white
    }

    static var label: UIColor {
        if #available(iOS 13, *) { return .label }
        return .black
    }

    static var secondaryLabel: UIColor {
        if #available(iOS 13, *) { return .secondaryLabel }
        return .darkGray
    }
}
