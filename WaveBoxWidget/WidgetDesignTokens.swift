import SwiftUI

// MARK: - Widget Design Tokens
/// Widget 专用设计令牌 - 钛金属主题
extension Color {
    // MARK: - Background

    /// Widget 背景 - 纯黑
    static let widgetBackground = Color(hex: "000000")

    /// 图标背景 - 钛金属毛玻璃
    static let widgetIconBackground = Color(hex: "848789").opacity(0.12)

    // MARK: - Accent Colors

    /// 主强调色 - 钛金属灰
    static let widgetAccent = Color(hex: "848789")

    /// 亮钛银
    static let widgetAccentLight = Color(hex: "B8B9BB")

    /// 定时器活跃色 - 柔和陶土橙
    static let widgetTimerActive = Color(hex: "D4845A")

    /// 直播状态 - 翠绿
    static let widgetStatusLive = Color(hex: "34D399")

    /// 播放状态光晕 - 柔和陶土橙（与App首页一致）
    static let widgetPlayingGlow = Color(hex: "D4845A")

    // MARK: - Text Colors

    /// 主文字 - 纯白
    static let widgetTextPrimary = Color.white

    /// 次要文字
    static let widgetTextSecondary = Color.white.opacity(0.75)

    /// 第三层级文字
    static let widgetTextTertiary = Color.white.opacity(0.55)

    /// 最弱文字
    static let widgetTextDim = Color.white.opacity(0.40)

    // MARK: - Hex Initializer

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Widget Gradients
enum WidgetGradients {
    /// 播放按钮渐变 - Apple systemGray
    static let playButton = LinearGradient(
        stops: [
            .init(color: Color(hex: "636366"), location: 0.0),
            .init(color: Color(hex: "8E8E93"), location: 0.50),
            .init(color: Color(hex: "636366"), location: 1.0)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// 次要按钮渐变
    static let secondaryButton = LinearGradient(
        colors: [Color(hex: "B8B9BB"), Color(hex: "848789")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Widget Spacing
enum WidgetSpacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 20
}

// MARK: - Widget Corner Radius
enum WidgetCornerRadius {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
}
