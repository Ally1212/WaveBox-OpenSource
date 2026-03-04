import AppIntents
import WidgetKit

// MARK: - Toggle Favorite Intent
/// 将当前电台加入/移出收藏
struct ToggleFavoriteIntent: AppIntent {
    static var title: LocalizedStringResource = "切换收藏"
    static var description = IntentDescription("将当前电台加入/移出收藏")

    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        let defaults = SharedUserDefaults.shared

        guard let station = defaults.currentStation else {
            return .result()
        }

        // 切换收藏状态
        defaults.toggleFavorite(station)
        defaults.synchronize()

        // 发送通知给主 App 同步
        notifyMainApp(action: "syncFavorites")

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
