import SwiftUI
import UIKit

// MARK: - 黄金比例常量
private enum GoldenRatio {
    static let minor: CGFloat = 0.382  // 38.2%
    static let major: CGFloat = 0.618  // 61.8%
}

// MARK: - 设备类型辅助
private var isIPad: Bool {
    UIDevice.current.userInterfaceIdiom == .pad
}

struct LandscapePlayerView: View {
    @EnvironmentObject var appState: AppState
    @State private var showTimerSheet = false
    @State private var dragOffset: CGFloat = 0
    @State private var isTransitioning = false
    @State private var showSwipeHint = true  // 滑动提示
    @State private var iconScale: CGFloat = 1.0
    @State private var iconOpacity: Double = 1.0

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景
                MinimalBackground(showGlow: true)

                // 主内容 - 黄金比例分区布局
                HStack(spacing: 0) {
                    // 左侧区域：大图标（38.2%）- 可滑动切换
                    leftSection(geometry: geometry)
                        .frame(width: geometry.size.width * GoldenRatio.minor)
                        .contentShape(Rectangle())
                        .gesture(stationSwipeGesture)

                    // 中间分隔线
                    dividerLine(geometry: geometry)

                    // 右侧区域：信息和控制（61.8%）- 不可滑动
                    rightSection(geometry: geometry)
                        .frame(width: geometry.size.width * GoldenRatio.major)
                }
            }
        }
        .sheet(isPresented: $showTimerSheet) {
            TimerSheet()
                .environmentObject(appState)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            // 5秒后隐藏滑动提示
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                withAnimation(.easeOut(duration: 0.5)) {
                    showSwipeHint = false
                }
            }
        }
    }

    // MARK: - 手势：左右滑动切换电台（仅左侧区域）
    private var stationSwipeGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = value.translation.width
                // 拖动时缩小图标
                let progress = min(abs(value.translation.width) / 100, 1)
                iconScale = 1 - progress * 0.15
                iconOpacity = 1 - progress * 0.3
            }
            .onEnded { value in
                let threshold: CGFloat = 50
                if value.translation.width < -threshold {
                    // 左滑：下一个电台
                    performStationSwitch(direction: .next)
                } else if value.translation.width > threshold {
                    // 右滑：上一个电台
                    performStationSwitch(direction: .previous)
                } else {
                    // 未达到阈值，恢复
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        dragOffset = 0
                        iconScale = 1.0
                        iconOpacity = 1.0
                    }
                }
            }
    }

    // MARK: - 切换电台动画
    private enum SwitchDirection {
        case next, previous
    }

    private func performStationSwitch(direction: SwitchDirection) {
        HapticFeedback.medium()

        // 隐藏滑动提示
        showSwipeHint = false

        // 第一阶段：图标滑出 + 淡出
        withAnimation(.easeIn(duration: 0.15)) {
            isTransitioning = true
            iconOpacity = 0
            iconScale = 0.8
            dragOffset = direction == .next ? -60 : 60
        }

        // 切换电台
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            if direction == .next {
                appState.nextStation()
            } else {
                appState.previousStation()
            }

            // 重置位置到另一侧
            dragOffset = direction == .next ? 60 : -60
            iconScale = 0.8

            // 第二阶段：图标滑入 + 淡入
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                dragOffset = 0
                iconOpacity = 1
                iconScale = 1.0
                isTransitioning = false
            }
        }
    }

    // MARK: - 左侧区域：大图标 + 滑动提示
    private func leftSection(geometry: GeometryProxy) -> some View {
        ZStack {
            // 图标
            LandscapeStationIcon(station: appState.currentStation, isPlaying: appState.isPlaying)
                .scaleEffect(iconScale)
                .opacity(iconOpacity)
                .offset(x: dragOffset * 0.5)

            // 滑动光效提示（5秒后消失）
            if showSwipeHint {
                SwipeHintView()
                    .offset(y: 90)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showSwipeHint)
    }

    // MARK: - 中间分隔线（柔和渐变）
    private func dividerLine(geometry: GeometryProxy) -> some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0),
                        Color.white.opacity(0.15),
                        Color.white.opacity(0.25),
                        Color.white.opacity(0.15),
                        Color.white.opacity(0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 3, height: geometry.size.height * 0.5)
            .blur(radius: 1)
    }

    // MARK: - 右侧区域：信息和控制（黄金比例 61.8%）- 居中对齐
    private func rightSection(geometry: GeometryProxy) -> some View {
        // iPad 尺寸适配
        let titleSize: CGFloat = isIPad ? 52 : 40
        let frequencySize: CGFloat = isIPad ? 30 : 24
        let titleHeight: CGFloat = isIPad ? 60 : 48
        let frequencyHeight: CGFloat = isIPad ? 38 : 30

        return VStack(alignment: .center, spacing: 0) {
            Spacer()

            // 电台名称 - 限制单行，超长自动缩小
            Text(appState.currentStation.name)
                .font(.system(size: titleSize, weight: .semibold))
                .foregroundColor(.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: .center)
                .frame(height: titleHeight)
                .opacity(isTransitioning ? 0.5 : 1)

            // 频率信息
            Text(appState.currentStation.frequency)
                .font(.system(size: frequencySize, weight: .medium))
                .foregroundColor(.textSecondary)
                .frame(height: frequencyHeight)
                .opacity(isTransitioning ? 0.5 : 1)

            Spacer()
                .frame(height: isIPad ? 20 : 14)

            // 波形动效区域
            LandscapeWaveformView(isPlaying: appState.isPlaying)
                .frame(height: isIPad ? 48 : 36)
                .opacity(isTransitioning ? 0.5 : 1)

            Spacer()
                .frame(height: isIPad ? 28 : 20)

            // 水平播放控制栏
            controlSection

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, isIPad ? 48 : 32)
        .animation(.easeInOut(duration: 0.2), value: isTransitioning)
    }

    // MARK: - 播放控制区域：水平排列
    private var controlSection: some View {
        // iPad 尺寸适配 - 两个按钮大小一致
        let buttonSize: CGFloat = isIPad ? 96 : 76
        let spacing: CGFloat = isIPad ? 56 : 44

        return HStack(spacing: spacing) {
            // 播放/暂停按钮
            LandscapePlayButton(
                isPlaying: appState.isPlaying,
                isLoading: appState.isLoading,
                size: buttonSize,
                action: {
                    HapticFeedback.heavy()
                    appState.togglePlayback()
                }
            )

            // 定时按钮（带进度环）
            LandscapeTimerButtonWithProgress(
                isActive: appState.sleepTimerMinutes > 0,
                progress: timerProgress,
                timerText: appState.sleepTimerMinutes > 0 ? appState.formattedSleepTimer : nil,
                size: buttonSize,
                action: {
                    HapticFeedback.medium()
                    showTimerSheet = true
                }
            )
        }
    }

    // 计算定时器进度 (0~1)
    private var timerProgress: CGFloat {
        guard appState.sleepTimerMinutes > 0 else { return 0 }
        // 假设最大定时时间为 120 分钟
        let maxMinutes: CGFloat = 120
        return min(CGFloat(appState.sleepTimerMinutes) / maxMinutes, 1.0)
    }

}

// MARK: - 滑动提示：光效轨道 (深海银蓝风格)
struct SwipeHintView: View {
    @State private var shimmerOffset: CGFloat = -1

    var body: some View {
        ZStack {
            // 轨道背景
            Capsule()
                .fill(Color.white.opacity(0.08))
                .frame(width: 80, height: 3)

            // 滑动光效 - 使用天际蓝
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.clear,
                            Color.violetPrimary.opacity(0.7),
                            Color.clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 28, height: 3)
                .offset(x: shimmerOffset * 40)
        }
        .onAppear {
            // 光效左右滑动动画
            withAnimation(
                .easeInOut(duration: 1.2)
                .repeatForever(autoreverses: true)
            ) {
                shimmerOffset = 1
            }
        }
    }
}

// MARK: - 横屏大图标组件 (深海银蓝风格 + iPad 适配)
struct LandscapeStationIcon: View {
    let station: Station
    var isPlaying: Bool = false

    // iPad 图标尺寸适配
    private var iconSize: CGFloat {
        isIPad ? 180 : 130
    }

    @State private var pulseAnimation = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            // 主图标
            Image(systemName: station.iconSystemName)
                .font(.system(size: iconSize, weight: .medium))
                .foregroundStyle(ThemeGradients.logo)  // 蓝色渐变
        }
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
}

// MARK: - 绿色脉冲指示灯
struct LiveIndicator: View {
    @State private var pulseAnimation = false

    var body: some View {
        ZStack {
            // 脉冲光晕
            Circle()
                .fill(Color.statusLive.opacity(0.3))
                .frame(width: 16, height: 16)
                .scaleEffect(pulseAnimation ? 1.8 : 1.0)
                .opacity(pulseAnimation ? 0 : 0.6)

            // 主指示灯
            Circle()
                .fill(Color.statusLive)
                .frame(width: 8, height: 8)
                .shadow(color: .statusLive.opacity(0.8), radius: 5)
        }
        .onAppear {
            withAnimation(
                Animation
                    .easeInOut(duration: 1.5)
                    .repeatForever(autoreverses: false)
            ) {
                pulseAnimation = true
            }
        }
    }
}

// MARK: - 横屏播放按钮 (深海银蓝风格，与首页一致)
struct LandscapePlayButton: View {
    let isPlaying: Bool
    var isLoading: Bool = false
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                // 背景 - 渐变色
                Circle()
                    .fill(ThemeGradients.playButton)
                    .frame(width: size, height: size)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.2), lineWidth: 1.5)
                    )

                // 高光
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.3),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .frame(width: size, height: size)

                // 图标或加载指示器
                if isLoading {
                    // 加载时显示旋转指示器
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.3)
                } else {
                    // 正常图标
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: size * 0.38, weight: .semibold))
                        .foregroundColor(.white)
                        .offset(x: isPlaying ? 0 : size * 0.04)
                }
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(ControlButtonStyle())
        .disabled(isLoading)
    }
}

// MARK: - 横屏定时按钮 (圆形版本 - 保留兼容)
struct LandscapeTimerButton: View {
    let isActive: Bool
    let timerText: String?
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                // 背景 - 毛玻璃效果
                Circle()
                    .fill(isActive ? Color.glassBackgroundSelected : Color.glassBackground)
                    .frame(width: size, height: size)
                    .overlay(
                        Circle()
                            .stroke(
                                isActive ? Color.glassBorderSelected : Color.glassBorder,
                                lineWidth: isActive ? 2.5 : 1.5
                            )
                    )
                    .shadow(
                        color: isActive ? .timerActive.opacity(0.4) : .clear,
                        radius: 20,
                        y: 6
                    )

                // 内容
                VStack(spacing: 4) {
                    Image(systemName: "timer")
                        .font(.system(size: size * 0.28, weight: .medium))
                        .foregroundColor(isActive ? .timerActive : .textSecondary)

                    if let text = timerText {
                        Text(text)
                            .font(.system(size: size * 0.14, weight: .semibold))
                            .foregroundColor(.timerActive)
                    }
                }
            }
        }
        .buttonStyle(ControlButtonStyle())
    }
}

// MARK: - 横屏垂直胶囊定时按钮 (设计感升级版)
struct LandscapeCapsuleTimerButton: View {
    let isActive: Bool
    let timerText: String?
    let width: CGFloat
    let height: CGFloat
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            ZStack {
                // 背景 - 垂直胶囊 + 渐变边框
                Capsule()
                    .fill(
                        isActive
                            ? Color.timerActive.opacity(0.12)
                            : Color.white.opacity(0.06)
                    )
                    .frame(width: width, height: height)
                    .overlay(
                        Capsule()
                            .stroke(
                                isActive
                                    ? LinearGradient(
                                        colors: [
                                            Color.timerActive.opacity(0.8),
                                            Color.timerActive.opacity(0.4)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                      )
                                    : LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.2),
                                            Color.white.opacity(0.08)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                      ),
                                lineWidth: isActive ? 2 : 1.5
                            )
                    )
                    .shadow(
                        color: isActive ? .timerActive.opacity(0.35) : .clear,
                        radius: 16,
                        y: 4
                    )

                // 内容 - 垂直排列
                VStack(spacing: isActive ? 6 : 8) {
                    // 图标
                    Image(systemName: isActive ? "timer" : "moon.zzz")
                        .font(.system(size: width * 0.42, weight: .medium))
                        .foregroundStyle(
                            isActive
                                ? AnyShapeStyle(Color.timerActive)
                                : AnyShapeStyle(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.7),
                                            Color.white.opacity(0.4)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                  )
                        )
                        .symbolEffect(.pulse, options: .repeating, isActive: isActive)

                    // 倒计时文字 (仅激活时显示)
                    if let text = timerText {
                        Text(text)
                            .font(.system(size: width * 0.26, weight: .bold, design: .rounded))
                            .foregroundColor(.timerActive)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
            }
            .scaleEffect(isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isPressed)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

// MARK: - 横屏波形动效组件
struct LandscapeWaveformView: View {
    let isPlaying: Bool

    private let barCount = 7
    private let barSpacing: CGFloat = isIPad ? 6 : 4
    private let barWidth: CGFloat = isIPad ? 5 : 3.5

    var body: some View {
        HStack(spacing: barSpacing) {
            ForEach(0..<barCount, id: \.self) { index in
                WaveformBar(
                    isPlaying: isPlaying,
                    index: index,
                    barWidth: barWidth
                )
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 单个波形条
private struct WaveformBar: View {
    let isPlaying: Bool
    let index: Int
    let barWidth: CGFloat

    @State private var animatedHeight: CGFloat = 0.2

    private var minHeight: CGFloat { isIPad ? 8 : 6 }
    private var maxHeight: CGFloat { isIPad ? 40 : 28 }

    // 每个条的基础高度比例（中间高两边低，形成波形）
    private var baseRatio: CGFloat {
        let center = 3.0
        let distance = abs(CGFloat(index) - center)
        return 1.0 - (distance * 0.15)
    }

    var body: some View {
        RoundedRectangle(cornerRadius: barWidth / 2)
            .fill(
                LinearGradient(
                    colors: [
                        Color.violetPrimary.opacity(0.9),
                        Color.violetPrimary.opacity(0.5)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: barWidth, height: currentHeight)
            .shadow(color: Color.violetPrimary.opacity(isPlaying ? 0.5 : 0), radius: 4, y: 2)
            .animation(
                isPlaying
                    ? Animation
                        .easeInOut(duration: Double.random(in: 0.3...0.6))
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.08)
                    : .easeOut(duration: 0.3),
                value: animatedHeight
            )
            .onAppear {
                if isPlaying {
                    startAnimation()
                }
            }
            .onChange(of: isPlaying) { _, newValue in
                if newValue {
                    startAnimation()
                } else {
                    stopAnimation()
                }
            }
    }

    private var currentHeight: CGFloat {
        let height = minHeight + (maxHeight - minHeight) * animatedHeight * baseRatio
        return max(minHeight, height)
    }

    private func startAnimation() {
        animatedHeight = CGFloat.random(in: 0.5...1.0)

        // 持续随机变化
        Timer.scheduledTimer(withTimeInterval: Double.random(in: 0.3...0.6), repeats: true) { timer in
            if isPlaying {
                withAnimation(.easeInOut(duration: Double.random(in: 0.2...0.5))) {
                    animatedHeight = CGFloat.random(in: 0.3...1.0)
                }
            } else {
                timer.invalidate()
            }
        }
    }

    private func stopAnimation() {
        withAnimation(.easeOut(duration: 0.4)) {
            animatedHeight = 0.2
        }
    }
}

// MARK: - 带进度环的定时按钮
struct LandscapeTimerButtonWithProgress: View {
    let isActive: Bool
    let progress: CGFloat  // 0~1
    let timerText: String?
    let size: CGFloat
    let action: () -> Void

    @State private var rotationAngle: Double = 0

    var body: some View {
        Button(action: action) {
            ZStack {
                // 背景圆环轨道
                Circle()
                    .stroke(
                        Color.white.opacity(0.1),
                        lineWidth: isActive ? 4 : 3
                    )
                    .frame(width: size, height: size)

                // 进度环（仅激活时显示）
                if isActive {
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            AngularGradient(
                                colors: [
                                    Color.timerActive.opacity(0.3),
                                    Color.timerActive,
                                    Color.timerActive.opacity(0.8)
                                ],
                                center: .center,
                                startAngle: .degrees(-90),
                                endAngle: .degrees(270)
                            ),
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: size, height: size)
                        .rotationEffect(.degrees(-90))
                        .shadow(color: Color.timerActive.opacity(0.6), radius: 6)
                }

                // 内部填充背景
                Circle()
                    .fill(isActive ? Color.glassBackgroundSelected : Color.glassBackground)
                    .frame(width: size - 10, height: size - 10)
                    .overlay(
                        Circle()
                            .stroke(
                                isActive ? Color.glassBorderSelected.opacity(0.5) : Color.glassBorder.opacity(0.3),
                                lineWidth: 1
                            )
                    )

                // 内容
                VStack(spacing: 2) {
                    Image(systemName: isActive ? "timer" : "moon.zzz")
                        .font(.system(size: size * 0.26, weight: .medium))
                        .foregroundColor(isActive ? .timerActive : .textSecondary)
                        .symbolEffect(.pulse, options: .repeating, isActive: isActive)

                    if let text = timerText {
                        Text(text)
                            .font(.system(size: size * 0.15, weight: .bold, design: .rounded))
                            .foregroundColor(.timerActive)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(ControlButtonStyle())
    }
}

#Preview(traits: .landscapeLeft) {
    LandscapePlayerView()
        .environmentObject(AppState())
}
