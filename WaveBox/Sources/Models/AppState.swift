import SwiftUI
import Combine
import UIKit
import os
import WidgetKit

// MARK: - App State
@MainActor
class AppState: ObservableObject {
    // MARK: - Published Properties

    /// Whether user has completed onboarding
    @Published var hasCompletedOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding)
        }
    }

    /// Currently selected station
    @Published var currentStation: Station {
        didSet {
            if let encoded = try? JSONEncoder().encode(currentStation) {
                UserDefaults.standard.set(encoded, forKey: Keys.currentStation)
            }
        }
    }

    /// All available stations
    @Published var stations: [Station] = Station.defaultStations

    /// Favorite stations
    @Published var favoriteStations: [Station] = [] {
        didSet {
            saveFavoriteStations()
        }
    }

    /// Whether audio is currently playing (synced with AudioPlayerService)
    @Published var isPlaying: Bool = false

    /// Whether audio is loading/buffering
    @Published var isLoading: Bool = false

    /// Current playback error
    @Published var playbackError: String?

    /// Whether stations are being fetched from API
    @Published var isFetchingStations: Bool = false

    /// Current program name
    @Published var currentProgram: String = "正在直播"

    /// Sleep timer end date (nil = disabled)
    @Published var sleepTimerEndDate: Date? = nil {
        didSet {
            if let endDate = sleepTimerEndDate {
                UserDefaults.standard.set(endDate, forKey: Keys.sleepTimerEndDate)
            } else {
                UserDefaults.standard.removeObject(forKey: Keys.sleepTimerEndDate)
                selectedTimerOption = 0
            }
            updateSleepTimer()
        }
    }

    /// User selected timer option (for UI highlight)
    @Published var selectedTimerOption: Int = 0

    /// Sleep timer in minutes (computed for UI compatibility)
    var sleepTimerMinutes: Int {
        guard let endDate = sleepTimerEndDate else { return 0 }
        let remaining = endDate.timeIntervalSinceNow
        return remaining > 0 ? Int(ceil(remaining / 60)) : 0
    }

    /// Remaining time on sleep timer
    @Published var sleepTimerRemaining: TimeInterval = 0

    /// Whether car mode is enabled
    @Published var isCarModeEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isCarModeEnabled, forKey: Keys.isCarModeEnabled)
        }
    }

    /// Whether to remember volume
    @Published var rememberVolume: Bool {
        didSet {
            UserDefaults.standard.set(rememberVolume, forKey: Keys.rememberVolume)
        }
    }

    /// Whether to save history
    @Published var saveHistory: Bool {
        didSet {
            UserDefaults.standard.set(saveHistory, forKey: Keys.saveHistory)
        }
    }

    /// Current volume level (0.0 - 1.0)
    @Published var volume: Float {
        didSet {
            if rememberVolume {
                UserDefaults.standard.set(volume, forKey: Keys.volume)
            }
        }
    }

    // MARK: - Private Properties

    private var sleepTimer: Timer?
    private var cancellables = Set<AnyCancellable>()
    private let audioPlayer = AudioPlayerService.shared

    /// 防止快速双击导致的状态混乱
    private var isTogglingPlayback = false

    // MARK: - Keys

    private enum Keys {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let currentStation = "currentStation"
        static let favoriteStations = "favoriteStations"
        static let sleepTimerEndDate = "sleepTimerEndDate"
        static let isCarModeEnabled = "isCarModeEnabled"
        static let rememberVolume = "rememberVolume"
        static let saveHistory = "saveHistory"
        static let volume = "volume"
    }

    // MARK: - Initialization

    init() {
        // Load persisted values
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Keys.hasCompletedOnboarding)

        if let stationData = UserDefaults.standard.data(forKey: Keys.currentStation),
           let station = try? JSONDecoder().decode(Station.self, from: stationData) {
            self.currentStation = station
        } else {
            self.currentStation = Station.defaultStations.first ?? Station.placeholder
        }

        self.isCarModeEnabled = UserDefaults.standard.object(forKey: Keys.isCarModeEnabled) as? Bool ?? true
        self.rememberVolume = UserDefaults.standard.object(forKey: Keys.rememberVolume) as? Bool ?? true
        self.saveHistory = UserDefaults.standard.object(forKey: Keys.saveHistory) as? Bool ?? true
        self.volume = UserDefaults.standard.object(forKey: Keys.volume) as? Float ?? 0.8

        // Load favorite stations
        if let favoritesData = UserDefaults.standard.data(forKey: Keys.favoriteStations),
           let favorites = try? JSONDecoder().decode([Station].self, from: favoritesData) {
            self.favoriteStations = favorites
        }

        // 恢复定时器状态
        if let savedEndDate = UserDefaults.standard.object(forKey: Keys.sleepTimerEndDate) as? Date {
            if savedEndDate > Date() {
                // 定时器尚未到期，恢复
                self.sleepTimerEndDate = savedEndDate
            } else {
                // 定时器已过期，清除
                UserDefaults.standard.removeObject(forKey: Keys.sleepTimerEndDate)
            }
        }

        // 绑定 AudioPlayerService 状态
        setupAudioPlayerBindings()

        // 监听 app 进入前台事件，检查定时器状态
        setupAppLifecycleObservers()

        // 设置 Widget 数据同步
        setupWidgetDataSync()

        // 监听 Widget 交互通知
        setupWidgetNotifications()

        // 初始同步 Widget 数据
        syncWidgetData()
    }

    private func setupAudioPlayerBindings() {
        // 同步播放状态
        audioPlayer.$isPlaying
            .receive(on: DispatchQueue.main)
            .assign(to: &$isPlaying)

        // 同步加载状态
        audioPlayer.$isLoading
            .receive(on: DispatchQueue.main)
            .assign(to: &$isLoading)

        // 同步错误状态
        audioPlayer.$error
            .receive(on: DispatchQueue.main)
            .map { $0?.errorDescription }
            .assign(to: &$playbackError)

        // 同步音量到播放器
        audioPlayer.setVolume(volume)
    }

    // MARK: - Actions

    /// 切换播放/暂停
    func togglePlayback() {
        // 防止快速双击导致的状态混乱
        guard !isTogglingPlayback else { return }

        isTogglingPlayback = true
        // 延迟重置标志，防止过快的连续点击
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 300_000_000) // 0.3s 防抖
            isTogglingPlayback = false
        }

        if isPlaying {
            audioPlayer.pause()
        } else {
            audioPlayer.play(station: currentStation)
        }
    }

    /// 播放指定电台
    func playStation(_ station: Station) {
        currentStation = station
        audioPlayer.play(station: station)
    }

    /// 停止播放
    func stopPlayback() {
        audioPlayer.stop()
    }

    /// 按FM频率排序的电台列表（与转盘顺序一致）
    var sortedStations: [Station] {
        stations.sorted { s1, s2 in
            extractFrequency(from: s1.frequency) < extractFrequency(from: s2.frequency)
        }
    }

    private func extractFrequency(from string: String) -> Double {
        if let range = string.range(of: "[0-9]+\\.?[0-9]*", options: .regularExpression) {
            return Double(string[range]) ?? 999
        }
        return 999
    }

    func nextStation() {
        let sorted = sortedStations
        guard !sorted.isEmpty,
              let currentIndex = sorted.firstIndex(where: { $0.id == currentStation.id }) else { return }
        let nextIndex = (currentIndex + 1) % sorted.count
        let next = sorted[nextIndex]
        currentStation = next
        if isPlaying {
            audioPlayer.play(station: next)
        }
    }

    func previousStation() {
        let sorted = sortedStations
        guard !sorted.isEmpty,
              let currentIndex = sorted.firstIndex(where: { $0.id == currentStation.id }) else { return }
        let prevIndex = (currentIndex - 1 + sorted.count) % sorted.count
        let prev = sorted[prevIndex]
        currentStation = prev
        if isPlaying {
            audioPlayer.play(station: prev)
        }
    }

    func selectStation(_ station: Station) {
        currentStation = station
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
    }

    func setSleepTimer(minutes: Int) {
        selectedTimerOption = minutes
        if minutes > 0 {
            sleepTimerEndDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        } else {
            sleepTimerEndDate = nil
        }
    }

    /// 设置音量
    func setVolume(_ newVolume: Float) {
        volume = max(0, min(1, newVolume))
        audioPlayer.setVolume(volume)
    }

    // MARK: - Favorites Management

    /// Add station to favorites
    func addToFavorites(_ station: Station) {
        guard !isFavorite(station) else { return }
        favoriteStations.append(station)
        HapticFeedback.success()
    }

    /// Remove station from favorites
    func removeFromFavorites(_ station: Station) {
        favoriteStations.removeAll { $0.id == station.id }
        HapticFeedback.light()
    }

    /// Toggle favorite status
    func toggleFavorite(_ station: Station) {
        if isFavorite(station) {
            removeFromFavorites(station)
        } else {
            addToFavorites(station)
        }
    }

    /// Check if station is in favorites
    func isFavorite(_ station: Station) -> Bool {
        favoriteStations.contains { $0.id == station.id }
    }

    /// Save favorites to UserDefaults
    private func saveFavoriteStations() {
        if let encoded = try? JSONEncoder().encode(favoriteStations) {
            UserDefaults.standard.set(encoded, forKey: Keys.favoriteStations)
        }
    }


    // MARK: - Private Methods

    private func setupAppLifecycleObservers() {
        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.checkSleepTimerOnForeground()
            }
        }
    }

    private func checkSleepTimerOnForeground() {
        guard let endDate = sleepTimerEndDate else { return }

        if Date() >= endDate {
            // 定时器已过期，停止播放
            audioPlayer.stop()
            sleepTimerEndDate = nil
        } else {
            // 更新剩余时间显示并重新启动定时器
            // 关键：App 从后台回来时，Timer 已停止，需要重新启动
            updateSleepTimer()
        }
    }

    private func updateSleepTimer() {
        sleepTimer?.invalidate()
        sleepTimer = nil

        guard let endDate = sleepTimerEndDate else {
            sleepTimerRemaining = 0
            return
        }

        // 计算初始剩余时间
        let remaining = endDate.timeIntervalSinceNow
        if remaining <= 0 {
            // 已过期
            sleepTimerRemaining = 0
            sleepTimerEndDate = nil
            return
        }

        sleepTimerRemaining = remaining

        // 创建定时器更新 UI（每秒更新）
        sleepTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            Task { @MainActor [weak self] in
                guard let self = self else {
                    timer.invalidate()
                    return
                }

                // 先检查 endDate 是否存在，防止竞态条件
                guard let currentEndDate = self.sleepTimerEndDate else {
                    timer.invalidate()
                    self.sleepTimer = nil
                    return
                }

                let remaining = currentEndDate.timeIntervalSinceNow
                if remaining <= 0 {
                    // 先设置为 nil 防止重入
                    self.sleepTimerEndDate = nil
                    // 然后停止播放
                    self.audioPlayer.stop()
                    // 确保定时器被清理
                    timer.invalidate()
                    self.sleepTimer = nil
                } else {
                    self.sleepTimerRemaining = remaining
                }
            }
        }

        // 确保 Timer 在后台也能触发检查（通过 RunLoop）
        if let timer = sleepTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    // MARK: - Widget Data Sync

    /// 设置 Widget 数据同步（监听状态变化）
    private func setupWidgetDataSync() {
        // 监听当前电台变化
        $currentStation
            .dropFirst()
            .sink { station in
                WidgetDataManager.shared.updateCurrentStation(station)
            }
            .store(in: &cancellables)

        // 监听播放状态变化
        $isPlaying
            .dropFirst()
            .sink { isPlaying in
                WidgetDataManager.shared.updatePlaybackState(isPlaying: isPlaying)
            }
            .store(in: &cancellables)

        // 监听收藏变化
        $favoriteStations
            .dropFirst()
            .sink { favorites in
                WidgetDataManager.shared.updateFavorites(favorites)
            }
            .store(in: &cancellables)

        // 监听睡眠定时器变化
        $sleepTimerEndDate
            .dropFirst()
            .sink { endDate in
                WidgetDataManager.shared.updateSleepTimer(endDate: endDate)
            }
            .store(in: &cancellables)
    }

    /// 初始同步 Widget 数据
    private func syncWidgetData() {
        WidgetDataManager.shared.updateCurrentStation(currentStation)
        WidgetDataManager.shared.updatePlaybackState(isPlaying: isPlaying)
        WidgetDataManager.shared.updateFavorites(favoriteStations)
        WidgetDataManager.shared.updateSleepTimer(endDate: sleepTimerEndDate)
    }

    /// 设置 Widget 交互通知监听
    private func setupWidgetNotifications() {
        let notificationCenter = CFNotificationCenterGetDarwinNotifyCenter()

        // 监听播放/暂停
        CFNotificationCenterAddObserver(
            notificationCenter,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let appState = Unmanaged<AppState>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    appState.handleWidgetTogglePlayback()
                }
            },
            "app.wavebox.radio.widget.togglePlayback" as CFString,
            nil,
            .deliverImmediately
        )

        // 监听下一个电台
        CFNotificationCenterAddObserver(
            notificationCenter,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let appState = Unmanaged<AppState>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    appState.handleWidgetNextStation()
                }
            },
            "app.wavebox.radio.widget.nextStation" as CFString,
            nil,
            .deliverImmediately
        )

        // 监听上一个电台
        CFNotificationCenterAddObserver(
            notificationCenter,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let appState = Unmanaged<AppState>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    appState.handleWidgetPreviousStation()
                }
            },
            "app.wavebox.radio.widget.previousStation" as CFString,
            nil,
            .deliverImmediately
        )

        // 监听选择电台
        CFNotificationCenterAddObserver(
            notificationCenter,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let appState = Unmanaged<AppState>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    appState.handleWidgetSelectStation()
                }
            },
            "app.wavebox.radio.widget.selectStation" as CFString,
            nil,
            .deliverImmediately
        )

        // 监听同步收藏
        CFNotificationCenterAddObserver(
            notificationCenter,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let appState = Unmanaged<AppState>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    appState.handleWidgetSyncFavorites()
                }
            },
            "app.wavebox.radio.widget.syncFavorites" as CFString,
            nil,
            .deliverImmediately
        )
    }

    // MARK: - Widget Action Handlers

    private func handleWidgetTogglePlayback() {
        togglePlayback()
    }

    private func handleWidgetNextStation() {
        nextStation()
        if !isPlaying {
            audioPlayer.play(station: currentStation)
        }
    }

    private func handleWidgetPreviousStation() {
        previousStation()
        if !isPlaying {
            audioPlayer.play(station: currentStation)
        }
    }

    private func handleWidgetSelectStation() {
        guard let stationId = WidgetDataManager.shared.consumePendingStationId() else { return }

        if let station = stations.first(where: { $0.id == stationId }) {
            playStation(station)
        }
    }

    private func handleWidgetSyncFavorites() {
        // 从共享存储读取收藏列表并同步到主 App
        let sharedFavorites = SharedUserDefaults.shared.favoriteStations

        // 转换 SharedStation 回 Station
        var updatedFavorites: [Station] = []
        for sharedStation in sharedFavorites {
            if let station = stations.first(where: { $0.id == sharedStation.id }) {
                updatedFavorites.append(station)
            }
        }

        // 只有当列表真正变化时才更新
        if updatedFavorites.map({ $0.id }) != favoriteStations.map({ $0.id }) {
            favoriteStations = updatedFavorites
        }
    }

    /// 处理 App 从 Widget 启动时的待处理操作
    func processPendingWidgetAction() {
        guard let action = WidgetDataManager.shared.consumePendingAction() else { return }

        switch action {
        case "togglePlayback":
            handleWidgetTogglePlayback()
        case "nextStation":
            handleWidgetNextStation()
        case "previousStation":
            handleWidgetPreviousStation()
        case "selectStation":
            handleWidgetSelectStation()
        case "syncFavorites":
            handleWidgetSyncFavorites()
        default:
            break
        }
    }
}

// MARK: - Formatted Timer String
extension AppState {
    var formattedSleepTimer: String {
        if sleepTimerMinutes == 0 {
            return "未设置"
        }

        let minutes = Int(sleepTimerRemaining) / 60
        let seconds = Int(sleepTimerRemaining) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
