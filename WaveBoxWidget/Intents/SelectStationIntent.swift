import AppIntents
import WidgetKit

// MARK: - Select Station Intent
/// 选择并播放指定电台
struct SelectStationIntent: AppIntent {
    static var title: LocalizedStringResource = "选择电台"
    static var description = IntentDescription("选择并播放指定电台")

    @Parameter(title: "电台 ID")
    var stationId: String

    static var openAppWhenRun: Bool = true

    init() {
        self.stationId = ""
    }

    init(stationId: String) {
        self.stationId = stationId
    }

    func perform() async throws -> some IntentResult {
        let defaults = SharedUserDefaults.shared

        // 保存选中的电台 ID
        defaults.pendingStationId = stationId
        defaults.pendingAction = "selectStation"
        defaults.synchronize()

        // 发送 Darwin Notification
        notifyMainApp(action: "selectStation")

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
