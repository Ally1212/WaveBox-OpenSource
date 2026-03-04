import SwiftUI
import UIKit

// MARK: - 设备类型辅助
private var isIPad: Bool {
    UIDevice.current.userInterfaceIdiom == .pad
}

// MARK: - Station Icon View (电台图标组件 - 深海银蓝风格)
struct StationIconView: View {
    let station: Station
    let size: CGFloat
    let addShadow: Bool

    init(station: Station, size: CGFloat = 56, cornerRadius: CGFloat = CornerRadius.medium, addShadow: Bool = false) {
        self.station = station
        self.size = size
        self.addShadow = addShadow
    }

    var body: some View {
        Image(systemName: station.iconSystemName)
            .font(.system(size: size * 0.7, weight: .semibold))
            .foregroundStyle(ThemeGradients.logo)  // 紫粉渐变
            .frame(width: size, height: size)
            .shadow(
                color: addShadow ? .violetPrimary.opacity(0.5) : .clear,
                radius: addShadow ? 35 : 0,
                y: addShadow ? 12 : 0
            )
    }
}

// MARK: - Station Card (深海银蓝风格)
struct StationCard: View {
    let station: Station
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.selection()
            action()
        }) {
            HStack(spacing: Spacing.m) {
                // Station icon - 使用本地图标或降级显示
                StationIconView(station: station, size: 56, cornerRadius: CornerRadius.medium)

                // Station info
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(station.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.textPrimary)

                    HStack(spacing: Spacing.s) {
                        Text(station.frequency)
                            .font(.system(size: 14))
                            .foregroundColor(.textSecondary)

                        if station.isPopular {
                            Text("热门")
                                .font(.system(size: 11))
                                .padding(.horizontal, Spacing.s)
                                .padding(.vertical, 2)
                                .background(Color.violetPrimary.opacity(0.2))
                                .foregroundColor(.violetPrimary)
                                .clipShape(Capsule())
                        }
                    }
                }

                Spacer()

                // Check mark
                ZStack {
                    Circle()
                        .stroke(
                            isSelected ? Color.clear : Color.glassBorder,
                            lineWidth: 2
                        )
                        .frame(width: 28, height: 28)

                    if isSelected {
                        Circle()
                            .fill(ThemeGradients.playButton)
                            .frame(width: 28, height: 28)

                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(Spacing.m + 4)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isSelected ? Color.glassBackgroundSelected : Color.glassBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(
                        isSelected ? Color.glassBorderSelected : Color.glassBorder,
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(CardButtonStyle())
    }
}

// MARK: - Card Button Style
struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Station Option (深海银蓝风格 - for Settings)
struct StationOption: View {
    let station: Station
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.selection()
            action()
        }) {
            HStack(spacing: Spacing.m - 2) {
                // Icon - 使用本地图标或降级显示
                StationIconView(station: station, size: 48, cornerRadius: CornerRadius.medium - 2)

                // Info
                VStack(alignment: .leading, spacing: 2) {
                    Text(station.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.textPrimary)

                    Text(station.frequency)
                        .font(.system(size: 13))
                        .foregroundColor(.textSecondary)
                }

                Spacer()

                // Check
                ZStack {
                    Circle()
                        .stroke(
                            isSelected ? Color.clear : Color.glassBorder,
                            lineWidth: 2
                        )
                        .frame(width: 24, height: 24)

                    if isSelected {
                        Circle()
                            .fill(ThemeGradients.playButton)
                            .frame(width: 24, height: 24)

                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .padding(Spacing.m)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isSelected ? Color.glassBackgroundSelected : Color.glassBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(
                        isSelected ? Color.glassBorderSelected : Color.glassBorder,
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(CardButtonStyle())
    }
}

// MARK: - Current Station Display (深海银蓝风格 + iPad 适配)
struct CurrentStationDisplay: View {
    let station: Station
    let program: String
    var isPlaying: Bool = false
    var isFavorite: Bool = false
    var onIconTap: (() -> Void)? = nil  // 图标点击回调 - 用于触发电台选择器
    var onDoubleTap: (() -> Void)? = nil  // 双击回调 - 用于收藏
    var onPressChange: ((Bool) -> Void)? = nil  // 按压状态回调

    @State private var pulseAnimation = false
    @State private var showDialIndicator = false
    @State private var showFavoriteHeart = false  // 双击收藏动画
    @State private var heartAnimationPhase: Int = 0  // 爱心动画阶段

    // 首次引导提示
    @State private var hintOpacity: Double = 0

    // 刻度尺固定高度，避免布局跳动
    private var dialIndicatorHeight: CGFloat {
        isIPad ? 52 : 40
    }

    // iPad 尺寸适配
    private var iconSize: CGFloat {
        isIPad ? 180 : 136
    }

    private var badgeSize: CGFloat {
        isIPad ? 32 : 24
    }

    private var badgeInnerSize: CGFloat {
        isIPad ? 16 : 12
    }

    private var titleFont: Font {
        isIPad ? .system(size: 42, weight: .bold) : Typography.largeTitle
    }

    private var frequencyFont: Font {
        isIPad ? .system(size: 26, weight: .medium) : Typography.title
    }

    var body: some View {
        ZStack {
            // 主内容区域 - 使用 frame(maxWidth: .infinity) 确保水平居中
            VStack(spacing: isIPad ? Spacing.xxl : Spacing.xl) {
                // 可点击区域：图标 + 文字
                VStack(spacing: isIPad ? Spacing.xxl : Spacing.xl) {
                    // Large icon with live badge - 使用 overlay 确保完美居中
                    StationIconView(station: station, size: iconSize, cornerRadius: CornerRadius.xlarge, addShadow: true)
                        .overlay(alignment: .topTrailing) {
                            // Live badge - 右上角绿色脉冲徽章
                            ZStack {
                                Circle()
                                    .fill(Color.statusLive.opacity(0.2))
                                    .frame(width: badgeSize, height: badgeSize)
                                    .scaleEffect(pulseAnimation ? 1.4 : 1.0)
                                    .opacity(pulseAnimation ? 0.2 : 0.6)

                                Circle()
                                    .fill(Color.statusLive)
                                    .frame(width: badgeInnerSize, height: badgeInnerSize)

                                Circle()
                                    .stroke(Color.starryDeep, lineWidth: isIPad ? 3 : 2)
                                    .frame(width: badgeInnerSize, height: badgeInnerSize)
                            }
                            .offset(x: isIPad ? 12 : 8, y: isIPad ? -12 : -8)
                            .allowsHitTesting(false)  // 徽章不响应点击
                            .onAppear {
                                withAnimation(
                                    Animation
                                        .easeInOut(duration: 1.5)
                                        .repeatForever(autoreverses: true)
                                ) {
                                    pulseAnimation = true
                                }
                            }
                        }

                    // Station name and frequency - 完全居中
                    VStack(spacing: isIPad ? Spacing.l : Spacing.m) {
                        // Station name - 完全居中
                        Text(station.name)
                            .font(titleFont)
                            .foregroundColor(.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .center)

                        // Frequency with playing indicator - 声浪紧跟频率文字
                        HStack(spacing: isIPad ? Spacing.m : Spacing.s) {
                            Text(station.frequency)
                                .font(frequencyFont)
                                .foregroundColor(.textSecondary)

                            // 播放指示器紧跟在频率后面
                            if isPlaying {
                                AppleMusicIndicator(
                                    isPlaying: isPlaying,
                                    barCount: 3,
                                    barWidth: isIPad ? 4 : 3,
                                    barSpacing: isIPad ? 3 : 2,
                                    minHeight: isIPad ? 5 : 4,
                                    maxHeight: isIPad ? 16 : 12,
                                    color: .violetPrimary
                                )
                                .transition(.opacity.combined(with: .scale(scale: 0.8)))
                            }
                        }
                        .animation(.easeInOut(duration: 0.2), value: isPlaying)
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())  // 只有图标和文字区域可点击
                .onTapGesture(count: 2) {
                    // 双击收藏
                    if onDoubleTap != nil {
                        triggerFavoriteAnimation()
                        onDoubleTap?()
                    }
                }
                .onTapGesture(count: 1) {
                    // 单击打开电台选择器
                    if onIconTap != nil {
                        HapticFeedback.medium()
                        onIconTap?()
                    }
                }
                .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
                    onPressChange?(pressing)
                }, perform: {})

                // 频率刻度指示器 - 固定高度容器，避免布局跳动（不触发翻转）
                ZStack {
                    // 占位，保持固定高度
                    Color.clear
                        .frame(height: dialIndicatorHeight)

                    // 刻度尺内容
                    if showDialIndicator {
                        FrequencyDialIndicator(frequency: station.frequency)
                            .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    }
                }
                .frame(height: dialIndicatorHeight)

                // 底部引导提示 - 首次出现后淡出（不触发翻转）
                if onIconTap != nil {
                    HStack(spacing: Spacing.xs) {
                        Image(systemName: "hand.tap")
                            .font(.system(size: 11, weight: .medium))
                        Text("轻触切换电台，双击收藏，下拉搜索")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(.textTertiary)
                    .opacity(hintOpacity)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .frame(maxWidth: .infinity)

            // 优雅的双击收藏动画
            if showFavoriteHeart {
                FavoriteHeartAnimation(
                    isFavorite: isFavorite,
                    animationPhase: heartAnimationPhase
                )
            }
        }
        .onAppear {
            // 首次显示引导提示
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                withAnimation(.easeIn(duration: 0.5)) {
                    hintOpacity = 0.8
                }
            }
            // 3秒后淡出
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                withAnimation(.easeOut(duration: 1.0)) {
                    hintOpacity = 0
                }
            }
        }
        .onChange(of: station.id) { _, _ in
            // 切换电台时显示刻度指示器
            withAnimation(.easeOut(duration: 0.2)) {
                showDialIndicator = true
            }
            // 3秒后自动隐藏
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                withAnimation(.easeOut(duration: 0.3)) {
                    showDialIndicator = false
                }
            }
        }
    }

    // MARK: - 触发收藏动画
    private func triggerFavoriteAnimation() {
        // 震动反馈 - 使用成功反馈，更有仪式感
        HapticFeedback.success()

        // 重置动画状态
        heartAnimationPhase = 0
        showFavoriteHeart = true

        // 阶段1: 爱心弹出
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5, blendDuration: 0)) {
            heartAnimationPhase = 1
        }

        // 阶段2: 爱心保持 + 粒子散射
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                heartAnimationPhase = 2
            }
        }

        // 阶段3: 爱心缩小消失
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            withAnimation(.easeOut(duration: 0.25)) {
                heartAnimationPhase = 3
            }
        }

        // 完全隐藏
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            showFavoriteHeart = false
            heartAnimationPhase = 0
        }
    }
}

// MARK: - Favorite Heart Animation (优雅的爱心动画)
struct FavoriteHeartAnimation: View {
    let isFavorite: Bool
    let animationPhase: Int

    // 粒子数量
    private let particleCount = 8

    var body: some View {
        ZStack {
            // 爱心粒子散射效果
            ForEach(0..<particleCount, id: \.self) { index in
                HeartParticle(
                    index: index,
                    totalCount: particleCount,
                    isActive: animationPhase >= 2,
                    color: isFavorite ? .timerActive : .textSecondary
                )
            }

            // 主爱心图标
            ZStack {
                // 外发光
                if isFavorite && animationPhase >= 1 {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 100, weight: .medium))
                        .foregroundColor(.timerActive.opacity(0.3))
                        .blur(radius: 20)
                        .scaleEffect(heartScale * 1.2)
                }

                // 主爱心
                Image(systemName: isFavorite ? "heart.fill" : "heart.slash.fill")
                    .font(.system(size: 80, weight: .medium))
                    .foregroundStyle(
                        isFavorite
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: [.pink, .timerActive],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                              )
                            : AnyShapeStyle(Color.textSecondary)
                    )
                    .scaleEffect(heartScale)
                    .opacity(heartOpacity)
                    .rotationEffect(.degrees(heartRotation))
            }
        }
    }

    // 爱心缩放
    private var heartScale: CGFloat {
        switch animationPhase {
        case 0: return 0.3
        case 1: return 1.3  // 弹出时超过目标大小
        case 2: return 1.0  // 回弹到正常大小
        case 3: return 0.0  // 消失
        default: return 0
        }
    }

    // 爱心透明度
    private var heartOpacity: CGFloat {
        switch animationPhase {
        case 0: return 0
        case 1, 2: return 1.0
        case 3: return 0
        default: return 0
        }
    }

    // 爱心旋转（轻微摇摆）
    private var heartRotation: Double {
        switch animationPhase {
        case 1: return -5
        case 2: return 3
        default: return 0
        }
    }
}

// MARK: - Heart Particle (爱心粒子)
struct HeartParticle: View {
    let index: Int
    let totalCount: Int
    let isActive: Bool
    let color: Color

    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: particleSize, weight: .medium))
            .foregroundColor(color.opacity(isActive ? 0 : 0.8))
            .offset(x: isActive ? offsetX : 0, y: isActive ? offsetY : 0)
            .scaleEffect(isActive ? 0.3 : 0.8)
            .animation(
                .spring(response: 0.5, dampingFraction: 0.6)
                    .delay(Double(index) * 0.02),
                value: isActive
            )
    }

    // 粒子大小随机
    private var particleSize: CGFloat {
        CGFloat([12, 14, 16, 18][index % 4])
    }

    // 计算粒子散射方向
    private var angle: Double {
        (Double(index) / Double(totalCount)) * 2 * .pi
    }

    // 散射距离（带随机性）
    private var distance: CGFloat {
        CGFloat(60 + (index % 3) * 15)
    }

    private var offsetX: CGFloat {
        cos(angle) * distance
    }

    private var offsetY: CGFloat {
        sin(angle) * distance - 20  // 整体上移一点
    }
}

// MARK: - Icon Flip Button Style (3D 翻转效果)
/// Jony Ive 风格 - 深度整合的按钮动效
struct IconFlipButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .rotation3DEffect(
                .degrees(configuration.isPressed ? 8 : 0),
                axis: (x: 0.5, y: 1, z: 0),
                perspective: 0.5
            )
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Frequency Dial Indicator (频率刻度指示器 - 深海银蓝风格)
struct FrequencyDialIndicator: View {
    let frequency: String

    private let dialWidth: CGFloat = 160

    // 从频率字符串提取数值用于指针位置
    private var frequencyValue: CGFloat {
        // 提取数字部分，如 "FM 99.2" -> 99.2
        let numbers = frequency.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
        if let value = Double(numbers) {
            // 归一化到 0-1 范围 (假设FM频率范围 87-108)
            let normalized = (value / 10 - 87) / 21  // value/10 因为 "992" -> 99.2
            return CGFloat(max(0, min(1, normalized)))
        }
        return 0.5
    }

    var body: some View {
        VStack(spacing: 6) {
            // 刻度线
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(0..<21, id: \.self) { index in
                    Rectangle()
                        .fill(Color.violetPrimary.opacity(tickOpacity(for: index)))
                        .frame(width: tickWidth(for: index), height: tickHeight(for: index))

                    if index < 20 {
                        Spacer()
                    }
                }
            }
            .frame(width: dialWidth, height: 16)

            // 指针
            ZStack {
                // 指针轨道
                Rectangle()
                    .fill(Color.glassBorder)
                    .frame(width: dialWidth, height: 2)
                    .cornerRadius(1)

                // 指针
                HStack {
                    Circle()
                        .fill(Color.violetPrimary)
                        .frame(width: 10, height: 10)
                        .shadow(color: .violetPrimary.opacity(0.6), radius: 5)
                        .offset(x: (frequencyValue - 0.5) * (dialWidth - 10))
                }
            }
            .frame(width: dialWidth)
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: frequency)
    }

    // 刻度线高度：主刻度更高
    private func tickHeight(for index: Int) -> CGFloat {
        if index % 5 == 0 {
            return 12  // 主刻度
        } else {
            return 6   // 次刻度
        }
    }

    // 刻度线宽度
    private func tickWidth(for index: Int) -> CGFloat {
        if index % 5 == 0 {
            return 2   // 主刻度
        } else {
            return 1   // 次刻度
        }
    }

    // 刻度线透明度：靠近指针位置的更亮
    private func tickOpacity(for index: Int) -> Double {
        let tickPosition = CGFloat(index) / 20.0
        let distance = abs(tickPosition - frequencyValue)
        // 越靠近指针越亮
        return max(0.2, 0.8 - distance * 1.2)
    }
}

#Preview {
    ZStack {
        MinimalBackground()
        VStack(spacing: Spacing.l) {
            StationCard(
                station: Station.placeholder,
                isSelected: true,
                action: {}
            )

            StationCard(
                station: Station.placeholder,
                isSelected: false,
                action: {}
            )

            CurrentStationDisplay(
                station: Station.placeholder,
                program: "暂无电台"
            )
        }
        .padding()
    }
}
