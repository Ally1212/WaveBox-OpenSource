import Foundation

// MARK: - Region Model
/// 地区分类模型 - 用于电台分类展示
enum RegionCategory: String, CaseIterable, Identifiable {
    case china = "中国"
    case singapore = "新加坡"
    case usa = "美国"
    case uk = "英国"
    case hongkong = "中国香港"

    var id: String { rawValue }

    /// 国家代码匹配
    var countryCodes: [String] {
        switch self {
        case .china:
            return ["China", "CN"]
        case .singapore:
            return ["Singapore", "SG"]
        case .usa:
            return ["United States", "US", "USA"]
        case .uk:
            return ["United Kingdom", "UK", "GB"]
        case .hongkong:
            return ["Hong Kong", "HK"]
        }
    }

    /// 图标
    var iconName: String {
        switch self {
        case .china:
            return "flag.fill"
        case .singapore:
            return "building.2.fill"
        case .usa:
            return "star.fill"
        case .uk:
            return "crown.fill"
        case .hongkong:
            return "building.columns.fill"
        }
    }

    /// 匹配电台
    func matches(station: Station) -> Bool {
        guard let country = station.country else { return false }
        return countryCodes.contains(country)
    }
}

// MARK: - China Province
/// 中国省份 - 用于二级分类
enum ChinaProvince: String, CaseIterable, Identifiable {
    case all = "全部"
    case hebei = "河北"
    case beijing = "北京"
    case shanghai = "上海"
    case guangdong = "广东"
    case zhejiang = "浙江"
    case jiangsu = "江苏"
    case henan = "河南"
    case national = "全国"

    var id: String { rawValue }

    /// 匹配电台名称中的关键词
    var keywords: [String] {
        switch self {
        case .all:
            return []
        case .hebei:
            return ["河北", "秦皇岛", "石家庄", "唐山", "邯郸", "保定"]
        case .beijing:
            return ["北京"]
        case .shanghai:
            return ["上海"]
        case .guangdong:
            return ["广东", "广州", "羊城", "深圳"]
        case .zhejiang:
            return ["浙江", "杭州"]
        case .jiangsu:
            return ["江苏", "南京"]
        case .henan:
            return ["河南", "焦作", "郑州"]
        case .national:
            return ["中国", "CNR", "CRI"]
        }
    }

    /// 匹配电台
    func matches(station: Station) -> Bool {
        if self == .all { return true }

        // 检查是否是中国电台
        guard let country = station.country, country == "China" else { return false }

        // 全国台的特殊处理
        if self == .national {
            return keywords.contains { keyword in
                station.name.contains(keyword) || station.id.lowercased().contains("cnr") || station.id.lowercased().contains("cri")
            }
        }

        // 匹配省份关键词
        return keywords.contains { keyword in
            station.name.contains(keyword)
        }
    }
}

// MARK: - Station Extension
extension Station {
    /// 获取电台所属的国家/地区分类
    var regionCategory: RegionCategory? {
        RegionCategory.allCases.first { $0.matches(station: self) }
    }

    /// 获取电台所属的中国省份（仅中国电台）
    var chinaProvince: ChinaProvince? {
        guard regionCategory == .china else { return nil }

        // 优先匹配具体省份
        for province in ChinaProvince.allCases where province != .all && province != .national {
            if province.matches(station: self) {
                return province
            }
        }

        // 如果没有匹配到具体省份，检查是否是全国台
        if ChinaProvince.national.matches(station: self) {
            return .national
        }

        return nil
    }
}

// 注意: StationCategory.displayName 已在 LeftSemicircleDialView.swift 中定义
