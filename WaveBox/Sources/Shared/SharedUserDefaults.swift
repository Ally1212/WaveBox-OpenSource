import Foundation

// MARK: - Shared UserDefaults Keys
/// App Groups 共享 UserDefaults 的键名
public enum SharedUserDefaultsKeys {
    public static let currentStation = "widget.currentStation"
    public static let favoriteStations = "widget.favoriteStations"
    public static let recentStations = "widget.recentStations"
    public static let isPlaying = "widget.isPlaying"
    public static let sleepTimerEndDate = "widget.sleepTimerEndDate"
    public static let volume = "widget.volume"
    public static let lastUpdated = "widget.lastUpdated"
    public static let pendingStationId = "widget.pendingStationId"
    public static let pendingAction = "widget.pendingAction"
}

// MARK: - Shared UserDefaults
/// App Groups 共享 UserDefaults 访问器
/// 用于在主 App 和 Widget Extension 之间共享数据
public final class SharedUserDefaults: @unchecked Sendable {
    public static let shared = SharedUserDefaults()

    public static let suiteName = "group.app.wavebox.radio.shared"

    private lazy var defaults: UserDefaults? = {
        UserDefaults(suiteName: SharedUserDefaults.suiteName)
    }()

    private init() {}

    // MARK: - Current Station

    public var currentStation: SharedStation? {
        get {
            guard let data = defaults?.data(forKey: SharedUserDefaultsKeys.currentStation) else {
                return nil
            }
            return try? JSONDecoder().decode(SharedStation.self, from: data)
        }
        set {
            if let station = newValue, let data = try? JSONEncoder().encode(station) {
                defaults?.set(data, forKey: SharedUserDefaultsKeys.currentStation)
            } else {
                defaults?.removeObject(forKey: SharedUserDefaultsKeys.currentStation)
            }
            markUpdated()
        }
    }

    // MARK: - Favorite Stations

    public var favoriteStations: [SharedStation] {
        get {
            guard let data = defaults?.data(forKey: SharedUserDefaultsKeys.favoriteStations) else {
                return []
            }
            return (try? JSONDecoder().decode([SharedStation].self, from: data)) ?? []
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults?.set(data, forKey: SharedUserDefaultsKeys.favoriteStations)
            }
            markUpdated()
        }
    }

    // MARK: - Recent Stations

    public var recentStations: [SharedStation] {
        get {
            guard let data = defaults?.data(forKey: SharedUserDefaultsKeys.recentStations) else {
                return []
            }
            return (try? JSONDecoder().decode([SharedStation].self, from: data)) ?? []
        }
        set {
            // 限制最多保存 5 个最近播放
            let limited = Array(newValue.prefix(5))
            if let data = try? JSONEncoder().encode(limited) {
                defaults?.set(data, forKey: SharedUserDefaultsKeys.recentStations)
            }
            markUpdated()
        }
    }

    // MARK: - Playback State

    public var isPlaying: Bool {
        get { defaults?.bool(forKey: SharedUserDefaultsKeys.isPlaying) ?? false }
        set {
            defaults?.set(newValue, forKey: SharedUserDefaultsKeys.isPlaying)
            markUpdated()
        }
    }

    // MARK: - Sleep Timer

    public var sleepTimerEndDate: Date? {
        get { defaults?.object(forKey: SharedUserDefaultsKeys.sleepTimerEndDate) as? Date }
        set {
            if let date = newValue {
                defaults?.set(date, forKey: SharedUserDefaultsKeys.sleepTimerEndDate)
            } else {
                defaults?.removeObject(forKey: SharedUserDefaultsKeys.sleepTimerEndDate)
            }
            markUpdated()
        }
    }

    // MARK: - Volume

    public var volume: Float {
        get { defaults?.float(forKey: SharedUserDefaultsKeys.volume) ?? 0.8 }
        set {
            defaults?.set(newValue, forKey: SharedUserDefaultsKeys.volume)
        }
    }

    // MARK: - Pending Actions (Widget -> App)

    public var pendingStationId: String? {
        get { defaults?.string(forKey: SharedUserDefaultsKeys.pendingStationId) }
        set {
            if let id = newValue {
                defaults?.set(id, forKey: SharedUserDefaultsKeys.pendingStationId)
            } else {
                defaults?.removeObject(forKey: SharedUserDefaultsKeys.pendingStationId)
            }
        }
    }

    public var pendingAction: String? {
        get { defaults?.string(forKey: SharedUserDefaultsKeys.pendingAction) }
        set {
            if let action = newValue {
                defaults?.set(action, forKey: SharedUserDefaultsKeys.pendingAction)
            } else {
                defaults?.removeObject(forKey: SharedUserDefaultsKeys.pendingAction)
            }
        }
    }

    // MARK: - Helpers

    private func markUpdated() {
        defaults?.set(Date(), forKey: SharedUserDefaultsKeys.lastUpdated)
    }

    public var lastUpdated: Date? {
        defaults?.object(forKey: SharedUserDefaultsKeys.lastUpdated) as? Date
    }

    public func isFavorite(_ stationId: String) -> Bool {
        favoriteStations.contains { $0.id == stationId }
    }

    public func addToRecent(_ station: SharedStation) {
        var recent = recentStations.filter { $0.id != station.id }
        recent.insert(station, at: 0)
        recentStations = recent
    }

    public func toggleFavorite(_ station: SharedStation) {
        var favorites = favoriteStations
        if let index = favorites.firstIndex(where: { $0.id == station.id }) {
            favorites.remove(at: index)
        } else {
            favorites.insert(station, at: 0)
        }
        favoriteStations = favorites
    }

    /// 同步写入（确保数据立即写入）
    public func synchronize() {
        defaults?.synchronize()
    }
}
