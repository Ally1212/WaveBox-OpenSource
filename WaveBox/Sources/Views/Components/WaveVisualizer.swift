import SwiftUI

// MARK: - Wave Bar Style
enum WaveBarStyle {
    case classic    // 紫粉渐变
    case minimal    // 琥珀色
}

// MARK: - Wave Bar
struct WaveBar: View {
    let maxHeight: CGFloat
    let animationDuration: Double
    let delay: Double
    let isPlaying: Bool
    var style: WaveBarStyle = .classic
    var barWidth: CGFloat = 3.5

    @State private var animate = false

    private var barGradient: LinearGradient {
        switch style {
        case .classic:
            return LinearGradient(
                colors: [
                    .purpleGlow.opacity(0.85),
                    .pinkGlow.opacity(0.85)
                ],
                startPoint: .bottom,
                endPoint: .top
            )
        case .minimal:
            return LinearGradient(
                colors: [
                    .minimalAccent.opacity(0.9),
                    .minimalAccent.opacity(0.4)
                ],
                startPoint: .bottom,
                endPoint: .top
            )
        }
    }

    var body: some View {
        RoundedRectangle(cornerRadius: barWidth / 2)
            .fill(barGradient)
            .frame(width: barWidth, height: animate && isPlaying ? maxHeight : 12)
            .animation(
                isPlaying ?
                Animation
                    .easeInOut(duration: animationDuration)
                    .repeatForever(autoreverses: true)
                    .delay(delay)
                : .easeOut(duration: 0.3),
                value: animate
            )
            .onAppear {
                animate = true
            }
            .onChange(of: isPlaying) { _, _ in
                // Reset animation when playback state changes
                animate = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    animate = true
                }
            }
    }
}

// MARK: - Bar Configuration (预生成的波形条配置)
struct BarConfig: Identifiable {
    let id: Int
    let maxHeight: CGFloat
    let animationDuration: Double
    let delay: Double
}

// MARK: - Wave Visualizer
struct WaveVisualizer: View {
    let barCount: Int
    let isPlaying: Bool
    let opacity: Double
    var style: WaveBarStyle = .classic
    var barWidth: CGFloat = 3.5
    var spacing: CGFloat = 5

    // 预生成的波形条配置，避免每次渲染重新生成随机值
    @State private var barConfigs: [BarConfig] = []

    init(
        barCount: Int = 40,
        isPlaying: Bool = true,
        opacity: Double = 0.5,
        style: WaveBarStyle = .classic,
        barWidth: CGFloat = 3.5,
        spacing: CGFloat = 5
    ) {
        self.barCount = barCount
        self.isPlaying = isPlaying
        self.opacity = opacity
        self.style = style
        self.barWidth = barWidth
        self.spacing = spacing
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: spacing) {
            ForEach(barConfigs) { config in
                WaveBar(
                    maxHeight: config.maxHeight,
                    animationDuration: config.animationDuration,
                    delay: config.delay,
                    isPlaying: isPlaying,
                    style: style,
                    barWidth: barWidth
                )
            }
        }
        .opacity(opacity)
        .onAppear {
            if barConfigs.isEmpty {
                generateBarConfigs()
            }
        }
    }

    /// 一次性生成所有波形条的配置
    private func generateBarConfigs() {
        barConfigs = (0..<barCount).map { index in
            BarConfig(
                id: index,
                maxHeight: CGFloat.random(in: 20...55),
                animationDuration: Double.random(in: 1.0...1.8),
                delay: Double.random(in: 0...1.0)
            )
        }
    }
}

// MARK: - Minimal Wave Visualizer (Apple Music 风格 - 3根竖条随机振荡)
struct MinimalWaveVisualizer: View {
    let isPlaying: Bool

    var body: some View {
        AppleMusicIndicator(isPlaying: isPlaying)
    }
}

// MARK: - Apple Music Style Indicator (Apple Music 风格播放指示器)
struct AppleMusicIndicator: View {
    let isPlaying: Bool
    var barCount: Int = 3
    var barWidth: CGFloat = 4
    var barSpacing: CGFloat = 3
    var minHeight: CGFloat = 4
    var maxHeight: CGFloat = 20
    var color: Color = .minimalAccent

    var body: some View {
        HStack(alignment: .bottom, spacing: barSpacing) {
            ForEach(0..<barCount, id: \.self) { index in
                AppleMusicBar(
                    isPlaying: isPlaying,
                    barWidth: barWidth,
                    minHeight: minHeight,
                    maxHeight: maxHeight,
                    color: color,
                    animationDelay: Double(index) * 0.1
                )
            }
        }
        .frame(height: maxHeight)
    }
}

// MARK: - Apple Music Bar (单根竖条 - 随机振荡)
struct AppleMusicBar: View {
    let isPlaying: Bool
    let barWidth: CGFloat
    let minHeight: CGFloat
    let maxHeight: CGFloat
    let color: Color
    let animationDelay: Double

    @State private var currentHeight: CGFloat = 4
    @State private var oscillationTask: Task<Void, Never>?

    var body: some View {
        RoundedRectangle(cornerRadius: barWidth / 2)
            .fill(color)
            .frame(width: barWidth, height: currentHeight)
            .onAppear {
                currentHeight = minHeight
                if isPlaying {
                    startOscillation()
                }
            }
            .onChange(of: isPlaying) { _, newValue in
                if newValue {
                    startOscillation()
                } else {
                    stopOscillation()
                }
            }
            .onDisappear {
                // 确保 Task 在视图消失时被取消，防止内存泄漏
                oscillationTask?.cancel()
                oscillationTask = nil
            }
    }

    private func startOscillation() {
        // 先取消旧的 Task
        oscillationTask?.cancel()
        oscillationTask = nil

        // 使用 Task 替代 Timer，更好地管理生命周期
        oscillationTask = Task { @MainActor in
            // 初始延迟，错开各竖条动画
            try? await Task.sleep(nanoseconds: UInt64(animationDelay * 1_000_000_000))

            // 持续振荡直到 Task 被取消
            while !Task.isCancelled && isPlaying {
                oscillateOnce()
                // 随机间隔
                let interval = 0.3 + Double.random(in: 0...0.2)
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            }
        }
    }

    private func oscillateOnce() {
        // 确保正在播放
        guard isPlaying else { return }
        let targetHeight = CGFloat.random(in: minHeight...maxHeight)
        let duration = Double.random(in: 0.15...0.35)

        withAnimation(.easeInOut(duration: duration)) {
            currentHeight = targetHeight
        }
    }

    private func stopOscillation() {
        oscillationTask?.cancel()
        oscillationTask = nil
        withAnimation(.easeOut(duration: 0.3)) {
            currentHeight = minHeight
        }
    }
}

// MARK: - Vintage Dial Wave Visualizer (复古电台仪表盘风格)
struct VintageDialWaveVisualizer: View {
    let isPlaying: Bool
    var sideBarCount: Int = 8  // 每侧竖条数量
    var barWidth: CGFloat = 3.5
    var spacing: CGFloat = 5

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            // 左侧波形
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(0..<sideBarCount, id: \.self) { index in
                    DialWaveBar(
                        maxHeight: heightForPosition(index, total: sideBarCount),
                        animationDuration: durationForPosition(index, total: sideBarCount),
                        isPlaying: isPlaying,
                        barWidth: barWidth,
                        opacity: opacityForIndex(index, total: sideBarCount)
                    )
                }
            }

            // 中央指针
            CentralNeedle(isPlaying: isPlaying)
                .padding(.horizontal, spacing + 4)

            // 右侧波形 (镜像)
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(0..<sideBarCount, id: \.self) { index in
                    let mirrorIndex = sideBarCount - 1 - index
                    DialWaveBar(
                        maxHeight: heightForPosition(mirrorIndex, total: sideBarCount),
                        animationDuration: durationForPosition(mirrorIndex, total: sideBarCount),
                        isPlaying: isPlaying,
                        barWidth: barWidth,
                        opacity: opacityForIndex(mirrorIndex, total: sideBarCount)
                    )
                }
            }
        }
    }

    // 从外到内高度递增 (波形包络线)
    private func heightForPosition(_ index: Int, total: Int) -> CGFloat {
        let normalizedIndex = Double(index) / Double(total - 1)
        // 外侧低(18)，内侧高(40)
        let baseHeight = 18 + normalizedIndex * 22
        return CGFloat(baseHeight)
    }

    // 统一动画时长，不同相位
    private func durationForPosition(_ index: Int, total: Int) -> Double {
        // 基础时长 + 轻微变化，让波形更有层次
        return 0.8 + Double(index % 3) * 0.15
    }

    // 从中央向两侧透明度衰减
    private func opacityForIndex(_ index: Int, total: Int) -> Double {
        let normalizedIndex = Double(index) / Double(total - 1)
        // 从外侧(0.35)到内侧(0.85)
        return 0.35 + normalizedIndex * 0.5
    }
}

// MARK: - Central Needle (中央指针)
struct CentralNeedle: View {
    let isPlaying: Bool
    @State private var height: CGFloat = 30
    @State private var glowOpacity: Double = 0.4

    var body: some View {
        VStack(spacing: 0) {
            // 顶部圆点 + 光晕
            ZStack {
                // 光晕
                Circle()
                    .fill(Color.minimalAccent.opacity(glowOpacity))
                    .frame(width: 14, height: 14)
                    .blur(radius: 4)

                // 圆点
                Circle()
                    .fill(Color.white)
                    .frame(width: 6, height: 6)
            }

            // 指针主体
            RoundedRectangle(cornerRadius: 1.5)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: "FBBF24"),
                            Color(hex: "F59E0B")
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 3, height: height)
        }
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

    private func startAnimation() {
        withAnimation(
            Animation
                .spring(response: 0.4, dampingFraction: 0.6)
                .repeatForever(autoreverses: true)
        ) {
            height = 38
            glowOpacity = 0.7
        }
    }

    private func stopAnimation() {
        withAnimation(.easeOut(duration: 0.3)) {
            height = 25
            glowOpacity = 0.3
        }
    }
}

// MARK: - Dial Wave Bar (仪表盘波形竖条)
struct DialWaveBar: View {
    let maxHeight: CGFloat
    let animationDuration: Double
    let isPlaying: Bool
    var barWidth: CGFloat = 3.5
    var opacity: Double = 0.8

    @State private var currentHeight: CGFloat = 8

    var body: some View {
        RoundedRectangle(cornerRadius: barWidth / 2)
            .fill(
                LinearGradient(
                    colors: [
                        Color.minimalAccent.opacity(0.95),
                        Color.minimalAccent.opacity(0.5)
                    ],
                    startPoint: .bottom,
                    endPoint: .top
                )
            )
            .frame(width: barWidth, height: currentHeight)
            .opacity(opacity)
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

    private func startAnimation() {
        // 初始随机相位
        currentHeight = CGFloat.random(in: 8...maxHeight * 0.6)

        withAnimation(
            Animation
                .easeInOut(duration: animationDuration)
                .repeatForever(autoreverses: true)
        ) {
            currentHeight = maxHeight
        }
    }

    private func stopAnimation() {
        withAnimation(.easeOut(duration: 0.4)) {
            currentHeight = 8
        }
    }
}

// MARK: - Full Width Wave Visualizer
struct FullWidthWaveVisualizer: View {
    let isPlaying: Bool

    @State private var barConfigs: [BarConfig] = []
    @State private var lastBarCount: Int = 0

    var body: some View {
        GeometryReader { geometry in
            let barCount = Int(geometry.size.width / 8)

            HStack(alignment: .bottom, spacing: 4) {
                ForEach(barConfigs) { config in
                    WaveBar(
                        maxHeight: config.maxHeight,
                        animationDuration: config.animationDuration,
                        delay: config.delay,
                        isPlaying: isPlaying
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .onAppear {
                if barConfigs.isEmpty || lastBarCount != barCount {
                    generateConfigs(count: barCount)
                }
            }
            .onChange(of: barCount) { _, newCount in
                if newCount != lastBarCount {
                    generateConfigs(count: newCount)
                }
            }
        }
        .opacity(0.4)
    }

    private func generateConfigs(count: Int) {
        lastBarCount = count
        barConfigs = (0..<count).map { index in
            BarConfig(
                id: index,
                maxHeight: CGFloat.random(in: 15...50),
                animationDuration: Double.random(in: 0.8...1.5),
                delay: Double.random(in: 0...1.2)
            )
        }
    }
}

// MARK: - Ring Pulse Animation
struct RingPulse: View {
    let delay: Double
    @State private var animate = false

    var body: some View {
        Circle()
            .stroke(Color.purpleGlow.opacity(0.25), lineWidth: 2)  // 从0.3降低到0.25
            .scaleEffect(animate ? 1.4 : 1)   // 从1.5减少到1.4，脉冲范围更小
            .opacity(animate ? 0 : 0.6)       // 从0.8降低到0.6
            .animation(
                Animation
                    .easeOut(duration: 2.5)   // 从2增加到2.5，更缓慢
                    .repeatForever(autoreverses: false)
                    .delay(delay),
                value: animate
            )
            .onAppear {
                animate = true
            }
    }
}

// MARK: - Play Button with Pulse
struct PlayButtonWithPulse: View {
    let isPlaying: Bool
    let size: CGFloat
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        ZStack {
            // Pulse rings - 减少数量，增加间隔
            if isPlaying {
                ForEach(0..<2, id: \.self) { index in  // 从3减少到2
                    RingPulse(delay: Double(index) * 0.8)  // 从0.5增加到0.8
                        .frame(width: size, height: size)
                }
            }

            // Main button
            Button(action: action) {
                ZStack {
                    Circle()
                        .fill(ThemeGradients.playButton)
                        .frame(width: size, height: size)
                        .shadow(
                            color: .purpleGlow.opacity(isPlaying ? 0.4 : 0.3),  // 从0.5调整
                            radius: isPlaying ? 24 : 16  // 从30/20调整
                        )

                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: size * 0.35, weight: .semibold))
                        .foregroundColor(.white)
                        .offset(x: isPlaying ? 0 : size * 0.05)
                }
            }
            .buttonStyle(PlayButtonStyle())
            .scaleEffect(isPressed ? 0.95 : 1)
        }
        .animation(.easeInOut(duration: 0.2), value: isPressed)
    }
}

// MARK: - Play Button Style
struct PlayButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    ZStack {
        AnimatedBackground()
        VStack {
            PlayButtonWithPulse(isPlaying: true, size: 120) {}
            Spacer().frame(height: 100)
            WaveVisualizer(barCount: 40, isPlaying: true)
                .frame(height: 60)
        }
    }
}
