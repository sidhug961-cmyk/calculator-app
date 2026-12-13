import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    private var privacyOverlay: UIVisualEffectView?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        let win = UIWindow(frame: UIScreen.main.bounds)
        win.backgroundColor = UIColor(red: 11/255, green: 20/255, blue: 26/255, alpha: 1)
        win.rootViewController = CalculatorViewController()
        win.makeKeyAndVisible()
        self.window = win
        return true
    }

    // Blur screen in iOS App Switcher so chats are never visible in Recents
    func applicationWillResignActive(_ application: UIApplication) {
        guard let win = window, privacyOverlay == nil else { return }
        let blur = UIVisualEffectView(effect: UIBlurEffect(style: .dark))
        blur.frame = win.bounds
        blur.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        win.addSubview(blur)
        privacyOverlay = blur
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        privacyOverlay?.removeFromSuperview()
        privacyOverlay = nil
    }
}
