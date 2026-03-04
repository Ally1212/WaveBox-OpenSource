import AppIntents
import WidgetKit

// MARK: - Play/Pause Intent
/// 切换播放/暂停状态
struct PlayPauseIntent: AppIntent {
    static var title: LocalizedStringResource = "播放/暂停"
    static var description = IntentDescription("切换当前电台的播放状态")

    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        let defaults = SharedUserDefaults.shared

        // 先切换本地状态（让 Widget 立即响应）
        let currentState = defaults.isPlaying
        defaults.isPlaying = !currentState

        // 设置待处理的操作
        defaults.pendingAction = "togglePlayback"
        defaults.synchronize()

        // 发送 Darwin Notification
        notifyMainApp(action: "togglePlayback")

        // 刷新 Widget
        WidgetCenter.shared.reloadAllTimelines()

        return .result()
    }

    private func notifyMainApp(action: String) {
        let notificationName = CFNotificationName("app.wavebox.radio.widget.\(action)" as CFString)
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            notificationName,
            nil,
            nil,
            true
        )
    }
}
