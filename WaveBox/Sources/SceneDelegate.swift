import UIKit
import SwiftUI
import os

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    // 共享的 AppState 实例
    private let appState = AppState()

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        AppLogger.debug("scene willConnectTo called", category: AppLogger.scene)

        guard let windowScene = scene as? UIWindowScene else {
            AppLogger.error("scene is not UIWindowScene", category: AppLogger.scene)
            return
        }

        AppLogger.debug("WindowScene initial orientation: \(windowScene.interfaceOrientation.rawValue)", category: AppLogger.scene)
        AppLogger.debug("WindowScene coordinateSpace: \(windowScene.coordinateSpace.bounds)", category: AppLogger.scene)

        // 创建 window
        let window = UIWindow(windowScene: windowScene)

        // 创建 SwiftUI 视图
        let contentView = ContentView()
            .environmentObject(appState)
            .preferredColorScheme(.dark)

        // 使用原生的 HostingController
        let hostingController = NativeHostingController(rootView: contentView)

        window.rootViewController = hostingController
        window.makeKeyAndVisible()
        self.window = window

        AppLogger.debug("Window setup complete", category: AppLogger.scene)
        AppLogger.debug("Window frame: \(window.frame)", category: AppLogger.scene)
        AppLogger.debug("Supported orientations mask: \(hostingController.supportedInterfaceOrientations.rawValue)", category: AppLogger.scene)

        // 处理 Widget 启动时的待处理操作
        handleWidgetLaunch(connectionOptions: connectionOptions)
    }

    // MARK: - Widget Launch Handling

    /// 处理从 Widget 启动时的 URL
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url else { return }
        handleWidgetURL(url)
    }

    private func handleWidgetLaunch(connectionOptions: UIScene.ConnectionOptions) {
        // 检查是否有 URL 启动
        if let urlContext = connectionOptions.urlContexts.first {
            handleWidgetURL(urlContext.url)
        }

        // 处理待处理的 Widget 操作
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.appState.processPendingWidgetAction()
        }
    }

    // App 回到前台时处理 Widget 操作
    func sceneDidBecomeActive(_ scene: UIScene) {
        AppLogger.debug("sceneDidBecomeActive - checking pending widget action", category: AppLogger.scene)
        // 处理待处理的 Widget 操作
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.appState.processPendingWidgetAction()
        }
    }

    private func handleWidgetURL(_ url: URL) {
        AppLogger.debug("Handling Widget URL: \(url)", category: AppLogger.scene)

        guard url.scheme == "wavebox" else { return }

        switch url.host {
        case "play":
            // 开始播放当前电台
            if !appState.isPlaying {
                appState.togglePlayback()
            }
        case "open":
            // 只是打开 App，不做额外操作
            break
        default:
            break
        }
    }

    // 响应设备方向变化 - 这个方法在方向变化时被调用
    func windowScene(_ windowScene: UIWindowScene, didUpdate previousCoordinateSpace: UICoordinateSpace, interfaceOrientation previousInterfaceOrientation: UIInterfaceOrientation, traitCollection previousTraitCollection: UITraitCollection) {
        let currentOrientation = windowScene.interfaceOrientation
        let isLandscape = currentOrientation.isLandscape

        AppLogger.debug("windowScene didUpdate", category: AppLogger.scene)
        AppLogger.debug("  previous orientation: \(previousInterfaceOrientation.rawValue)", category: AppLogger.scene)
        AppLogger.debug("  current orientation: \(currentOrientation.rawValue) (isLandscape: \(isLandscape))", category: AppLogger.scene)
        AppLogger.debug("  coordinateSpace: \(windowScene.coordinateSpace.bounds)", category: AppLogger.scene)

        // 强制更新 window frame
        if let window = self.window {
            AppLogger.debug("  window frame: \(window.frame)", category: AppLogger.scene)
        }
    }
}

// MARK: - 原生 HostingController
class NativeHostingController<Content: View>: UIHostingController<Content> {
    
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .all
    }
    
    override var shouldAutorotate: Bool {
        return true
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        
        // 启用设备方向通知
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
    }
    
    deinit {
        UIDevice.current.endGeneratingDeviceOrientationNotifications()
    }
}
