import UIKit
import WebKit
import CryptoKit

final class CalculatorViewController: UIViewController, WKUIDelegate, WKNavigationDelegate {
    private var webView: WKWebView!
    private var secureField: UITextField?

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 11/255, green: 20/255, blue: 26/255, alpha: 1)

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.javaScriptCanOpenWindowsAutomatically = false

        // Inject permanent 6-digit Friend Code derived from iOS IDFV before page scripts run
        let code = Self.permanentDeviceCode()
        let bridgeScript = WKUserScript(
            source: "window.__IOS_DEVICE_CODE__ = '\(code)';",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        config.userContentController.addUserScript(bridgeScript)

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.uiDelegate = self
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 11/255, green: 20/255, blue: 26/255, alpha: 1)
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.translatesAutoresizingMaskIntoConstraints = false

        // Attach inside iOS secure text container so screenshots & screen recordings appear blank
        let container = makeScreenshotProtectedContainer()
        container.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: container.topAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor)
        ])

        // Also lock immediately if iOS detects a screenshot attempt
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenshotAttempt),
            name: UIApplication.userDidTakeScreenshotNotification,
            object: nil
        )

        loadBundledApp()
    }

    private func makeScreenshotProtectedContainer() -> UIView {
        let tf = UITextField()
        tf.isSecureTextEntry = true
        tf.isUserInteractionEnabled = true
        tf.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tf)
        NSLayoutConstraint.activate([
            tf.topAnchor.constraint(equalTo: view.topAnchor),
            tf.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tf.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tf.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        self.secureField = tf
        if let secureCanvas = tf.subviews.first {
            secureCanvas.isUserInteractionEnabled = true
            return secureCanvas
        }
        return view
    }

    private func loadBundledApp() {
        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "www") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
    }

    // Native iOS Shake-to-Lock
    override func becomeFirstResponder() -> Bool { true }
    override var canBecomeFirstResponder: Bool { true }

    override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake {
            triggerNativeLock(reason: "shake")
        }
    }

    @objc private func handleScreenshotAttempt() {
        triggerNativeLock(reason: "screenshot")
    }

    private func triggerNativeLock(reason: String) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
        webView?.evaluateJavaScript("window.onNativeLock && window.onNativeLock('\(reason)');", completionHandler: nil)
    }

    // Grant Camera & Microphone for WebRTC calls and Front-Camera AI Shield (iOS 15+)
    @available(iOS 15.0, *)
    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        decisionHandler(.grant)
    }

    private static func permanentDeviceCode() -> String {
        let seed = UIDevice.current.identifierForVendor?.uuidString ?? "sinner-ios-fallback"
        let digest = SHA256.hash(data: Data(seed.utf8))
        let bytes = Array(digest)
        let num = (UInt32(bytes[0]) << 16 | UInt32(bytes[1]) << 8 | UInt32(bytes[2])) % 900_000 + 100_000
        let s = String(num)
        return "\(s.prefix(3))-\(s.suffix(3))"
    }
}
