import AppIntents
import WidgetKit

// MARK: - Next Station Intent
/// 切换到下一个电台
struct NextStationIntent: AppIntent {
    static var title: LocalizedStringResource = "下一个电台"
    static var description = IntentDescription("切换到下一个电台")

    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        let defaults = SharedUserDefaults.shared

        // 设置待处理的操作
        defaults.pendingAction = "nextStation"
        defaults.synchronize()

        // 发送 Darwin Notification
        notifyMainApp(action: "nextStation")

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
