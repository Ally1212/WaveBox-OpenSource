import AppIntents
import WidgetKit

// MARK: - Previous Station Intent
/// 切换到上一个电台
struct PreviousStationIntent: AppIntent {
    static var title: LocalizedStringResource = "上一个电台"
    static var description = IntentDescription("切换到上一个电台")

    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        let defaults = SharedUserDefaults.shared

        // 设置待处理的操作
        defaults.pendingAction = "previousStation"
        defaults.synchronize()

        // 发送 Darwin Notification
        notifyMainApp(action: "previousStation")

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
