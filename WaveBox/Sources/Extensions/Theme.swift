import SwiftUI

// MARK: - Theme Mode
/// 主题模式枚举
enum ThemeMode {
    case titanium       // 钛金属主题 (默认) - Apple Watch Ultra 风格
    case classic        // 经典紫色主题
    case minimal        // 极简深空灰主题
}

// MARK: - Theme Colors
extension Color {
    // ========================================
    // 钛金属主题 (Titanium) - Apple Watch Ultra 风格
    // ========================================

    // 背景色 - 纯黑突显钛金属质感
    static let starryDeep = Color(hex: "000000")       // 纯黑
    static let starryMid = Color(hex: "0A0A0A")        // 微灰黑
    static let starryLight = Color(hex: "141414")      // 深灰过渡

    // 主强调色 - 钛金属色系
    static let violetPrimary = Color(hex: "848789")    // 钛金属灰 (主色)
    static let violetSecondary = Color(hex: "9A9B9D")  // 中钛灰
    static let violetGlow = Color(hex: "B8B9BB")       // 亮钛银光晕

    // 次强调色 - 暗钛灰
    static let rosePrimary = Color(hex: "6B6D6F")      // 暗钛灰
    static let roseSecondary = Color(hex: "5C5E60")    // 深钛灰
    static let roseGlow = Color(hex: "A1A3A5")         // 银钛光晕

    // 点缀色 - 钛银光
    static let starlight = Color(hex: "D4D5D7")        // 亮钛银
    static let starlightDim = Color(hex: "8E9092")     // 暗钛银

    // 毛玻璃卡片 - 钛金属质感
    static let glassBackground = Color(hex: "848789").opacity(0.08)
    static let glassBackgroundHover = Color(hex: "848789").opacity(0.12)
    static let glassBackgroundSelected = Color(hex: "D4845A").opacity(0.18)  // 柔和陶土橙选中背景
    static let glassBorder = Color(hex: "B8B9BB").opacity(0.15)
    static let glassBorderSelected = Color(hex: "D4845A").opacity(0.55)      // 柔和陶土橙选中边框

    // 定时器选中强调色 - 柔和陶土橙 (温暖不刺眼)
    static let timerActive = Color(hex: "D4845A")

    // ========================================
    // 经典主题 (Classic Purple) - 保留
    // ========================================

    // Purple gradient colors
    static let purpleDeep = Color(hex: "1e0f2e")
    static let purpleMid = Color(hex: "442160")
    static let purpleLight = Color(hex: "7b4397")
    static let purpleGlow = Color(hex: "a855f7")
    static let pinkGlow = Color(hex: "ec4899")

    // 深色主题背景色
    static let darkDeep = Color(hex: "12081c")
    static let darkMid = Color(hex: "1e0f30")
    static let darkLight = Color(hex: "2d1850")

    // ========================================
    // 极简主题 (Minimal Dark) - 保留兼容
    // ========================================

    // 背景层级 - 映射到钛金属主题
    static let minimalBgPrimary = Color(hex: "000000")      // 纯黑背景
    static let minimalBgSecondary = Color(hex: "848789").opacity(0.08)  // 钛金属毛玻璃
    static let minimalBgTertiary = Color(hex: "848789").opacity(0.12)   // 悬浮层

    // 强调色 - 映射到钛金属
    static let minimalAccent = Color(hex: "848789")         // 钛金属灰
    static let minimalAccentLight = Color(hex: "B8B9BB")    // 亮钛银

    // ========================================
    // 通用文字颜色
    // ========================================

    // Text colors - 优化对比度，符合WCAG AA标准
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.75)  // 次要文字
    static let textTertiary = Color.white.opacity(0.55)   // 第三层级文字
    static let textDim = Color.white.opacity(0.40)        // 最弱文字

    // ========================================
    // 卡片颜色 - 统一使用钛金属毛玻璃
    // ========================================

    // Card colors
    static let cardBackground = Color(hex: "848789").opacity(0.08)
    static let cardHover = Color(hex: "848789").opacity(0.12)
    static let cardSelected = Color(hex: "B8B9BB").opacity(0.20)

    // 兼容旧代码
    static let minimalCardBg = Color(hex: "848789").opacity(0.08)
    static let minimalCardSelected = Color(hex: "B8B9BB").opacity(0.20)

    // Station icon colors - 钛金属主题色系
    static let stationTraffic = LinearGradient(
        colors: [Color(hex: "B8B9BB"), Color(hex: "848789")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let stationNews = LinearGradient(
        colors: [Color(hex: "D4D5D7"), Color(hex: "9A9B9D")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let stationMusic = LinearGradient(
        colors: [Color(hex: "9A9B9D"), Color(hex: "6B6D6F")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let stationVoice = LinearGradient(
        colors: [Color(hex: "B8B9BB"), Color(hex: "848789")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let stationClassic = LinearGradient(
        colors: [Color(hex: "A1A3A5"), Color(hex: "6B6D6F")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Hex initializer
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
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

// MARK: - Theme Gradients
struct ThemeGradients {
    // ========================================
    // 钛金属主题渐变 (Apple Watch Ultra 风格)
    // ========================================

    /// 钛金属背景渐变 - 纯黑主背景
    static let starryBackground = LinearGradient(
        colors: [
            Color(hex: "000000"),  // 纯黑
            Color(hex: "0A0A0A"),  // 微灰黑
            Color(hex: "141414")   // 深灰过渡
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// 播放按钮渐变 - Apple systemGray (官方系统灰)
    static let playButton = LinearGradient(
        stops: [
            .init(color: Color(hex: "636366"), location: 0.0),    // systemGray2
            .init(color: Color(hex: "8E8E93"), location: 0.50),   // systemGray
            .init(color: Color(hex: "636366"), location: 1.0)     // systemGray2
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// 次要按钮渐变 - 亮钛银
    static let secondaryButton = LinearGradient(
        colors: [
            Color(hex: "B8B9BB"),  // 亮钛银
            Color(hex: "848789")   // 钛金属灰
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Logo/图标渐变 - 钛金属渐变
    static let logo = LinearGradient(
        colors: [
            Color(hex: "9A9B9D"),  // 中钛灰
            Color(hex: "D4D5D7")   // 亮钛银
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// 波形可视化渐变
    static let waveform = LinearGradient(
        colors: [
            Color(hex: "848789").opacity(0.9),
            Color(hex: "B8B9BB").opacity(0.4)
        ],
        startPoint: .bottom,
        endPoint: .top
    )

    /// 光晕效果渐变 - 钛银光晕
    static let glow = RadialGradient(
        colors: [
            Color(hex: "848789").opacity(0.3),
            Color(hex: "848789").opacity(0)
        ],
        center: .center,
        startRadius: 0,
        endRadius: 150
    )

    // ========================================
    // 兼容旧代码 - 映射到星空主题
    // ========================================

    static let background = starryBackground

    static let backgroundDark = LinearGradient(
        colors: [.darkDeep, .darkMid, .darkLight],
        startPoint: .top,
        endPoint: .bottom
    )

    static let backgroundMinimal = starryBackground

    static let minimalBackground = starryBackground

    /// 播放按钮 - 映射到新渐变
    static let minimalPlayButton = playButton

    /// 波形渐变 - 映射
    static let minimalWaveform = waveform
}

// MARK: - View Extensions
extension View {
    func glassBackground() -> some View {
        self
            .background(.ultraThinMaterial)
            .background(Color.cardBackground)
    }
    // cardStyle moved to DesignTokens.swift
}
