//
//  UIAlertController+Extensions.swift
//  Zealot
//
//  Created by icyleaf on 2020/1/8.
//

import UIKit

extension UIAlertController {
    @objc public func addTextView(text: String) {
        var changelog = text
        if text.isEmpty {
            changelog = Bundle.localizedString(forKey: "Changelog is empty")
        }

        let textViewer = TextViewController(text: changelog)
        set(vc: textViewer)
    }
    
    @objc func setMaxHeight(_ height: CGFloat) {
        guard let view = view else { return }
        
        let height = NSLayoutConstraint(item: view,
                                        attribute: .height,
                                        relatedBy: .lessThanOrEqual,
                                        toItem: nil,
                                        attribute: .notAnAttribute,
                                        multiplier: 1,
                                        constant: height)
        view.addConstraint(height)
    }
    
    func set(vc: UIViewController?, width: CGFloat? = nil, height: CGFloat? = nil) {
        guard let vc = vc else { return }
        setValue(vc, forKey: "contentViewController")
        if let height = height {
            vc.preferredContentSize.height = height
            preferredContentSize.height = height
        }
    }
}

@objcMembers
final class TextViewController: UIViewController {
    fileprivate lazy var textView: UITextView = {
        $0.isEditable = false
        $0.isSelectable = true
        $0.backgroundColor = nil
        $0.font = UIFont.systemFont(ofSize: 15)
        return $0
    }(UITextView())
    
    init(text: String) {
        super.init(nibName: nil, bundle: nil)
        
        textView.text = text
        textView.textContainerInset = UIEdgeInsets(top: 0, left: 16, bottom: 16, right: 16)
        textView.flashScrollIndicators()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func loadView() {
        view = textView
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        if UIDevice.current.userInterfaceIdiom == .pad {
            preferredContentSize.width = UIScreen.main.bounds.width * 0.618
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        textView.scrollRangeToVisible(NSMakeRange(0, 1))
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        preferredContentSize.height = textView.contentSize.height
    }
}

class WindowHandler: NSObject {
    static let shared = WindowHandler()
    var window: UIWindow?
    /// The window that was key before the alert was shown; it becomes key again on dismiss.
    weak var mainWindow: UIWindow?

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc func present(viewController: UIViewController) {
        guard window == nil, let currentWindow = currentMainWindow() else {
            return
        }
        mainWindow = currentWindow

        let aWindow: UIWindow
        if #available(iOS 13.0, *), let windowScene = currentWindow.windowScene {
            // In a scene-based app a window without a scene is never displayed.
            aWindow = UIWindow(windowScene: windowScene)
        } else {
            aWindow = UIWindow(frame: UIScreen.main.bounds)
        }
        aWindow.backgroundColor = UIColor.clear
        aWindow.rootViewController = UIViewController()
        self.window = aWindow

        if #available(iOS 13.0, *) {
            // A swipe-down dismissal bypasses the Done / Next time actions.
            viewController.presentationController?.delegate = self
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )

        window?.windowLevel = UIWindow.Level.alert
        window?.makeKeyAndVisible()
        window?.rootViewController?.present(viewController, animated: true, completion: nil)
    }

    @objc func dismiss() {
        // Repeated calls, or a call without a presented alert, must not re-key any window.
        guard let alertWindow = window else {
            return
        }

        NotificationCenter.default.removeObserver(
            self,
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        alertWindow.isHidden = true
        window = nil
        // The alert window lives in the main window's scene, so re-keying the main window
        // does not move focus to another scene. Skip it if that window is gone or hidden.
        if let mainWindow = mainWindow, !mainWindow.isHidden {
            mainWindow.makeKeyAndVisible()
        }
        mainWindow = nil
    }

    @objc private func applicationDidEnterBackground() {
        dismiss()
    }
}

@available(iOS 13.0, *)
extension WindowHandler: UIAdaptivePresentationControllerDelegate {
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        dismiss()
    }
}

private extension WindowHandler {
    /// The window the alert is shown on top of: on iOS 13+ the key window of the foreground active scene,
    /// otherwise the first application window.
    ///
    /// The fallback covers a window that is not attached to any `UIWindowScene`, e.g. an app without
    /// `UIApplicationSceneManifest` on an iOS version that does not wrap it in an implicit scene.
    func currentMainWindow() -> UIWindow? {
        if #available(iOS 13.0, *) {
            let windowScenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let activeScene = windowScenes.first { $0.activationState == .foregroundActive } ?? windowScenes.first
            if let window = activeScene?.windows.first(where: { $0.isKeyWindow }) ?? activeScene?.windows.first {
                return window
            }
        }
        return UIApplication.shared.windows.first
    }
}
