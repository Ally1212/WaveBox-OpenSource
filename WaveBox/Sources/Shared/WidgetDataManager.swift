import Foundation
import WidgetKit

// MARK: - Widget Data Manager
/// Widget 数据同步管理器
/// 主 App 通过此类更新 Widget 数据并触发刷新
@MainActor
public final class WidgetDataManager {
    public static let shared = WidgetDataManager()

    private let sharedDefaults = SharedUserDefaults.shared

    private init() {}

    // MARK: - Update Methods

    /// 更新当前电台
    func updateCurrentStation(_ station: Station) {
        let shared = SharedStation(from: station)
        sharedDefaults.currentStation = shared
        sharedDefaults.addToRecent(shared)
        sharedDefaults.synchronize()
        reloadWidgets()
    }

    /// 更新播放状态
    public func updatePlaybackState(isPlaying: Bool) {
        sharedDefaults.isPlaying = isPlaying
        sharedDefaults.synchronize()
        reloadWidgets()
    }

    /// 更新收藏列表
    func updateFavorites(_ stations: [Station]) {
        sharedDefaults.favoriteStations = stations.map { SharedStation(from: $0) }
        sharedDefaults.synchronize()
        reloadWidgets()
    }

    /// 更新睡眠定时器
    public func updateSleepTimer(endDate: Date?) {
        sharedDefaults.sleepTimerEndDate = endDate
        sharedDefaults.synchronize()
        reloadWidgets()
    }

    /// 更新音量
    public func updateVolume(_ volume: Float) {
        sharedDefaults.volume = volume
        // 音量变化不需要刷新 Widget
    }

    // MARK: - Widget Reload

    /// 刷新所有 Widget
    public func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// 刷新特定 Widget
    public func reloadWidget(kind: String) {
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
    }

    // MARK: - Pending Actions

    /// 检查并消费待处理的电台选择
    public func consumePendingStationId() -> String? {
        let stationId = sharedDefaults.pendingStationId
        sharedDefaults.pendingStationId = nil
        return stationId
    }

    /// 检查并消费待处理的操作
    public func consumePendingAction() -> String? {
        let action = sharedDefaults.pendingAction
        sharedDefaults.pendingAction = nil
        return action
    }
}

// MARK: - Widget Kinds
/// Widget 标识符
public enum WidgetKind {
    public static let nowPlaying = "NowPlayingWidget"
    public static let controlConsole = "ControlConsoleWidget"
}
