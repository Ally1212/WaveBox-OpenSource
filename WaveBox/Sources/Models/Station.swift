import SwiftUI

// MARK: - Station Model
struct Station: Identifiable, Equatable, Codable {
    let id: String
    let name: String
    let frequency: String
    let streamUrl: String
    let category: StationCategory
    var isPopular: Bool = false
    var favicon: String? = nil
    var country: String? = nil
    var language: String? = nil
    var iconGradient: LinearGradient {
        category.gradient
    }

    var iconSystemName: String {
        category.iconName
    }

    /// 手动创建 Station
    init(id: String, name: String, frequency: String, streamUrl: String, category: StationCategory, isPopular: Bool = false, favicon: String? = nil, country: String? = nil, language: String? = nil) {
        self.id = id
        self.name = name
        self.frequency = frequency
        self.streamUrl = streamUrl
        self.category = category
        self.isPopular = isPopular
        self.favicon = favicon
        self.country = country
        self.language = language
    }
}


// MARK: - Station Category
enum StationCategory: String, Codable, CaseIterable {
    case traffic
    case news
    case music
    case voice
    case classic

    /// 从标签推断分类
    static func fromTags(_ tags: String) -> StationCategory {
        let lowercasedTags = tags.lowercased()
        if lowercasedTags.contains("traffic") || lowercasedTags.contains("交通") {
            return .traffic
        } else if lowercasedTags.contains("news") || lowercasedTags.contains("新闻") {
            return .news
        } else if lowercasedTags.contains("music") || lowercasedTags.contains("音乐") || lowercasedTags.contains("pop") {
            return .music
        } else if lowercasedTags.contains("经济") || lowercasedTags.contains("economy") || lowercasedTags.contains("talk") {
            return .voice
        } else if lowercasedTags.contains("classic") || lowercasedTags.contains("文艺") || lowercasedTags.contains("art") {
            return .classic
        }
        return .music // 默认分类
    }

    var gradient: LinearGradient {
        // 统一使用琥珀色渐变 - 与播放按钮、声波颜色保持和谐
        return LinearGradient(
            colors: [Color(hex: "FBBF24"), Color(hex: "F59E0B")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var iconName: String {
        switch self {
        case .traffic:
            // 汽车+信号波，完美表达"路上收听"
            if #available(iOS 16.0, *) {
                return "car.front.waves.up.fill"
            } else {
                return "car.fill"
            }
        case .news:
            // 报纸图标，经典新闻象征
            return "newspaper.fill"
        case .music:
            // 音符列表，比单音符更丰富
            return "music.note.list"
        case .voice:
            // 上升趋势图，现代商业感
            if #available(iOS 16.0, *) {
                return "chart.line.uptrend.xyaxis"
            } else {
                return "briefcase.fill"
            }
        case .classic:
            // 戏剧面具，文化艺术象征
            return "theatermasks.fill"
        }
    }
}

// MARK: - Default Stations
extension Station {
    /// 占位电台（无音源，用于 UI 默认状态）
    static let placeholder = Station(
        id: "placeholder",
        name: "WaveBox",
        frequency: "--",
        streamUrl: "",
        category: .music
    )

    /// 默认电台列表（已清空，待添加授权音源）
    static let defaultStations: [Station] = []
}
