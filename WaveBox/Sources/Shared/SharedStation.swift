import Foundation

// MARK: - Shared Station Model
/// Widget 与主 App 共享的电台数据模型
/// 独立定义以避免 Widget Extension 依赖主 App 的完整模型
public struct SharedStation: Codable, Identifiable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let frequency: String
    public let streamUrl: String
    public let categoryRawValue: String
    public var isPopular: Bool
    public var favicon: String?
    public var country: String?
    public var language: String?

    // MARK: - Category Enum

    public enum Category: String, Codable, CaseIterable {
        case traffic
        case news
        case music
        case voice
        case classic

        public var iconName: String {
            switch self {
            case .traffic:
                return "car.front.waves.up.fill"
            case .news:
                return "newspaper.fill"
            case .music:
                return "music.note.list"
            case .voice:
                return "chart.line.uptrend.xyaxis"
            case .classic:
                return "theatermasks.fill"
            }
        }

        public var displayName: String {
            switch self {
            case .traffic: return "交通"
            case .news: return "新闻"
            case .music: return "音乐"
            case .voice: return "经济"
            case .classic: return "文艺"
            }
        }
    }

    public var category: Category {
        Category(rawValue: categoryRawValue) ?? .music
    }

    // MARK: - Initialization

    public init(
        id: String,
        name: String,
        frequency: String,
        streamUrl: String,
        categoryRawValue: String,
        isPopular: Bool = false,
        favicon: String? = nil,
        country: String? = nil,
        language: String? = nil
    ) {
        self.id = id
        self.name = name
        self.frequency = frequency
        self.streamUrl = streamUrl
        self.categoryRawValue = categoryRawValue
        self.isPopular = isPopular
        self.favicon = favicon
        self.country = country
        self.language = language
    }

    // MARK: - Hashable

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Station Extension for Conversion
/// 在主 App 中使用此扩展将 Station 转换为 SharedStation
#if !WIDGET_EXTENSION
import SwiftUI

extension SharedStation {
    /// 从主 App 的 Station 模型创建 SharedStation
    init(from station: Station) {
        self.id = station.id
        self.name = station.name
        self.frequency = station.frequency
        self.streamUrl = station.streamUrl
        self.categoryRawValue = station.category.rawValue
        self.isPopular = station.isPopular
        self.favicon = station.favicon
        self.country = station.country
        self.language = station.language
    }
}
#endif

// MARK: - Placeholder Data
extension SharedStation {
    /// Widget 占位数据
    public static let placeholder = SharedStation(
        id: "placeholder",
        name: "WaveBox",
        frequency: "--",
        streamUrl: "",
        categoryRawValue: "music",
        isPopular: true
    )

    /// 预览用数据
    public static let previewStations: [SharedStation] = [
        SharedStation(id: "1", name: "WaveBox", frequency: "--", streamUrl: "", categoryRawValue: "music", isPopular: true),
    ]
}
