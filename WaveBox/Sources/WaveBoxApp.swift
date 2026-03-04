import UIKit
import AVFoundation
import os

// MARK: - UIKit App 入口
@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        AppLogger.debug("didFinishLaunchingWithOptions", category: AppLogger.app)

        // 在应用启动时立即配置音频会话 - 这是后台播放的关键！
        setupAudioSession()
        // 确保 AudioPlayerService 单例被初始化
        _ = AudioPlayerService.shared
        // 预热触觉反馈引擎，避免首次使用时卡顿
        HapticFeedback.prepareAll()
        // 触发网络权限请求
        triggerNetworkPermission()
        return true
    }

    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            // 设置为 playback 类别，支持后台播放
            try session.setCategory(.playback, mode: .default, options: [.allowAirPlay])
            // 立即激活音频会话
            try session.setActive(true)
            AppLogger.debug("Audio session configured for background playback", category: AppLogger.app)
        } catch {
            AppLogger.error("Failed to setup audio session: \(error)", category: AppLogger.app)
        }
    }

    private func triggerNetworkPermission() {
        Task {
            let url = URL(string: "https://www.apple.com")!
            _ = try? await URLSession.shared.data(from: url)
        }
    }

    // MARK: - Scene 配置 (使用 Info.plist 中的配置)
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        AppLogger.debug("configurationForConnecting scene session", category: AppLogger.app)
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    // MARK: - 支持横屏方向（引导页期间仅支持竖屏）
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        // 引导页期间锁定竖屏
        let hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        if !hasCompletedOnboarding {
            return .portrait
        }
        return [.portrait, .landscapeLeft, .landscapeRight]
    }
}
