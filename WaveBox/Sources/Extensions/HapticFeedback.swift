import UIKit

// MARK: - Haptic Feedback Manager
/// 触觉反馈管理器 - 提供强震动反馈模拟实物按钮感
/// 使用预热的 generator 避免延迟
enum HapticFeedback {
    // MARK: - 预热的 Generators（避免每次创建新实例）
    private static let heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private static let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private static let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private static let rigidGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private static let notificationGenerator = UINotificationFeedbackGenerator()
    private static let selectionGenerator = UISelectionFeedbackGenerator()

    /// 预热所有 generators（可在 App 启动时调用）
    static func prepareAll() {
        heavyGenerator.prepare()
        mediumGenerator.prepare()
        lightGenerator.prepare()
        rigidGenerator.prepare()
        notificationGenerator.prepare()
        selectionGenerator.prepare()
    }

    /// 重击反馈 - 用于主要按钮（播放、暂停等）
    static func heavy() {
        heavyGenerator.impactOccurred()
        heavyGenerator.prepare()  // 为下次使用预热
    }

    /// 中等反馈 - 用于次要按钮
    static func medium() {
        mediumGenerator.impactOccurred()
        mediumGenerator.prepare()  // 为下次使用预热
    }

    /// 轻触反馈 - 用于轻量操作
    static func light() {
        lightGenerator.impactOccurred()
        lightGenerator.prepare()  // 为下次使用预热
    }

    /// 刚性反馈 - 用于切换操作
    static func rigid() {
        rigidGenerator.impactOccurred()
        rigidGenerator.prepare()  // 为下次使用预热
    }

    /// 成功反馈
    static func success() {
        notificationGenerator.notificationOccurred(.success)
        notificationGenerator.prepare()
    }

    /// 警告反馈 - 用于不可用操作
    static func warning() {
        notificationGenerator.notificationOccurred(.warning)
        notificationGenerator.prepare()
    }

    /// 错误反馈 - 用于错误操作
    static func error() {
        notificationGenerator.notificationOccurred(.error)
        notificationGenerator.prepare()
    }

    /// 选择反馈 - 用于列表选择
    static func selection() {
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }
}
