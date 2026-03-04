import SwiftUI

// MARK: - Station Tab Type (电台标签页类型)
enum StationTab {
    case all
    case favorites
}


// MARK: - Semicircle Dial View (半圆转盘 - 全屏版)
/// 左侧半圆转盘电台选择器 - 左手滑动，右箭头指示
struct CircularCarouselView: View {
    @Binding var selectedStation: Station
    @Binding var isPresented: Bool
    let stations: [Station]
    @Binding var favoriteStations: [Station]  // 改为 @Binding 以响应收藏变化
    let onStationSelected: (Station) -> Void
    var initialTab: StationTab = .all  // 初始显示的标签页

    // MARK: - Environment
    @EnvironmentObject private var appState: AppState

    // MARK: - State
    @State private var selectedTab: StationTab = .all
    @State private var rotationAngle: Double = 0
    @State private var selectedIndex: Int = 0
    @State private var isDragging: Bool = false
    @State private var showContent: Bool = false
    @State private var lastDragValue: CGFloat = 0

    // MARK: - Layout Constants
    private let arcRadius: CGFloat = 380           // 更大的弧线半径
    private let cardWidth: CGFloat = 220           // 更宽的卡片
    private let cardHeight: CGFloat = 88           // 更高的卡片
    private let anglePerCard: Double = 20          // 卡片角度间距
    private let visibleCards: Int = 7              // 可见卡片数量

    // 按FM频率排序的电台列表
    private var sortedStations: [Station] {
        let sourceStations = selectedTab == .favorites ? favoriteStations : stations
        return sourceStations.sorted { station1, station2 in
            let freq1 = extractFrequency(from: station1.frequency)
            let freq2 = extractFrequency(from: station2.frequency)
            return freq1 < freq2
        }
    }

    // 从频率字符串提取数字（如 "FM 99.2" -> 99.2）
    private func extractFrequency(from string: String) -> Double {
        let pattern = "[0-9]+\\.?[0-9]*"
        if let range = string.range(of: pattern, options: .regularExpression) {
            return Double(string[range]) ?? 999
        }
        return 999 // 非FM频率放到最后
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景
                backgroundView

                // 半圆转盘 - 全屏
                dialSection(in: geometry)

                // Tab switcher 放在最上层，确保点击优先
                tabSwitcher
            }
        }
        .onAppear {
            initializeView()
        }
    }

    // MARK: - Tab Switcher (独立视图，确保点击优先)
    private var tabSwitcher: some View {
        VStack {
            HStack(spacing: Spacing.m) {
                Spacer()

                TabButton(
                    title: "全部",
                    isSelected: selectedTab == .all,
                    action: {
                        switchTab(to: .all)
                    }
                )

                TabButton(
                    title: "收藏",
                    isSelected: selectedTab == .favorites,
                    action: {
                        switchTab(to: .favorites)
                    }
                )
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, 60)

            Spacer()
        }
        .opacity(showContent ? 1 : 0)
        .animation(.easeOut(duration: 0.4).delay(0.1), value: showContent)
    }

    // MARK: - Background
    private var backgroundView: some View {
        ZStack {
            // 深色背景 - 点击取消选择（不切换电台）
            Color.black.opacity(0.95)
                .ignoresSafeArea()
                .onTapGesture {
                    cancelSelection()
                }

            // 左侧光晕
            RadialGradient(
                colors: [
                    Color.timerActive.opacity(0.08),
                    Color.clear
                ],
                center: UnitPoint(x: -0.2, y: 0.5),
                startRadius: 100,
                endRadius: 600
            )
            .ignoresSafeArea()

        }
    }

    // MARK: - Dial Section (全屏)
    private func dialSection(in geometry: GeometryProxy) -> some View {
        let centerX: CGFloat = -arcRadius * 0.55   // 圆心在屏幕左侧外
        let centerY: CGFloat = geometry.size.height / 2

        return ZStack {
            // 如果是收藏标签页且收藏为空，显示空状态
            if selectedTab == .favorites && favoriteStations.isEmpty {
                emptyFavoritesView
            } else {
                // 弧线装饰
                arcDecoration(centerX: centerX, centerY: centerY)

                // 电台卡片
                stationCards(centerX: centerX, centerY: centerY)

                // 右箭头指示器
                arrowIndicator(centerY: centerY, screenWidth: geometry.size.width)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            // 点击空白处取消选择
            cancelSelection()
        }
        .gesture(sortedStations.isEmpty ? nil : rotationGesture)
    }

    // MARK: - Empty Favorites View (收藏为空的空状态)
    private var emptyFavoritesView: some View {
        VStack(spacing: Spacing.l) {
            // 心形图标
            Image(systemName: "heart.slash")
                .font(.system(size: 60, weight: .thin))
                .foregroundColor(.textTertiary)

            VStack(spacing: Spacing.s) {
                Text("暂无收藏电台")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.textPrimary)

                Text("点击电台卡片上的心形按钮\n即可收藏你喜爱的电台")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.textTertiary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            // 提示切换到全部标签页
            Button(action: {
                switchTab(to: .all)
            }) {
                HStack(spacing: Spacing.xs) {
                    Image(systemName: "radio")
                        .font(.system(size: 14, weight: .medium))
                    Text("浏览全部电台")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(.timerActive)
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, Spacing.m)
                .background(
                    Capsule()
                        .fill(Color.timerActive.opacity(0.15))
                )
                .overlay(
                    Capsule()
                        .stroke(Color.timerActive.opacity(0.3), lineWidth: 1)
                )
            }
            .buttonStyle(ControlButtonStyle())
            .padding(.top, Spacing.m)
        }
        .opacity(showContent ? 1 : 0)
        .animation(.easeOut(duration: 0.5), value: showContent)
    }

    // MARK: - Arc Decoration
    private func arcDecoration(centerX: CGFloat, centerY: CGFloat) -> some View {
        ZStack {
            // 外弧线 - 发光效果
            Circle()
                .trim(from: 0.25, to: 0.75)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.timerActive.opacity(0.4),
                            Color.timerActive.opacity(0.15),
                            Color.timerActive.opacity(0.4)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                )
                .frame(width: arcRadius * 2, height: arcRadius * 2)
                .position(x: centerX, y: centerY)
                .blur(radius: 3)

            // 主弧线
            Circle()
                .trim(from: 0.25, to: 0.75)
                .stroke(
                    Color.white.opacity(0.06),
                    style: StrokeStyle(lineWidth: 1, lineCap: .round)
                )
                .frame(width: arcRadius * 2, height: arcRadius * 2)
                .position(x: centerX, y: centerY)
        }
        .opacity(showContent ? 1 : 0)
        .animation(.easeOut(duration: 0.5), value: showContent)
    }

    // MARK: - Station Cards
    private func stationCards(centerX: CGFloat, centerY: CGFloat) -> some View {
        ZStack {
            ForEach(Array(sortedStations.enumerated()), id: \.element.id) { index, station in
                let cardAngle = angleForCard(at: index)
                let isVisible = abs(cardAngle) < Double(visibleCards) * anglePerCard / 2 + anglePerCard

                if isVisible {
                    let rad = cardAngle * .pi / 180
                    let x = centerX + arcRadius * cos(rad)
                    let y = centerY + arcRadius * sin(rad)
                    let isSelected = index == selectedIndex
                    let opacity = cardOpacity(for: cardAngle)
                    let scale = cardScale(for: cardAngle)

                    // 判断此电台是否正在播放
                    let isCurrentlyPlaying = appState.isPlaying && appState.currentStation.id == station.id

                    FullInfoStationCard(
                        station: station,
                        isSelected: isSelected,
                        isCurrentlyPlaying: isCurrentlyPlaying
                    )
                    .frame(width: cardWidth, height: cardHeight)
                    .scaleEffect(scale)
                    .opacity(opacity)
                    .position(x: x, y: y)
                    .zIndex(isSelected ? 100 : Double(50 - abs(Int(cardAngle))))
                    .onTapGesture {
                        selectCard(at: index)
                    }
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: selectedIndex)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: rotationAngle)
                }
            }
        }
        .id(selectedTab)  // 强制在切换标签时重建视图
        .opacity(showContent ? 1 : 0)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: selectedTab)
    }

    // MARK: - Radio Tuner Indicator (拟物化收音机调谐指针 - 放大版)
    private func arrowIndicator(centerY: CGFloat, screenWidth: CGFloat) -> some View {
        let indicatorX: CGFloat = screenWidth - 30

        return ZStack {
            // 指针底座 - 金属质感圆形
            ZStack {
                // 外圈 - 深色金属边框
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(white: 0.3),
                                Color(white: 0.15),
                                Color(white: 0.25)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 44, height: 44)

                // 内圈 - 银色金属
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(white: 0.7),
                                Color(white: 0.5),
                                Color(white: 0.6)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 36, height: 36)

                // 中心红点
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.red.opacity(0.9),
                                Color(red: 0.7, green: 0, blue: 0)
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 10
                        )
                    )
                    .frame(width: 20, height: 20)
                    .shadow(color: Color.red.opacity(0.6), radius: 6)
            }
            .offset(x: 28)

            // 指针主体 - 红色金属针
            HStack(spacing: 0) {
                // 尖端
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 4))
                    path.addLine(to: CGPoint(x: 14, y: 0))
                    path.addLine(to: CGPoint(x: 14, y: 8))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.9, green: 0.1, blue: 0.1),
                            Color(red: 0.7, green: 0, blue: 0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 14, height: 8)

                // 针身
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.85, green: 0.1, blue: 0.1),
                                Color(red: 0.6, green: 0, blue: 0),
                                Color(red: 0.75, green: 0.05, blue: 0.05)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 44, height: 6)
            }
            .shadow(color: Color.black.opacity(0.5), radius: 3, y: 2)
            .shadow(color: Color.red.opacity(0.5), radius: 10)
        }
        .position(x: indicatorX, y: centerY)
        .opacity(showContent ? 1 : 0)
        .animation(.easeOut(duration: 0.4).delay(0.2), value: showContent)
    }

    // MARK: - Rotation Gesture
    private var rotationGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                isDragging = true
                let dragDelta = value.translation.height - lastDragValue
                lastDragValue = value.translation.height

                // 垂直拖拽转换为旋转角度 (反向：向上滑动增加角度)
                let sensitivity: Double = 0.3
                rotationAngle -= Double(dragDelta) * sensitivity

                // 更新选中索引
                let newIndex = Int(round(rotationAngle / anglePerCard))
                let clampedIndex = max(0, min(sortedStations.count - 1, newIndex))

                if clampedIndex != selectedIndex {
                    selectedIndex = clampedIndex
                    HapticFeedback.heavy()
                }
            }
            .onEnded { _ in
                isDragging = false
                lastDragValue = 0
                snapToNearestStation()
            }
    }

    // MARK: - Helper Functions

    private func angleForCard(at index: Int) -> Double {
        Double(index) * anglePerCard - rotationAngle
    }

    private func cardOpacity(for angle: Double) -> Double {
        let maxAngle = Double(visibleCards) * anglePerCard / 2
        let normalizedDistance = abs(angle) / maxAngle
        return max(0.1, 1 - normalizedDistance * 0.75)
    }

    private func cardScale(for angle: Double) -> Double {
        let maxAngle = Double(visibleCards) * anglePerCard / 2
        let normalizedDistance = abs(angle) / maxAngle
        return max(0.7, 1 - normalizedDistance * 0.25)
    }

    private func snapToNearestStation() {
        let targetAngle = Double(selectedIndex) * anglePerCard

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            rotationAngle = targetAngle
        }
    }

    private func selectCard(at index: Int) {
        // 如果点击已选中的卡片，确认选择并播放
        if index == selectedIndex {
            confirmSelection()
            return
        }

        HapticFeedback.heavy()

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            selectedIndex = index
            rotationAngle = Double(index) * anglePerCard
        }
    }

    private func initializeView() {
        // 根据 initialTab 设置当前选中的标签页
        selectedTab = initialTab

        // 根据当前标签页的电台列表查找选中的电台
        if let index = sortedStations.firstIndex(where: { $0.id == selectedStation.id }) {
            selectedIndex = index
            rotationAngle = Double(index) * anglePerCard
        } else {
            // 如果在当前列表中找不到，重置到第一个
            selectedIndex = 0
            rotationAngle = 0
        }

        withAnimation(.easeOut(duration: 0.5)) {
            showContent = true
        }
    }

    private func confirmSelection() {
        guard let station = sortedStations[safe: selectedIndex] else { return }

        HapticFeedback.heavy()
        selectedStation = station
        onStationSelected(station)

        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isPresented = false
        }
    }

    // MARK: - Cancel Selection (取消选择 - 不切换电台)
    private func cancelSelection() {
        HapticFeedback.light()

        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isPresented = false
        }
    }

    // MARK: - Tab Switching
    private func switchTab(to tab: StationTab) {
        guard tab != selectedTab else { return }

        HapticFeedback.selection()

        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            selectedTab = tab
            selectedIndex = 0
            rotationAngle = 0
        }
    }
}

// MARK: - Full Info Station Card (完整信息卡片)
struct FullInfoStationCard: View {
    let station: Station
    let isSelected: Bool
    var isCurrentlyPlaying: Bool = false  // 是否正在播放此电台

    // 国家名称中文化
    static func localizedCountry(_ country: String) -> String {
        switch country.lowercased() {
        case "china": return "中国"
        case "singapore": return "新加坡"
        case "hong kong": return "香港"
        case "united states": return "美国"
        case "taiwan": return "台湾"
        case "japan": return "日本"
        case "korea", "south korea": return "韩国"
        case "uk", "united kingdom": return "英国"
        case "australia": return "澳洲"
        case "canada": return "加拿大"
        case "malaysia": return "马来西亚"
        default: return country
        }
    }

    var body: some View {
        HStack(spacing: Spacing.m) {
            // 图标 / 声浪动画
            ZStack {
                if isCurrentlyPlaying {
                    // 正在播放时显示声浪动画 - 与首页一致
                    AppleMusicIndicator(
                        isPlaying: true,
                        barCount: 3,
                        barWidth: 3,
                        barSpacing: 2,
                        minHeight: 4,
                        maxHeight: 12,
                        color: .violetPrimary
                    )
                } else {
                    // 未播放时显示图标
                    Image(systemName: station.iconSystemName)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(isSelected ? .timerActive : .textSecondary)
                }
            }
            .frame(width: 40, height: 40)

            // 电台信息
            VStack(alignment: .leading, spacing: 4) {
                // 名称
                Text(station.name)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(isSelected ? .textPrimary : .textSecondary)
                    .lineLimit(1)

                // 频率
                Text(station.frequency)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundColor(isSelected ? .timerActive : .textTertiary)

                // 地区/分类标签（只保留地区和类型）
                HStack(spacing: 6) {
                    if let country = station.country {
                        MiniTag(text: Self.localizedCountry(country))
                    }
                    MiniTag(text: station.category.displayName)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.leading, Spacing.m)
        .padding(.trailing, Spacing.s)
        .padding(.vertical, Spacing.m)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .fill(isSelected ? Color.glassBackgroundSelected : Color.glassBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .stroke(
                    isSelected ? Color.timerActive.opacity(0.6) : Color.glassBorder,
                    lineWidth: isSelected ? 2 : 1
                )
        )
        .shadow(
            color: isSelected ? Color.timerActive.opacity(0.25) : Color.black.opacity(0.35),
            radius: isSelected ? 16 : 8,
            y: 5
        )
    }
}

// MARK: - Mini Tag (小标签)
struct MiniTag: View {
    let text: String
    var isHighlight: Bool = false

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .medium))
            .foregroundColor(isHighlight ? .timerActive : .textTertiary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(isHighlight ? Color.timerActive.opacity(0.15) : Color.white.opacity(0.06))
            )
    }
}

// MARK: - Tab Button
struct TabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.medium()
            action()
        }) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(isSelected ? .textPrimary : .textTertiary)
                .padding(.horizontal, Spacing.l + 4)
                .padding(.vertical, Spacing.s + 4)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.glassBackgroundSelected : Color.clear)
                )
                .overlay(
                    Capsule()
                        .stroke(
                            isSelected ? Color.timerActive.opacity(0.4) : Color.glassBorder,
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(ControlButtonStyle())
        .contentShape(Capsule())
    }
}

// MARK: - Preview
#Preview {
    ZStack {
        Color.black.ignoresSafeArea()

        CircularCarouselView(
            selectedStation: .constant(Station.placeholder),
            isPresented: .constant(true),
            stations: [Station.placeholder],
            favoriteStations: .constant([]),
            onStationSelected: { _ in }
        )
        .environmentObject(AppState())
    }
}
