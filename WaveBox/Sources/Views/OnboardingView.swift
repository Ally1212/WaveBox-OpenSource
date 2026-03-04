import SwiftUI

// MARK: - Onboarding Page Model
enum OnboardingPage: Int, CaseIterable {
    case welcome = 0
    case pureExperience
    case metalDesign
    case landscapeMode
    case selectStation

    var title: String {
        switch self {
        case .welcome: return "WaveBox"
        case .pureExperience: return "纯净收听"
        case .metalDesign: return "精工质感"
        case .landscapeMode: return "横屏模式"
        case .selectStation: return "选择电台"
        }
    }

    var subtitle: String {
        switch self {
        case .welcome: return "你的专属电台"
        case .pureExperience: return "无干扰，不打断"
        case .metalDesign: return "钛金属拟物设计"
        case .landscapeMode: return "横屏享受，沉浸收听"
        case .selectStation: return "开始你的收听之旅"
        }
    }
}

// MARK: - Rich Onboarding View
struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentPage: OnboardingPage = .welcome
    @State private var selectedStation: Station?
    @State private var showContent = false
    @State private var pageTransitionDirection: Int = 0 // -1: left, 0: none, 1: right
    @State private var visitedPages: Set<OnboardingPage> = [.welcome] // 追踪已访问页面
    @State private var isTransitioning = false // 防止重复点击

    init() {
        _selectedStation = State(initialValue: Station.defaultStations.first ?? Station.placeholder)
    }

    var body: some View {
        ZStack {
            // 星空背景
            MinimalBackground()

            VStack(spacing: 0) {
                // 内容区域 - 禁用滑动手势，只通过按钮控制
                TabView(selection: $currentPage) {
                    ForEach(OnboardingPage.allCases, id: \.self) { page in
                        pageContent(for: page)
                            .tag(page)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .disabled(isTransitioning) // 过渡期间禁用交互
                .gesture(DragGesture()) // 禁用滑动手势
                .onChange(of: currentPage) { oldPage, newPage in
                    HapticFeedback.selection()
                    // 标记页面为已访问
                    visitedPages.insert(newPage)
                }

                // 底部按钮区
                bottomSection
                    .padding(.bottom, Spacing.xxl)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8).delay(0.2)) {
                showContent = true
            }
        }
    }

    // MARK: - Page Content
    @ViewBuilder
    private func pageContent(for page: OnboardingPage) -> some View {
        let isFirstVisit = !visitedPages.contains(page)

        switch page {
        case .welcome:
            WelcomePage(showContent: showContent)
        case .pureExperience:
            PureExperiencePage(isFirstVisit: isFirstVisit)
        case .metalDesign:
            MetalDesignPage(isFirstVisit: isFirstVisit)
        case .landscapeMode:
            LandscapeModePage(isFirstVisit: isFirstVisit)
        case .selectStation:
            SelectStationPage(
                selectedStation: $selectedStation,
                stations: appState.stations,
                isFirstVisit: isFirstVisit
            )
        }
    }

    // MARK: - Bottom Section
    private var bottomSection: some View {
        VStack(spacing: Spacing.m) {
            if currentPage == .selectStation {
                // 开始按钮
                OnboardingPrimaryButton(
                    title: "开始收听",
                    icon: "arrow.right",
                    isEnabled: selectedStation != nil,
                    action: startListening
                )
                .padding(.horizontal, Spacing.l)
            }
        }
    }

    // MARK: - Actions
    private func nextPage() {
        // 防止重复点击
        guard !isTransitioning else { return }
        isTransitioning = true

        // 先标记下一页为已访问（在切换前）
        if let nextIndex = OnboardingPage.allCases.firstIndex(of: currentPage),
           nextIndex + 1 < OnboardingPage.allCases.count {
            let nextPage = OnboardingPage.allCases[nextIndex + 1]
            visitedPages.insert(nextPage)

            withAnimation(.easeInOut(duration: 0.3)) {
                currentPage = nextPage
            }
        }

        // 延迟解除过渡锁定
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            isTransitioning = false
        }
    }

    private func startListening() {
        guard let station = selectedStation else { return }
        HapticFeedback.heavy()
        appState.selectStation(station)
        appState.completeOnboarding()
    }
}

// MARK: - Welcome Page (优化版)
struct WelcomePage: View {
    let showContent: Bool
    @State private var titleOffset: CGFloat = 40
    @State private var floatOffset: CGFloat = 0
    @State private var glowIntensity: Double = 0.3
    @State private var rotationAngle: Double = 0

    var body: some View {
        VStack(spacing: Spacing.xxl) {
            Spacer()

            // 收音机图标 - 纯净动画
            ZStack {
                // 底部光晕
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: "B8B9BB").opacity(glowIntensity),
                                Color(hex: "B8B9BB").opacity(glowIntensity * 0.5),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 30,
                            endRadius: 100
                        )
                    )
                    .frame(width: 200, height: 200)
                    .blur(radius: 30)

                // 收音机图标
                Image(systemName: "radio.fill")
                    .font(.system(size: 90, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "F0F1F3"), Color(hex: "9A9B9D")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color(hex: "B8B9BB").opacity(0.4), radius: 25, y: 10)
                    .offset(y: floatOffset)
                    .rotation3DEffect(
                        .degrees(rotationAngle),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.5
                    )
                    .scaleEffect(showContent ? 1 : 0.3)
                    .opacity(showContent ? 1 : 0)
            }
            .animation(.spring(response: 0.8, dampingFraction: 0.6), value: showContent)

            // 文字区域
            VStack(spacing: Spacing.m) {
                // 标题
                Text("WaveBox")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "F0F1F3"), Color(hex: "B8B9BB")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color(hex: "B8B9BB").opacity(0.2), radius: 10, y: 4)
                    .offset(y: showContent ? 0 : titleOffset)
                    .opacity(showContent ? 1 : 0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.2), value: showContent)

                // 副标题
                Text("你的专属电台")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.textPrimary)
                    .padding(.horizontal, Spacing.l)
                    .padding(.vertical, Spacing.s)
                    .background(
                        Capsule()
                            .fill(Color(hex: "848789").opacity(0.15))
                            .overlay(
                                Capsule()
                                    .stroke(Color(hex: "B8B9BB").opacity(0.2), lineWidth: 1)
                            )
                    )
                    .opacity(showContent ? 1 : 0)
                    .animation(.easeOut(duration: 0.5).delay(0.4), value: showContent)
            }

            Spacer()
            Spacer()
        }
        .onAppear {
            // 悬浮动画
            withAnimation(
                .easeInOut(duration: 2.5)
                    .repeatForever(autoreverses: true)
            ) {
                floatOffset = -8
            }

            // 光晕呼吸
            withAnimation(
                .easeInOut(duration: 3)
                    .repeatForever(autoreverses: true)
            ) {
                glowIntensity = 0.5
            }

            // 微妙3D旋转
            withAnimation(
                .easeInOut(duration: 4)
                    .repeatForever(autoreverses: true)
            ) {
                rotationAngle = 8
            }
        }
    }
}

// MARK: - Pure Experience Page (简洁有趣版)
struct PureExperiencePage: View {
    let isFirstVisit: Bool

    @State private var showElements: Bool
    @State private var iconScale: CGFloat = 0.5
    @State private var iconRotation: Double = -30
    @State private var showRipple1 = false
    @State private var showRipple2 = false
    @State private var showRipple3 = false
    @State private var showTags = false
    @State private var floatOffset: CGFloat = 0
    @State private var isVisible = false

    init(isFirstVisit: Bool) {
        self.isFirstVisit = isFirstVisit
        _showElements = State(initialValue: !isFirstVisit)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // 主视觉区 - 大耳机图标 + 涟漪动画
            ZStack {
                // 涟漪效果 - 白色
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(Color.white.opacity(0.2), lineWidth: 2)
                        .frame(width: 120 + CGFloat(index) * 60, height: 120 + CGFloat(index) * 60)
                        .scaleEffect(rippleScale(for: index))
                        .opacity(rippleOpacity(for: index))
                }

                // 光晕背景 - 白色
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.1), Color.clear],
                            center: .center,
                            startRadius: 30,
                            endRadius: 100
                        )
                    )
                    .frame(width: 200, height: 200)
                    .blur(radius: 20)

                // 耳机图标
                Image(systemName: "headphones")
                    .font(.system(size: 90, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "F0F1F3"), Color(hex: "9A9B9D")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color.white.opacity(0.2), radius: 20, y: 10)
                    .scaleEffect(iconScale)
                    .rotationEffect(.degrees(iconRotation))
                    .offset(y: floatOffset)
            }
            .frame(height: 250)

            Spacer()
                .frame(height: 40)

            // 标题
            VStack(spacing: 12) {
                Text("纯净收听")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "F0F1F3"), Color(hex: "B8B9BB")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                Text("无广告 · 无干扰 · 完全免费")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.textSecondary)
            }
            .opacity(showElements ? 1 : 0)
            .offset(y: showElements ? 0 : 20)

            Spacer()
                .frame(height: 30)

            // 特性标签 - 横排
            HStack(spacing: 12) {
                PureFeatureTag(icon: "sparkles", text: "无广告", delay: 0, show: showTags)
                PureFeatureTag(icon: "moon.stars.fill", text: "无干扰", delay: 0.15, show: showTags)
                PureFeatureTag(icon: "heart.fill", text: "免费", delay: 0.3, show: showTags)
            }

            Spacer()
            Spacer()
        }
        .onAppear {
            isVisible = true

            guard isFirstVisit else {
                iconScale = 1.0
                iconRotation = 0
                showTags = true
                startFloatingAnimation()
                startRippleAnimation()
                return
            }

            // 图标入场动画
            withAnimation(.spring(response: 0.8, dampingFraction: 0.6)) {
                showElements = true
                iconScale = 1.0
                iconRotation = 0
            }

            // 涟漪动画
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                guard isVisible else { return }
                startRippleAnimation()
            }

            // 悬浮动画
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                guard isVisible else { return }
                startFloatingAnimation()
            }

            // 标签出现
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                guard isVisible else { return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                    showTags = true
                }
                HapticFeedback.light()
            }
        }
        .onDisappear {
            isVisible = false
        }
    }

    private func rippleScale(for index: Int) -> CGFloat {
        switch index {
        case 0: return showRipple1 ? 1.5 : 1.0
        case 1: return showRipple2 ? 1.5 : 1.0
        case 2: return showRipple3 ? 1.5 : 1.0
        default: return 1.0
        }
    }

    private func rippleOpacity(for index: Int) -> Double {
        switch index {
        case 0: return showRipple1 ? 0 : 0.4
        case 1: return showRipple2 ? 0 : 0.3
        case 2: return showRipple3 ? 0 : 0.2
        default: return 0
        }
    }

    private func startRippleAnimation() {
        // 循环涟漪
        withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
            showRipple1 = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                showRipple2 = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                showRipple3 = true
            }
        }
    }

    private func startFloatingAnimation() {
        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
            floatOffset = -8
        }
    }
}

// MARK: - 特性标签
struct PureFeatureTag: View {
    let icon: String
    let text: String
    let delay: Double
    let show: Bool

    // 陶土橙主题色
    private let accentColor = Color(hex: "D4845A")

    @State private var appeared = false

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(accentColor)

            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(accentColor.opacity(0.15))
                .overlay(
                    Capsule()
                        .stroke(accentColor.opacity(0.4), lineWidth: 1)
                )
        )
        .scaleEffect(appeared ? 1 : 0.5)
        .opacity(appeared ? 1 : 0)
        .onChange(of: show) { _, newValue in
            if newValue {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                        appeared = true
                    }
                }
            }
        }
        .onAppear {
            if show {
                appeared = true
            }
        }
    }
}

// MARK: - Metal Design Page (优化版 - 按钮内播放状态)
struct MetalDesignPage: View {
    let isFirstVisit: Bool

    @State private var showElements: Bool
    @State private var shimmerOffset: CGFloat
    @State private var isPressed = false
    @State private var rotation3D: Double = 0
    @State private var isPlaying = false

    init(isFirstVisit: Bool) {
        self.isFirstVisit = isFirstVisit
        _showElements = State(initialValue: !isFirstVisit)
        _shimmerOffset = State(initialValue: isFirstVisit ? -100 : 200)
    }

    var body: some View {
        VStack(spacing: Spacing.l) {
            Spacer()

            // 金属按钮 - 带播放状态
            ZStack {
                // 底层阴影
                Circle()
                    .fill(Color.black.opacity(0.6))
                    .frame(width: 160, height: 160)
                    .blur(radius: 25)
                    .offset(y: isPressed ? 5 : 12)

                // 主体按钮
                ZStack {
                    // 主体 - 航空级钛金属质感
                    Circle()
                        .fill(
                            LinearGradient(
                                stops: [
                                    .init(color: Color(hex: "A8A8AC"), location: 0),
                                    .init(color: Color(hex: "636366"), location: 0.45),
                                    .init(color: Color(hex: "8E8E93"), location: 1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 150, height: 150)

                    // 播放时的边缘发光 - 与首页保持一致的紫色
                    if isPlaying {
                        Circle()
                            .stroke(Color.violetPrimary.opacity(0.6), lineWidth: 3)
                            .frame(width: 150, height: 150)
                            .blur(radius: 4)
                    }

                    // 内环凹槽
                    Circle()
                        .stroke(Color.black.opacity(0.3), lineWidth: 3)
                        .frame(width: 130, height: 130)
                        .blur(radius: 1)

                    // 高光
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.4),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .center
                            )
                        )
                        .frame(width: 150, height: 150)

                    // 动态光泽
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.3),
                                    Color.clear,
                                    Color.white.opacity(0.15)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 150, height: 150)
                        .mask(
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [.clear, .white, .clear],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: 60)
                                .offset(x: shimmerOffset)
                        )

                    // 边缘金属光泽
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(hex: "E8E9EB").opacity(0.8),
                                    Color(hex: "636366").opacity(0.4),
                                    Color(hex: "E8E9EB").opacity(0.6)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                        .frame(width: 150, height: 150)

                    // 播放/暂停图标 - 使用 frame 确保居中
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 55))
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.4), radius: 3, y: 3)
                        .frame(width: 150, height: 150, alignment: .center)
                        .contentTransition(.symbolEffect(.replace))
                }
                .rotation3DEffect(
                    .degrees(rotation3D),
                    axis: (x: 0.1, y: 1, z: 0)
                )
                .scaleEffect(isPressed ? 0.95 : 1.0)
                .scaleEffect(showElements ? 1 : 0.5)
                .opacity(showElements ? 1 : 0)
            }
            .frame(height: 220)
            .onTapGesture {
                withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                    isPressed = true
                }
                HapticFeedback.heavy()

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        isPressed = false
                        isPlaying.toggle()
                    }
                }
            }

            // 播放状态指示 - 与首页保持一致的 Apple Music 风格
            HStack(spacing: 10) {
                if isPlaying {
                    // 使用与首页相同的 AppleMusicIndicator
                    AppleMusicIndicator(
                        isPlaying: isPlaying,
                        barCount: 3,
                        barWidth: 3,
                        barSpacing: 2,
                        minHeight: 4,
                        maxHeight: 12,
                        color: .violetPrimary
                    )
                    .transition(.scale.combined(with: .opacity))

                    Text("正在播放")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.violetPrimary)
                        .transition(.opacity)
                } else {
                    Text("点击播放")
                        .font(.system(size: 14))
                        .foregroundColor(.textTertiary)
                }
            }
            .frame(height: 20)
            .animation(.easeInOut(duration: 0.3), value: isPlaying)
            .opacity(showElements ? 1 : 0)

            // 文字区域
            VStack(spacing: Spacing.m) {
                Text("精工质感")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "E8E9EB"), Color(hex: "B8B9BB")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // Apple Watch Ultra 钛金属
                Text("Apple Watch Ultra 钛金属")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(.textPrimary)
                    .padding(.horizontal, Spacing.l)
                    .padding(.vertical, Spacing.s + 2)
                    .background(
                        Capsule()
                            .fill(Color(hex: "848789").opacity(0.15))
                            .overlay(
                                Capsule()
                                    .stroke(Color(hex: "B8B9BB").opacity(0.2), lineWidth: 1)
                            )
                    )
            }
            .opacity(showElements ? 1 : 0)
            .offset(y: showElements ? 0 : 20)

            Spacer()
            Spacer()
        }
        .onAppear {
            // 如果不是首次访问，状态已在 init 中初始化，无需操作
            guard isFirstVisit else { return }

            withAnimation(.easeOut(duration: 0.6)) {
                showElements = true
            }

            // 光泽动画
            withAnimation(
                .easeInOut(duration: 2.5)
                    .repeatForever(autoreverses: false)
                    .delay(0.5)
            ) {
                shimmerOffset = 200
            }

            // 微妙的3D旋转
            withAnimation(
                .easeInOut(duration: 4)
                    .repeatForever(autoreverses: true)
            ) {
                rotation3D = 5
            }
        }
    }
}

// MARK: - Landscape Mode Page (优化版 - 形态变换动画)
struct LandscapeModePage: View {
    let isFirstVisit: Bool

    @State private var showElements: Bool
    @State private var showPhone: Bool
    @State private var isLandscape: Bool
    @State private var isVisible = false
    @State private var showGoldenRatio: Bool

    init(isFirstVisit: Bool) {
        self.isFirstVisit = isFirstVisit
        _showElements = State(initialValue: !isFirstVisit)
        _showPhone = State(initialValue: !isFirstVisit)
        _isLandscape = State(initialValue: !isFirstVisit)
        _showGoldenRatio = State(initialValue: !isFirstVisit)
    }

    var body: some View {
        VStack(spacing: Spacing.l) {
            Spacer()

            // 手机形态变换动画
            ZStack {
                // 手机模型 - 形态从竖屏变横屏
                LandscapePhoneMockup(
                    isLandscape: isLandscape,
                    showGoldenRatio: showGoldenRatio
                )
                .scaleEffect(0.5)
                .opacity(showPhone ? 1 : 0)
            }
            .frame(height: 220)

            // 黄金比例标注
            if isLandscape && showGoldenRatio {
                HStack(spacing: Spacing.m) {
                    // 左侧 38.2%
                    VStack(spacing: 4) {
                        Text("38.2%")
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(hex: "D4845A"))
                        Text("图标区 & 操作")
                            .font(.system(size: 12))
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity)

                    Rectangle()
                        .fill(Color(hex: "B8B9BB").opacity(0.3))
                        .frame(width: 1, height: 30)

                    // 右侧 61.8%
                    VStack(spacing: 4) {
                        Text("61.8%")
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(hex: "D4845A"))
                        Text("信息显示")
                            .font(.system(size: 12))
                            .foregroundColor(.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 60)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            // 文字区域
            VStack(spacing: Spacing.m) {
                Text("横屏模式")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "E8E9EB"), Color(hex: "B8B9BB")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                Text("黄金比例 · 沉浸收听")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.textPrimary)
                    .padding(.horizontal, Spacing.l)
                    .padding(.vertical, Spacing.s)
                    .background(
                        Capsule()
                            .fill(Color(hex: "848789").opacity(0.2))
                    )
            }
            .opacity(showElements ? 1 : 0)
            .offset(y: showElements ? 0 : 20)

            Spacer()
            Spacer()
        }
        .onAppear {
            isVisible = true

            // 如果不是首次访问，状态已在 init 中初始化，无需操作
            guard isFirstVisit else { return }

            withAnimation(.easeOut(duration: 0.5)) {
                showElements = true
            }
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                showPhone = true
            }

            // 手机形态变换到横屏 (只播放1次)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                guard isVisible else { return }
                HapticFeedback.medium()

                // 形态变换动画
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                    isLandscape = true
                }

                // 显示黄金比例标注
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    guard isVisible else { return }
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                        showGoldenRatio = true
                    }
                }
            }
        }
        .onDisappear {
            isVisible = false
        }
    }
}

// MARK: - Landscape Phone Mockup (形态变换版 - 竖屏↔横屏)
struct LandscapePhoneMockup: View {
    let isLandscape: Bool
    let showGoldenRatio: Bool

    // 竖屏尺寸
    private let portraitWidth: CGFloat = 190
    private let portraitHeight: CGFloat = 400

    // 横屏尺寸
    private let landscapeWidth: CGFloat = 400
    private let landscapeHeight: CGFloat = 190

    // 黄金比例
    private let goldenMinor: CGFloat = 0.382
    private let goldenMajor: CGFloat = 0.618

    // 当前尺寸（动画过渡）
    private var currentWidth: CGFloat {
        isLandscape ? landscapeWidth : portraitWidth
    }

    private var currentHeight: CGFloat {
        isLandscape ? landscapeHeight : portraitHeight
    }

    private var cornerRadius: CGFloat {
        isLandscape ? 32 : 44
    }

    var body: some View {
        ZStack {
            // 手机外壳 - 尺寸动态变化
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(Color(hex: "1C1C1E"))
                .frame(width: currentWidth, height: currentHeight)

            // 手机边框 - 钛金属质感
            RoundedRectangle(cornerRadius: cornerRadius - 2)
                .stroke(
                    LinearGradient(
                        colors: [Color(hex: "9A9B9D"), Color(hex: "636366"), Color(hex: "9A9B9D")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 4
                )
                .frame(width: currentWidth, height: currentHeight)

            // 屏幕区域
            RoundedRectangle(cornerRadius: cornerRadius - 8)
                .fill(Color.black)
                .frame(width: currentWidth - 16, height: currentHeight - 16)

            // 屏幕内容
            if isLandscape {
                // 横屏内容 - 黄金比例布局
                landscapeContent
            } else {
                // 竖屏内容
                portraitContent
            }

            // 动态岛
            dynamicIsland
        }
        .shadow(color: .black.opacity(0.5), radius: 25, y: 15)
    }

    // MARK: - 竖屏内容
    private var portraitContent: some View {
        VStack(spacing: 12) {
            Spacer()

            // 电台图标 - 使用音乐图标
            Image(systemName: "music.note.list")
                .font(.system(size: 50, weight: .medium))
                .foregroundStyle(ThemeGradients.logo)
                .shadow(color: .violetPrimary.opacity(0.4), radius: 15, y: 5)

            Text("WaveBox")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.textPrimary)

            Text("--")
                .font(.system(size: 12))
                .foregroundColor(.textSecondary)

            Spacer()
                .frame(height: 8)

            // 播放按钮
            Circle()
                .fill(ThemeGradients.playButton)
                .frame(width: 60, height: 60)
                .overlay {
                    Image(systemName: "play.fill")
                        .foregroundColor(.white)
                        .font(.system(size: 22))
                        .offset(x: 2)
                }

            Spacer()
        }
        .frame(width: portraitWidth - 16, height: portraitHeight - 16)
    }

    // MARK: - 横屏内容 (黄金比例 - 匹配真实 LandscapePlayerView)
    private var landscapeContent: some View {
        let screenWidth = landscapeWidth - 16
        let screenHeight = landscapeHeight - 16

        return HStack(spacing: 0) {
            // 左侧 38.2% - 只有大图标 (无背景色)
            ZStack {
                // 电台大图标 (居中) - 使用音乐图标
                Image(systemName: "music.note.list")
                    .font(.system(size: 50, weight: .medium))
                    .foregroundStyle(ThemeGradients.logo)
                    .shadow(color: .violetPrimary.opacity(0.5), radius: 15, y: 5)

                // 绿色脉冲指示灯 - 右上角
                Circle()
                    .fill(Color(hex: "34D399"))
                    .frame(width: 8, height: 8)
                    .shadow(color: Color(hex: "34D399").opacity(0.8), radius: 4)
                    .offset(x: 30, y: -30)
            }
            .frame(width: screenWidth * goldenMinor, height: screenHeight)

            // 分隔线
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
                .frame(width: 2, height: screenHeight * 0.5)

            // 右侧 61.8% - 信息 + 控制按钮 (垂直居中)
            VStack(alignment: .leading, spacing: 0) {
                Spacer()

                // 电台名称
                Text("WaveBox")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.textPrimary)
                    .padding(.bottom, 4)

                // 比特率
                Text("--")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.textSecondary)

                Spacer()
                    .frame(height: 16)

                // 播放控制按钮
                HStack(spacing: 10) {
                    // 播放按钮
                    Circle()
                        .fill(ThemeGradients.playButton)
                        .frame(width: 36, height: 36)
                        .overlay {
                            Image(systemName: "pause.fill")
                                .foregroundColor(.white)
                                .font(.system(size: 14, weight: .semibold))
                        }

                    // 定时器按钮
                    Circle()
                        .fill(Color.glassBackground)
                        .frame(width: 36, height: 36)
                        .overlay(
                            Circle()
                                .stroke(Color.glassBorder, lineWidth: 1)
                        )
                        .overlay {
                            Image(systemName: "timer")
                                .foregroundColor(.textSecondary)
                                .font(.system(size: 14, weight: .medium))
                        }
                }

                Spacer()
            }
            .padding(.leading, 20)
            .frame(width: screenWidth * goldenMajor - 2, height: screenHeight)
        }
        .frame(width: screenWidth, height: screenHeight)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius - 8))
    }

    // MARK: - 动态岛
    private var dynamicIsland: some View {
        Group {
            if isLandscape {
                // 横屏时动态岛在左侧
                Capsule()
                    .fill(Color.black)
                    .frame(width: 24, height: 70)
                    .offset(x: -landscapeWidth / 2 + 22)
            } else {
                // 竖屏时动态岛在顶部
                Capsule()
                    .fill(Color.black)
                    .frame(width: 90, height: 28)
                    .offset(y: -portraitHeight / 2 + 28)
            }
        }
    }
}

// MARK: - Phone Mockup (保留旧版本)
struct PhoneMockup: View {
    let isLandscape: Bool
    let showContent: Bool

    private var width: CGFloat { isLandscape ? 380 : 190 }
    private var height: CGFloat { isLandscape ? 180 : 400 }

    var body: some View {
        ZStack {
            // 手机外壳
            RoundedRectangle(cornerRadius: 44)
                .fill(Color(hex: "1C1C1E"))
                .frame(width: width, height: height)

            // 手机边框 - 钛金属质感
            RoundedRectangle(cornerRadius: 42)
                .stroke(
                    LinearGradient(
                        colors: [Color(hex: "9A9B9D"), Color(hex: "636366"), Color(hex: "9A9B9D")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 4
                )
                .frame(width: width, height: height)

            // 屏幕内容
            RoundedRectangle(cornerRadius: 36)
                .fill(Color.black)
                .frame(width: width - 16, height: height - 20)
                .overlay {
                    if showContent {
                        if isLandscape {
                            // 横屏内容
                            HStack(spacing: 0) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("WaveBox")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text("--")
                                        .font(.system(size: 11))
                                        .foregroundColor(.gray)
                                }
                                .padding(.leading, 24)

                                Spacer()

                                // 时钟
                                Text("14:32")
                                    .font(.system(size: 48, weight: .light, design: .monospaced))
                                    .foregroundColor(.white)

                                Spacer()

                                // 播放按钮
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: "8E8E93"), Color(hex: "636366")],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 60, height: 60)
                                    .overlay {
                                        Image(systemName: "pause.fill")
                                            .foregroundColor(.white)
                                            .font(.system(size: 22))
                                    }
                                    .padding(.trailing, 24)
                            }
                        } else {
                            // 竖屏内容
                            VStack(spacing: 16) {
                                Spacer()

                                Text("WaveBox")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)

                                Text("--")
                                    .font(.system(size: 12))
                                    .foregroundColor(.gray)

                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: "8E8E93"), Color(hex: "636366")],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 70, height: 70)
                                    .overlay {
                                        Image(systemName: "play.fill")
                                            .foregroundColor(.white)
                                            .font(.system(size: 26))
                                            .offset(x: 3)
                                    }

                                Spacer()
                            }
                        }
                    }
                }

            // 动态岛（仅竖屏）
            if !isLandscape {
                Capsule()
                    .fill(Color.black)
                    .frame(width: 90, height: 28)
                    .offset(y: -height / 2 + 30)
            }
        }
        .shadow(color: .black.opacity(0.5), radius: 25, y: 15)
    }
}


// MARK: - Station Demo Card
struct StationDemoCard: View {
    let name: String
    let isActive: Bool

    var body: some View {
        VStack(spacing: 12) {
            // 电台图标
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "636366"), Color(hex: "48484A")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 60, height: 60)

                Image(systemName: "radio.fill")
                    .font(.system(size: 26))
                    .foregroundColor(Color(hex: "D4D5D7"))
            }

            Text(name)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: 200, height: 160)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(hex: "1C1C1E"))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            isActive ? Color(hex: "B8B9BB").opacity(0.5) : Color(hex: "48484A"),
                            lineWidth: isActive ? 2 : 1
                        )
                )
        )
        .shadow(color: .black.opacity(isActive ? 0.4 : 0.2), radius: isActive ? 20 : 10, y: 10)
    }
}

// MARK: - Select Station Page (网络电台风格)
struct SelectStationPage: View {
    @Binding var selectedStation: Station?
    let stations: [Station]
    let isFirstVisit: Bool

    @State private var showElements: Bool
    @State private var currentStationIndex: Int = 0
    @State private var showStation: Bool = false
    @State private var connectionStatus: ConnectionStatus = .connecting
    @State private var isVisible = false
    @State private var wavePhase: CGFloat = 0

    enum ConnectionStatus {
        case connecting, connected
    }

    // 推荐的电台
    private var recommendedStations: [Station] {
        getRecommendedStations()
    }

    init(selectedStation: Binding<Station?>, stations: [Station], isFirstVisit: Bool) {
        self._selectedStation = selectedStation
        self.stations = stations
        self.isFirstVisit = isFirstVisit
        _showElements = State(initialValue: !isFirstVisit)
    }

    // 推荐电台
    private func getRecommendedStations() -> [Station] {
        return Array(stations.prefix(3))
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
                .frame(height: 40)

            // 标题区
            VStack(spacing: 8) {
                Text("选择电台")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "F0F1F3"), Color(hex: "B8B9BB")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                Text("WaveBox · 你的专属电台")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.textSecondary)
            }
            .opacity(showElements ? 1 : 0)
            .offset(y: showElements ? 0 : 20)

            Spacer()
                .frame(height: 30)

            // 网络电台显示区
            streamingDisplay
                .opacity(showElements ? 1 : 0)

            Spacer()

            // 电台选择指示器
            stationIndicators
                .padding(.bottom, Spacing.xl)
        }
        .onAppear {
            isVisible = true

            guard isFirstVisit else {
                showStation = true
                connectionStatus = .connected
                if selectedStation == nil && !recommendedStations.isEmpty {
                    selectedStation = recommendedStations[0]
                }
                startWaveAnimation()
                return
            }

            // 动画序列
            withAnimation(.easeOut(duration: 0.5)) {
                showElements = true
            }

            // 开始连接动画
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                guard isVisible else { return }
                startConnectionAnimation()
            }
        }
        .onDisappear {
            isVisible = false
        }
    }

    // MARK: - 网络电台显示区
    private var streamingDisplay: some View {
        VStack(spacing: 24) {
            // 电台显示
            ZStack {
                // 背景光晕
                if showStation {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.violetPrimary.opacity(0.15),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 20,
                                endRadius: 120
                            )
                        )
                        .frame(width: 240, height: 240)
                        .blur(radius: 30)
                }

                VStack(spacing: 12) {
                    // 电台图标
                    if let station = selectedStation, showStation {
                        Image(systemName: station.iconSystemName)
                            .font(.system(size: 50, weight: .medium))
                            .foregroundStyle(ThemeGradients.logo)
                            .shadow(color: .violetPrimary.opacity(0.4), radius: 15, y: 5)
                            .transition(.scale.combined(with: .opacity))
                    }

                    // 电台名称 - 大字显示
                    if let station = selectedStation {
                        Text(station.name)
                            .font(.system(size: 36, weight: .semibold, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color(hex: "F0F1F3"), Color(hex: "9A9B9D")],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .contentTransition(.interpolate)
                    } else {
                        Text("---")
                            .font(.system(size: 36, weight: .semibold, design: .rounded))
                            .foregroundColor(Color(hex: "636366"))
                    }

                    // 比特率和状态
                    if let station = selectedStation, showStation {
                        HStack(spacing: 8) {
                            // 连接状态指示灯
                            Circle()
                                .fill(connectionStatus == .connected ? Color(hex: "34D399") : Color(hex: "FBBF24"))
                                .frame(width: 6, height: 6)
                                .shadow(color: (connectionStatus == .connected ? Color(hex: "34D399") : Color(hex: "FBBF24")).opacity(0.6), radius: 3)

                            Text(station.frequency)
                                .font(.system(size: 15, weight: .medium, design: .monospaced))
                                .foregroundColor(.textSecondary)

                            Text("·")
                                .foregroundColor(.textTertiary)

                            Text("AAC")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.textTertiary)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .frame(height: 200)
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: selectedStation?.id)
            .animation(.easeInOut(duration: 0.3), value: showStation)

            // 音频波形指示器
            audioWaveIndicator
                .padding(.horizontal, 50)

            // 网络状态指示
            networkStatusBar
                .frame(height: 60)
                .padding(.horizontal, 20)
        }
    }

    // MARK: - 音频波形指示器
    private var audioWaveIndicator: some View {
        HStack(spacing: 4) {
            ForEach(0..<12, id: \.self) { index in
                OnboardingWaveBar(
                    index: index,
                    isConnected: connectionStatus == .connected,
                    phase: wavePhase
                )
            }
        }
        .frame(height: 32, alignment: .center)
    }
}

// MARK: - Onboarding Wave Bar Component
private struct OnboardingWaveBar: View {
    let index: Int
    let isConnected: Bool
    let phase: CGFloat

    private var barHeight: CGFloat {
        if isConnected {
            let baseHeight: CGFloat = 8
            let waveHeight = CGFloat(sin(phase + Double(index) * 0.5) * 12)
            return baseHeight + waveHeight
        }
        return 4
    }

    private var barColor: Color {
        if !isConnected {
            return Color(hex: "3A3A3C")
        }
        if index < 4 {
            return Color(hex: "34D399")
        } else if index < 8 {
            return Color(hex: "34D399").opacity(0.7)
        }
        return Color(hex: "34D399").opacity(0.5)
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(barColor)
            .frame(width: 6, height: barHeight)
            .animation(.easeInOut(duration: 0.15), value: phase)
    }
}

// MARK: - SelectStationPage Extension
extension SelectStationPage {
    // MARK: - 网络状态指示栏
    var networkStatusBar: some View {
        HStack(spacing: 16) {
            // 连接状态
            HStack(spacing: 6) {
                Image(systemName: connectionStatus == .connected ? "wifi" : "wifi.exclamationmark")
                    .font(.system(size: 14))
                    .foregroundColor(connectionStatus == .connected ? Color(hex: "34D399") : Color(hex: "FBBF24"))

                Text(connectionStatus == .connected ? "已连接" : "连接中...")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(connectionStatus == .connected ? Color(hex: "34D399") : Color(hex: "FBBF24"))
            }

            Spacer()

            // WaveBox 标识
            HStack(spacing: 4) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "636366"))
                Text("WaveBox")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(hex: "636366"))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(hex: "1C1C1E"))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(hex: "3A3A3C"), lineWidth: 1)
                )
        )
    }

    // MARK: - 电台选择指示器
    var stationIndicators: some View {
        HStack(spacing: 16) {
            ForEach(Array(recommendedStations.enumerated()), id: \.element.id) { index, station in
                Button {
                    selectStation(at: index)
                } label: {
                    VStack(spacing: 10) {
                        // 电台图标
                        Image(systemName: station.iconSystemName)
                            .font(.system(size: 28, weight: .medium))
                            .foregroundColor(currentStationIndex == index ? .white : Color(hex: "636366"))

                        // 电台名称
                        Text(station.name)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(currentStationIndex == index ? .white : Color(hex: "8E8E93"))
                            .lineLimit(1)

                        // 比特率
                        Text(station.frequency)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(currentStationIndex == index ? .violetPrimary : Color(hex: "636366"))
                    }
                    .frame(width: 100, height: 100)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(currentStationIndex == index ? Color.violetPrimary.opacity(0.15) : Color(hex: "1C1C1E"))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                currentStationIndex == index ? Color.violetPrimary.opacity(0.5) : Color(hex: "3A3A3C"),
                                lineWidth: currentStationIndex == index ? 1.5 : 1
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .opacity(showElements ? 1 : 0)
    }

    // MARK: - 选择电台
    func selectStation(at index: Int) {
        guard index != currentStationIndex else { return }

        HapticFeedback.selection()

        // 短暂断开效果
        withAnimation(.easeOut(duration: 0.1)) {
            connectionStatus = .connecting
        }

        // 切换电台
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            currentStationIndex = index
            selectedStation = recommendedStations[index]

            // 恢复连接
            withAnimation(.easeOut(duration: 0.3)) {
                connectionStatus = .connected
            }
        }
    }

    // MARK: - 连接动画
    func startConnectionAnimation() {
        // 选择第一个电台
        if !recommendedStations.isEmpty {
            selectedStation = recommendedStations[0]
        }

        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            showStation = true
        }

        // 连接成功
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            guard isVisible else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                connectionStatus = .connected
            }
            HapticFeedback.success()
            startWaveAnimation()
        }
    }

    // MARK: - 波形动画
    func startWaveAnimation() {
        withAnimation(
            .linear(duration: 0.5)
                .repeatForever(autoreverses: false)
        ) {
            wavePhase = .pi * 2
        }
    }
}

// MARK: - Frequency Dial View (频率刻度盘)
struct FrequencyDialView: View {
    let selectedStation: Station?
    let scanProgress: CGFloat

    // 常见FM频率范围
    private let minFreq: CGFloat = 87.5
    private let maxFreq: CGFloat = 108.0

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let tickCount = 41 // 每0.5MHz一个刻度

            ZStack {
                // 刻度线
                ForEach(0..<tickCount, id: \.self) { index in
                    let freq = minFreq + CGFloat(index) * 0.5
                    let position = CGFloat(index) / CGFloat(tickCount - 1)
                    let isMajor = index % 2 == 0  // 整数频率为主刻度

                    VStack(spacing: 2) {
                        Rectangle()
                            .fill(tickColor(for: freq))
                            .frame(width: isMajor ? 2 : 1, height: isMajor ? 24 : 14)

                        if isMajor && index % 4 == 0 {
                            Text(String(format: "%.0f", freq))
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundColor(Color(hex: "636366"))
                        }
                    }
                    .position(x: width * position, y: 30)
                    .opacity(Double(scanProgress) >= Double(position) ? 1 : 0.2)
                }

                // 选中电台的标记
                if let station = selectedStation,
                   let freqValue = parseFrequency(station.frequency) {
                    let position = (freqValue - minFreq) / (maxFreq - minFreq)

                    Circle()
                        .fill(Color(hex: "D4845A"))
                        .frame(width: 10, height: 10)
                        .position(x: width * position, y: 20)
                        .shadow(color: Color(hex: "D4845A").opacity(0.5), radius: 6)
                }
            }
        }
    }

    private func tickColor(for freq: CGFloat) -> Color {
        if let station = selectedStation,
           let selectedFreq = parseFrequency(station.frequency),
           abs(freq - selectedFreq) < 0.5 {
            return Color(hex: "D4845A")
        }
        return Color(hex: "636366").opacity(0.6)
    }

    private func parseFrequency(_ freq: String) -> CGFloat? {
        let numString = freq.replacingOccurrences(of: "FM ", with: "")
        return CGFloat(Double(numString) ?? 0)
    }
}

// MARK: - Radio Station Tile (电台磁贴 - 简洁版)
struct RadioStationTile: View {
    let station: Station
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                // 电台图标 - 简洁风格
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "3A3A3C"), Color(hex: "2C2C2E")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 46, height: 46)
                    .overlay(
                        Image(systemName: station.iconSystemName)
                            .font(.system(size: 20))
                            .foregroundColor(Color(hex: "9A9B9D"))
                    )

                // 电台名称
                Text(station.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "E5E5E7"))
                    .lineLimit(1)

                // 频率
                Text(station.frequency)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(Color(hex: "636366"))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(hex: "1C1C1E"))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(
                        isSelected ? Color(hex: "D4845A") : Color(hex: "3A3A3C"),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Onboarding Station Card
struct OnboardingStationCard: View {
    let station: Station
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.m) {
                // 电台图标
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: isSelected ?
                                    [Color(hex: "8E8E93"), Color(hex: "636366")] :
                                    [Color(hex: "48484A"), Color(hex: "3A3A3C")],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 50, height: 50)

                    Image(systemName: "radio.fill")
                        .font(.system(size: 22))
                        .foregroundColor(isSelected ? .white : Color(hex: "9A9B9D"))
                }

                // 电台信息
                VStack(alignment: .leading, spacing: 4) {
                    Text(station.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.textPrimary)

                    Text(station.frequency)
                        .font(.system(size: 14))
                        .foregroundColor(.textSecondary)
                }

                Spacer()

                // 选中指示
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(Color(hex: "D4845A"))  // 柔和陶土橙
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(Spacing.m)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isSelected ? Color(hex: "D4845A").opacity(0.18) : Color(hex: "1C1C1E"))
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(
                        isSelected ? Color(hex: "D4845A").opacity(0.55) : Color(hex: "3A3A3C"),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Scale Button Style
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Onboarding Button Styles

// 主按钮（开始收听）
struct OnboardingPrimaryButton: View {
    let title: String
    let icon: String
    let isEnabled: Bool
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                ZStack {
                    // 底层渐变
                    LinearGradient(
                        colors: [Color(hex: "E8E9EB"), Color(hex: "B8B9BB")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    // 顶部高光
                    LinearGradient(
                        colors: [Color.white.opacity(0.4), Color.clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            .shadow(color: Color(hex: "B8B9BB").opacity(0.4), radius: 20, y: 8)
            .scaleEffect(isPressed ? 0.97 : 1)
        }
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = false
                    }
                }
        )
    }
}

// 次要按钮（继续）
struct OnboardingSecondaryButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                LinearGradient(
                    colors: [Color(hex: "636366"), Color(hex: "48484A")],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(Color(hex: "8E8E93").opacity(0.3), lineWidth: 1)
            )
            .scaleEffect(isPressed ? 0.97 : 1)
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = false
                    }
                }
        )
    }
}

// 文字按钮（跳过）
struct OnboardingTextButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15))
                .foregroundColor(.textSecondary)
                .frame(height: 50)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Preview
#Preview {
    OnboardingView()
        .environmentObject(AppState())
}
