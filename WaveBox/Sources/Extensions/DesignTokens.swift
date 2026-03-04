import SwiftUI

// MARK: - Design Tokens
/// WaveBox 设计系统 - 极简主义 + 独立开发者风格
/// 基于 8pt 网格系统，符合 iOS Human Interface Guidelines

// MARK: - Spacing (间距系统)
enum Spacing {
    static let xs: CGFloat = 4      // 图标与文字间距
    static let s: CGFloat = 8       // 紧凑元素
    static let m: CGFloat = 16      // 标准间距
    static let l: CGFloat = 24      // 区块间距
    static let xl: CGFloat = 32     // 大区块
    static let xxl: CGFloat = 48    // 主要区域
    static let xxxl: CGFloat = 64   // 页面边距
}

// MARK: - Corner Radius (圆角)
enum CornerRadius {
    static let small: CGFloat = 8       // 小按钮、标签
    static let medium: CGFloat = 12     // 标准卡片
    static let large: CGFloat = 16      // 大卡片
    static let xlarge: CGFloat = 24     // 底部弹窗
    static let full: CGFloat = 999      // 胶囊形状
}

// MARK: - Typography (字体系统)
enum Typography {
    /// 大标题 - 电台名称
    static let largeTitle = Font.system(size: 32, weight: .bold, design: .default)

    /// 标题 - 频率信息
    static let title = Font.system(size: 20, weight: .medium, design: .default)

    /// 正文
    static let body = Font.system(size: 17, weight: .regular, design: .default)

    /// 次要正文
    static let bodySecondary = Font.system(size: 15, weight: .regular, design: .default)

    /// 标题文字
    static let caption = Font.system(size: 13, weight: .regular, design: .default)

    /// 小标题
    static let captionSmall = Font.system(size: 11, weight: .regular, design: .default)

    /// 等宽数字 - 时间、频率
    static let mono = Font.system(size: 17, weight: .medium, design: .monospaced)

    /// 大等宽数字 - 横屏时钟
    static let monoLarge = Font.system(size: 48, weight: .light, design: .monospaced)
}

// MARK: - Button Sizes (按钮尺寸)
enum ButtonSize {
    /// 播放按钮 - 竖屏
    static let playButton: CGFloat = 100

    /// 播放按钮 - 横屏/车载
    static let playButtonLandscape: CGFloat = 160

    /// 控制按钮 - 下一个/上一个
    static let controlButton: CGFloat = 64

    /// 快捷操作按钮
    static let quickAction: CGFloat = 56

    /// 最小触摸目标 (Apple HIG)
    static let minTouchTarget: CGFloat = 44

    /// 车载模式最小触摸目标
    static let carModeTouchTarget: CGFloat = 70
}

// MARK: - Animation Durations (动画时长)
enum AnimationDuration {
    static let instant: Double = 0.1
    static let fast: Double = 0.2
    static let normal: Double = 0.3
    static let slow: Double = 0.5
    static let breathe: Double = 2.0
}

// MARK: - Shadow Styles (阴影样式)
struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat

    /// 播放按钮光晕
    static let playButton = ShadowStyle(
        color: Color.accentPrimary.opacity(0.4),
        radius: 30,
        x: 0,
        y: 10
    )

    /// 卡片阴影
    static let card = ShadowStyle(
        color: Color.black.opacity(0.2),
        radius: 10,
        x: 0,
        y: 4
    )

    /// 悬浮元素
    static let floating = ShadowStyle(
        color: Color.black.opacity(0.3),
        radius: 20,
        x: 0,
        y: 8
    )
}

// MARK: - View Modifier Extensions
extension View {
    /// 应用阴影样式
    func shadow(_ style: ShadowStyle) -> some View {
        self.shadow(color: style.color, radius: style.radius, x: style.x, y: style.y)
    }

    /// 标准卡片样式
    func cardStyle(isSelected: Bool = false) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isSelected ? Color.accentPrimary.opacity(0.15) : Color.backgroundSecondary)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(
                        isSelected ? Color.accentPrimary.opacity(0.5) : Color.separator,
                        lineWidth: 1
                    )
            )
    }

    /// 胶囊按钮样式
    func capsuleButtonStyle(isActive: Bool = false) -> some View {
        self
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.m)
            .background(
                Capsule()
                    .fill(isActive ? Color.accentPrimary.opacity(0.2) : Color.backgroundSecondary)
            )
            .overlay(
                Capsule()
                    .stroke(
                        isActive ? Color.accentPrimary.opacity(0.4) : Color.separator,
                        lineWidth: 1
                    )
            )
    }

    /// 玻璃材质背景
    func glassBackground(cornerRadius: CGFloat = CornerRadius.medium) -> some View {
        self
            .background(.ultraThinMaterial)
            .background(Color.backgroundSecondary.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
    }
}

// MARK: - Color Scheme (钛金属配色方案 - Apple Watch Ultra 风格)
extension Color {
    // 背景层级 - 纯黑基础色
    static let backgroundPrimary = Color(hex: "000000")      // 纯黑
    static let backgroundSecondary = Color(hex: "848789").opacity(0.08)  // 钛金属毛玻璃
    static let backgroundTertiary = Color(hex: "848789").opacity(0.12)   // 悬浮层

    // 强调色 - 钛金属色系
    static let accentPrimary = Color(hex: "848789")          // 主强调色 - 钛金属灰
    static let accentSecondary = Color(hex: "B8B9BB")        // 次强调色 - 亮钛银

    // 分隔线 - 钛金属质感
    static let separator = Color(hex: "B8B9BB").opacity(0.12)

    // 状态颜色
    static let statusLive = Color(hex: "34D399")             // 直播中 - 翠绿
    static let statusError = Color(hex: "F87171")            // 错误 - 珊瑚红
    static let statusWarning = Color(hex: "FBBF24")          // 警告 - 琥珀
}

// MARK: - Gradients (钛金属渐变 - Apple Watch Ultra 风格)
struct WaveBoxGradients {
    /// 背景渐变 - 纯黑效果
    static let background = LinearGradient(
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

    /// 波形可视化渐变
    static let waveform = LinearGradient(
        colors: [
            Color(hex: "848789").opacity(0.9),
            Color(hex: "B8B9BB").opacity(0.4)
        ],
        startPoint: .bottom,
        endPoint: .top
    )

    /// 图标渐变 - 钛金属渐变
    static let icon = LinearGradient(
        colors: [
            Color(hex: "9A9B9D"),  // 中钛灰
            Color(hex: "D4D5D7")   // 亮钛银
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Preview
#Preview("Design Tokens") {
    ScrollView {
        VStack(alignment: .leading, spacing: Spacing.l) {
            // 颜色展示
            Text("Colors")
                .font(Typography.title)
                .foregroundColor(.textPrimary)

            HStack(spacing: Spacing.m) {
                colorSwatch(Color.backgroundPrimary, "Primary")
                colorSwatch(Color.backgroundSecondary, "Secondary")
                colorSwatch(Color.backgroundTertiary, "Tertiary")
            }

            HStack(spacing: Spacing.m) {
                colorSwatch(Color.accentPrimary, "Accent")
                colorSwatch(Color.accentSecondary, "Accent 2")
                colorSwatch(Color.statusLive, "Live")
            }

            // 字体展示
            Text("Typography")
                .font(Typography.title)
                .foregroundColor(.textPrimary)
                .padding(.top, Spacing.l)

            Text("Large Title (32pt Bold)")
                .font(Typography.largeTitle)
                .foregroundColor(.textPrimary)

            Text("Title (20pt Medium)")
                .font(Typography.title)
                .foregroundColor(.textPrimary)

            Text("Body (17pt Regular)")
                .font(Typography.body)
                .foregroundColor(.textSecondary)

            Text("Caption (13pt Regular)")
                .font(Typography.caption)
                .foregroundColor(.textTertiary)

            // 按钮展示
            Text("Buttons")
                .font(Typography.title)
                .foregroundColor(.textPrimary)
                .padding(.top, Spacing.l)

            HStack(spacing: Spacing.l) {
                Circle()
                    .fill(WaveBoxGradients.playButton)
                    .frame(width: ButtonSize.playButton, height: ButtonSize.playButton)
                    .shadow(.playButton)

                Circle()
                    .fill(Color.backgroundSecondary)
                    .frame(width: ButtonSize.controlButton, height: ButtonSize.controlButton)
                    .overlay(
                        Circle()
                            .stroke(Color.separator, lineWidth: 1)
                    )
            }
        }
        .padding(Spacing.l)
    }
    .background(Color.backgroundPrimary)
}

@ViewBuilder
private func colorSwatch(_ color: Color, _ name: String) -> some View {
    VStack(spacing: Spacing.xs) {
        RoundedRectangle(cornerRadius: CornerRadius.small)
            .fill(color)
            .frame(width: 60, height: 60)
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.small)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )

        Text(name)
            .font(Typography.captionSmall)
            .foregroundColor(.textSecondary)
    }
}
