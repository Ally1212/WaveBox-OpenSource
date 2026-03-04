import SwiftUI
import UIKit
import os

// MARK: - 设备类型辅助
private var isIPad: Bool {
    UIDevice.current.userInterfaceIdiom == .pad
}

struct PlayerView: View {
    @EnvironmentObject var appState: AppState
    @State private var showTimerSheet = false
    @State private var showSoundSourcePicker = false
    @State private var showStationDial = false  // 左半圆电台选择器
    @State private var initialStationTab: StationTab = .all  // 初始标签页
    @State private var showSearch = false  // 搜索界面
    @State private var dragOffset: CGFloat = 0
    @State private var pullDownOffset: CGFloat = 0  // 下滑偏移量
    @State private var isTransitioning = false
    @State private var isIconPressed = false
    @State private var selectedSoundSource: SoundSource = SoundSource.defaultSources[0]
    @State private var showErrorToast = false

    var body: some View {
        ZStack {
            // 极简背景 - 深空灰 + 微妙光晕
            MinimalBackground(showGlow: true)

            VStack(spacing: 0) {
                Spacer()

                // Station display - 支持手势切换 + 图标点击触发声源选择
                stationDisplay
                    .frame(maxWidth: .infinity)  // 确保水平方向完全居中
                    .padding(.horizontal, Spacing.xl)
                    .offset(x: dragOffset)
                    .opacity(isTransitioning ? 0.5 : 1)
                    .scaleEffect(isIconPressed ? 0.95 : 1)
                    .animation(.easeOut(duration: 0.1), value: isIconPressed)

                Spacer()

                // 播放按钮 + 下一个
                controlSection
                    .padding(.bottom, Spacing.xxl)

                // 定时按钮
                timerSection
                    .padding(.bottom, Spacing.xxl)
            }
            .offset(y: pullDownOffset)
            .blur(radius: (showSoundSourcePicker || showStationDial || showSearch) ? 8 : 0)
            .contentShape(Rectangle())
            .gesture(combinedGesture)

            // 声源选择器覆盖层 - Nendo 折叠卡片
            if showSoundSourcePicker {
                SoundSourcePickerView(
                    selectedSource: $selectedSoundSource,
                    isPresented: $showSoundSourcePicker,
                    onSourceSelected: { source in
                        handleSourceSelected(source)
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                .zIndex(100)
            }

            // 3D 圆形走马灯电台选择器
            if showStationDial {
                CircularCarouselView(
                    selectedStation: Binding(
                        get: { appState.currentStation },
                        set: { appState.currentStation = $0 }
                    ),
                    isPresented: $showStationDial,
                    stations: appState.stations,
                    favoriteStations: $appState.favoriteStations,
                    onStationSelected: { station in
                        handleStationSelected(station)
                    },
                    initialTab: initialStationTab
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .zIndex(101)
            }

            // 搜索界面
            if showSearch {
                SearchView(isPresented: $showSearch)
                    .environmentObject(appState)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(102)
            }

            // 错误提示 Toast
            if showErrorToast {
                VStack {
                    ErrorToast(message: "音乐直播源卡顿")
                        .padding(.top, 60)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(103)
            }
        }
        .sheet(isPresented: $showTimerSheet) {
            TimerSheet()
                .environmentObject(appState)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .onChange(of: showSoundSourcePicker) { _, _ in }
        .onChange(of: showStationDial) { _, _ in }
        .onChange(of: appState.playbackError) { _, error in
            // 当有错误时显示 Toast
            if error != nil {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    showErrorToast = true
                }
                // 3 秒后自动隐藏
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    withAnimation(.easeOut(duration: 0.3)) {
                        showErrorToast = false
                    }
                }
            }
        }
    }

    // MARK: - Sound Source Selection Handler
    private func handleSourceSelected(_ source: SoundSource) {
        // 根据选择的声源类型执行不同操作
        switch source.type {
        case .liveRadio:
            // 当前默认模式，无需额外操作
            AppLogger.debug("Selected: Live Radio", category: AppLogger.ui)
        case .fmBroadcast:
            // FM 广播模式
            AppLogger.debug("Selected: FM Broadcast", category: AppLogger.ui)
        case .onlineStream:
            // 网络流媒体模式
            AppLogger.debug("Selected: Online Stream", category: AppLogger.ui)
        case .podcast:
            // 播客模式 (即将推出)
            AppLogger.debug("Selected: Podcast (Coming Soon)", category: AppLogger.ui)
        case .localFile:
            // 本地文件模式 (即将推出)
            AppLogger.debug("Selected: Local File (Coming Soon)", category: AppLogger.ui)
        }
    }

    // MARK: - Station Selection Handler
    private func handleStationSelected(_ station: Station) {
        AppLogger.debug("Selected station: \(station.name)", category: AppLogger.ui)
        // 如果正在播放，切换到新电台
        if appState.isPlaying {
            appState.playStation(station)
        }
    }

    // MARK: - Open Station Dial (即时响应)
    private func openStationDial(tab: StationTab = .all) {
        initialStationTab = tab
        showStationDial = true
    }

    // MARK: - Open Station Dial Without Flip (无翻转动画 - 用于收藏按钮)
    private func openStationDialWithoutFlip(tab: StationTab = .all) {
        // 设置初始标签页
        initialStationTab = tab

        // 直接显示电台选择器，无翻转动画
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            showStationDial = true
        }
    }

    // MARK: - Open Sound Source Picker (即时响应)
    private func openSoundSourcePicker() {
        showSoundSourcePicker = true
    }

    // MARK: - 组合手势：全局下滑 + 左右滑动
    private var combinedGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                guard !showSoundSourcePicker && !showStationDial && !showSearch else { return }

                let horizontalAmount = abs(value.translation.width)
                let verticalAmount = value.translation.height

                // 判断主要方向
                if verticalAmount > 20 && verticalAmount > horizontalAmount {
                    // 下滑
                    pullDownOffset = min(verticalAmount * 0.6, 120)
                    dragOffset = 0
                } else if horizontalAmount > 10 {
                    // 左右滑动
                    dragOffset = value.translation.width * 0.5
                    pullDownOffset = 0
                }
            }
            .onEnded { value in
                guard !showSoundSourcePicker && !showStationDial && !showSearch else { return }

                let horizontalAmount = abs(value.translation.width)
                let verticalAmount = value.translation.height

                // 下滑触发
                if verticalAmount > 50 && verticalAmount > horizontalAmount {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        pullDownOffset = 0
                        showSearch = true
                    }
                }
                // 左右滑动切换电台
                else if value.translation.width < -50 {
                    // 左滑：下一个电台
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isTransitioning = true
                        dragOffset = -100
                    }
                    HapticFeedback.medium()
                    appState.nextStation()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        dragOffset = 100
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            dragOffset = 0
                            isTransitioning = false
                        }
                    }
                } else if value.translation.width > 50 {
                    // 右滑：上一个电台
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isTransitioning = true
                        dragOffset = 100
                    }
                    HapticFeedback.medium()
                    appState.previousStation()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        dragOffset = -100
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            dragOffset = 0
                            isTransitioning = false
                        }
                    }
                } else {
                    // 回弹
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        dragOffset = 0
                        pullDownOffset = 0
                    }
                }
            }
    }

    // MARK: - Station Display
    private var stationDisplay: some View {
        CurrentStationDisplay(
            station: appState.currentStation,
            program: appState.currentProgram,
            isPlaying: appState.isPlaying,
            isFavorite: appState.isFavorite(appState.currentStation),
            onIconTap: {
                openStationDial()  // 点击打开电台选择器
            },
            onDoubleTap: {
                appState.toggleFavorite(appState.currentStation)  // 双击收藏
            },
            onPressChange: { pressing in
                isIconPressed = pressing
            }
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("当前电台：\(appState.currentStation.name)，\(appState.isPlaying ? "正在播放" : "已暂停")")
        .accessibilityHint("左右滑动切换电台，双击收藏")
    }

    // MARK: - Control Section (播放按钮 + 下一个，同样大小 + iPad 适配)
    private var controlSection: some View {
        HStack(spacing: isIPad ? 48 : 32) {
            // 播放/暂停按钮 (集成加载状态)
            LargeControlButton(
                systemName: appState.isPlaying ? "pause.fill" : "play.fill",
                isPlaying: appState.isPlaying,
                isPrimary: true,
                action: {
                    HapticFeedback.heavy()
                    appState.togglePlayback()
                },
                isLoading: appState.isLoading,  // 传递加载状态
                accessibilityLabelText: appState.isPlaying ? "暂停" : "播放",
                accessibilityHintText: appState.isPlaying ? "双击暂停当前电台" : "双击播放\(appState.currentStation.name)"
            )

            // 下一个按钮
            LargeControlButton(
                systemName: "forward.end.fill",
                isPlaying: appState.isPlaying,
                isPrimary: false,
                action: {
                    HapticFeedback.heavy()
                    appState.nextStation()
                },
                accessibilityLabelText: "下一个电台",
                accessibilityHintText: "双击切换到下一个电台"
            )
        }
    }

    // MARK: - Timer Section (深海银蓝风格)
    private var timerSection: some View {
        Button(action: {
            HapticFeedback.medium()
            showTimerSheet = true
        }) {
            HStack(spacing: Spacing.s) {
                Image(systemName: "timer")
                    .font(.system(size: 18, weight: .medium))

                Text(appState.sleepTimerMinutes > 0 ? "定时 \(appState.formattedSleepTimer)" : "定时关闭")
                    .font(.system(size: 15, weight: .medium))
            }
            .foregroundColor(appState.sleepTimerMinutes > 0 ? .timerActive : .textSecondary)
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, 14)
            .background(
                Capsule()
                    .fill(appState.sleepTimerMinutes > 0
                        ? Color.glassBackgroundSelected
                        : Color.glassBackground
                    )
                    .overlay(
                        Capsule()
                            .stroke(
                                appState.sleepTimerMinutes > 0
                                    ? Color.glassBorderSelected
                                    : Color.glassBorder,
                                lineWidth: 1
                            )
                    )
            )
        }
        .buttonStyle(ControlButtonStyle())
        .accessibilityLabel(appState.sleepTimerMinutes > 0 ? "定时关闭，剩余\(appState.formattedSleepTimer)" : "定时关闭，未设置")
        .accessibilityHint("双击打开定时器设置")
    }
}

// MARK: - Large Control Button (深海银蓝风格 + 集成加载状态 + iPad 适配)
struct LargeControlButton: View {
    let systemName: String
    let isPlaying: Bool
    let isPrimary: Bool  // 播放按钮为主按钮，有渐变色
    let action: () -> Void
    var isLoading: Bool = false  // 加载状态
    var accessibilityLabelText: String = ""
    var accessibilityHintText: String = ""

    // iPad 按钮尺寸适配
    private var buttonSize: CGFloat {
        isIPad ? 130 : 100
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                // 背景 - 使用渐变色
                Circle()
                    .fill(isPrimary ? AnyShapeStyle(ThemeGradients.playButton) : AnyShapeStyle(Color.glassBackground))
                    .frame(width: buttonSize, height: buttonSize)
                    .overlay(
                        Circle()
                            .stroke(
                                isPrimary ? Color.white.opacity(0.2) : Color.glassBorder,
                                lineWidth: isPrimary ? 1.5 : 1
                            )
                    )

                // 高光
                if isPrimary {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.3), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                        .frame(width: buttonSize, height: buttonSize)
                }

                // 图标或加载指示器
                if isLoading && isPrimary {
                    // 加载时显示原生旋转指示器
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                } else {
                    // 正常图标
                    Image(systemName: systemName)
                        .font(.system(size: buttonSize * 0.36, weight: .semibold))
                        .foregroundColor(isPrimary ? .white : .textPrimary)
                        .offset(x: (isPrimary && !isPlaying) ? 4 : 0)
                }
            }
            .frame(width: buttonSize, height: buttonSize)
        }
        .buttonStyle(ControlButtonStyle())
        .disabled(isLoading && isPrimary)  // 加载时禁用按钮
        .accessibilityLabel(isLoading ? "正在加载" : accessibilityLabelText)
        .accessibilityHint(accessibilityHintText)
    }
}

// MARK: - Control Button (保留用于其他地方)
struct ControlButton: View {
    let systemName: String
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Circle()
                            .fill(Color.white.opacity(0.05))
                    )

                Image(systemName: systemName)
                    .font(.system(size: size, weight: .medium))
                    .foregroundColor(.white)
            }
            .frame(width: 64, height: 64)
            .overlay(
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(ControlButtonStyle())
    }
}

// MARK: - Secondary Control Button
struct SecondaryControlButton: View {
    let systemName: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: systemName)
                    .font(.system(size: 24))
                    .foregroundColor(.textDim)

                Text(label)
                    .font(.system(size: 12))
                    .foregroundColor(.textDim)
            }
        }
    }
}

// MARK: - Control Button Style
struct ControlButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Timer Sheet (深海银蓝风格)
struct TimerSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    let timerOptions = [15, 30, 45, 60, 90, 0]

    var body: some View {
        NavigationStack {
            ZStack {
                // 深海蓝背景
                ThemeGradients.starryBackground
                    .ignoresSafeArea()

                VStack(spacing: Spacing.l) {
                    Spacer()
                        .frame(height: Spacing.xl)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.m), count: 3), spacing: Spacing.m) {
                        ForEach(timerOptions, id: \.self) { minutes in
                            TimerOptionButton(
                                minutes: minutes,
                                isSelected: appState.selectedTimerOption == minutes,
                                action: {
                                    appState.setSleepTimer(minutes: minutes)
                                    dismiss()
                                }
                            )
                        }
                    }
                    .padding(.horizontal, Spacing.l)

                    Spacer()
                }
            }
            .navigationBarHidden(true)
        }
        .presentationBackground(.clear)
    }
}

// MARK: - Timer Option Button (深海银蓝风格)
struct TimerOptionButton: View {
    let minutes: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.rigid()
            action()
        }) {
            VStack(spacing: Spacing.xs) {
                Text(minutes == 0 ? "不" : "\(minutes)")
                    .font(.system(size: 24, weight: .bold))

                Text(minutes == 0 ? "定时" : "分钟")
                    .font(.system(size: 12))
                    .foregroundColor(.textSecondary)
            }
            .foregroundColor(isSelected ? .timerActive : .textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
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
        .accessibilityLabel(minutes == 0 ? "不设置定时" : "\(minutes)分钟后关闭")
        .accessibilityHint(isSelected ? "当前已选中" : "双击选择")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Loading Overlay (加载指示器)
struct LoadingOverlay: View {
    var body: some View {
        ZStack {
            // 半透明背景
            Color.black.opacity(0.3)
                .ignoresSafeArea()

            // 加载指示器
            VStack(spacing: Spacing.m) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.5)

                Text("加载中...")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
            }
            .padding(Spacing.xl)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.large)
                    .fill(Color.glassBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: CornerRadius.large)
                            .stroke(Color.glassBorder, lineWidth: 1)
                    )
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("正在加载")
        .accessibilityAddTraits(.isModal)
    }
}

// MARK: - Error Toast (错误提示 - 简洁优雅风格)
struct ErrorToast: View {
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            // 简约圆点指示器
            Circle()
                .fill(Color.white.opacity(0.6))
                .frame(width: 6, height: 6)

            Text(message)
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.white.opacity(0.9))
                .lineLimit(1)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
        )
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("提示：\(message)")
        .accessibilityAddTraits(.isStaticText)
    }
}

#Preview {
    PlayerView()
        .environmentObject(AppState())
}
