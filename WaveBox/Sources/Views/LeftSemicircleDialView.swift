import SwiftUI

// MARK: - Left Semicircle Dial View (深泽直人 - 无意识卡片风格)
/// 左半圆拨盘选择器 - 电台卡片沿弧线分布，右侧显示详情
struct LeftSemicircleDialView: View {
    @Binding var selectedStation: Station
    @Binding var isPresented: Bool
    let stations: [Station]
    let onStationSelected: (Station) -> Void

    // MARK: - State
    @State private var rotationAngle: Double = 0       // 当前旋转角度
    @State private var lastDragValue: CGFloat = 0      // 上次拖拽值
    @State private var selectedIndex: Int = 0          // 当前选中索引
    @State private var isAnimating: Bool = false       // 是否正在动画中
    @State private var showDetails: Bool = false       // 显示详情动画

    // MARK: - Constants
    private let arcRadius: CGFloat = 280               // 弧线半径
    private let cardWidth: CGFloat = 140               // 卡片宽度
    private let cardHeight: CGFloat = 48               // 卡片高度
    private let visibleCards: Int = 9                  // 可见卡片数量
    private let anglePerCard: Double = 18             // 每张卡片占据的角度

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景遮罩
                Color.black.opacity(0.85)
                    .ignoresSafeArea()
                    .onTapGesture {
                        dismissDial()
                    }

                HStack(spacing: 0) {
                    // 左侧：半圆弧拨盘
                    leftArcDial(in: geometry)
                        .frame(width: geometry.size.width * 0.5)

                    // 右侧：电台详情面板
                    rightDetailPanel(in: geometry)
                        .frame(width: geometry.size.width * 0.5)
                }
            }
        }
        .onAppear {
            // 初始化选中索引
            if let index = stations.firstIndex(where: { $0.id == selectedStation.id }) {
                selectedIndex = index
                rotationAngle = Double(index) * anglePerCard
            }
            // 延迟显示详情动画
            withAnimation(.easeOut(duration: 0.4).delay(0.2)) {
                showDetails = true
            }
        }
    }

    // MARK: - Left Arc Dial
    private func leftArcDial(in geometry: GeometryProxy) -> some View {
        ZStack {
            // 弧线装饰
            arcDecoration(in: geometry)

            // 电台卡片
            stationCards(in: geometry)

            // 选中指示器 (指针)
            selectionIndicator(in: geometry)
        }
        .contentShape(Rectangle())
        .gesture(rotationGesture)
    }

    // MARK: - Arc Decoration
    private func arcDecoration(in geometry: GeometryProxy) -> some View {
        let centerX: CGFloat = -arcRadius * 0.3
        let centerY: CGFloat = geometry.size.height / 2

        return ZStack {
            // 主弧线
            Path { path in
                path.addArc(
                    center: CGPoint(x: centerX, y: centerY),
                    radius: arcRadius,
                    startAngle: .degrees(-90),
                    endAngle: .degrees(90),
                    clockwise: false
                )
            }
            .stroke(
                Color.white.opacity(0.06),
                style: StrokeStyle(lineWidth: 2, lineCap: .round)
            )

            // 内弧线
            Path { path in
                path.addArc(
                    center: CGPoint(x: centerX, y: centerY),
                    radius: arcRadius - 60,
                    startAngle: .degrees(-80),
                    endAngle: .degrees(80),
                    clockwise: false
                )
            }
            .stroke(
                Color.white.opacity(0.03),
                style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [4, 8])
            )

            // 刻度点
            ForEach(0..<19) { i in
                let angle = Double(i - 9) * 10 - 90
                let x = centerX + arcRadius * cos(angle * .pi / 180)
                let y = centerY + arcRadius * sin(angle * .pi / 180)

                Circle()
                    .fill(Color.white.opacity(i == 9 ? 0.3 : 0.08))
                    .frame(width: i == 9 ? 4 : 2, height: i == 9 ? 4 : 2)
                    .position(x: x, y: y)
            }
        }
    }

    // MARK: - Station Cards
    private func stationCards(in geometry: GeometryProxy) -> some View {
        let centerX: CGFloat = -arcRadius * 0.3
        let centerY: CGFloat = geometry.size.height / 2

        return ZStack {
            ForEach(Array(stations.enumerated()), id: \.element.id) { index, station in
                let cardAngle = angleForCard(at: index)
                let normalizedAngle = normalizeAngle(cardAngle)
                let isVisible = abs(normalizedAngle) < Double(visibleCards) * anglePerCard / 2

                if isVisible {
                    let opacity = cardOpacity(for: normalizedAngle)
                    let scale = cardScale(for: normalizedAngle)
                    let isSelected = index == selectedIndex

                    // 计算卡片位置 (沿弧线分布)
                    let displayAngle = normalizedAngle - 90
                    let x = centerX + arcRadius * cos(displayAngle * .pi / 180)
                    let y = centerY + arcRadius * sin(displayAngle * .pi / 180)

                    DialStationCard(
                        station: station,
                        isSelected: isSelected,
                        angle: displayAngle
                    )
                    .frame(width: cardWidth, height: cardHeight)
                    .scaleEffect(scale)
                    .opacity(opacity)
                    .position(x: x, y: y)
                    .zIndex(isSelected ? 100 : Double(50 - abs(Int(normalizedAngle))))
                    .onTapGesture {
                        selectStation(at: index)
                    }
                }
            }
        }
    }

    // MARK: - Selection Indicator
    private func selectionIndicator(in geometry: GeometryProxy) -> some View {
        let centerY: CGFloat = geometry.size.height / 2
        let indicatorX: CGFloat = arcRadius * 0.65

        return ZStack {
            // 指针三角形
            Path { path in
                path.move(to: CGPoint(x: indicatorX + 20, y: centerY))
                path.addLine(to: CGPoint(x: indicatorX + 8, y: centerY - 8))
                path.addLine(to: CGPoint(x: indicatorX + 8, y: centerY + 8))
                path.closeSubpath()
            }
            .fill(Color.timerActive)

            // 发光效果
            Path { path in
                path.move(to: CGPoint(x: indicatorX + 20, y: centerY))
                path.addLine(to: CGPoint(x: indicatorX + 8, y: centerY - 8))
                path.addLine(to: CGPoint(x: indicatorX + 8, y: centerY + 8))
                path.closeSubpath()
            }
            .fill(Color.timerActive.opacity(0.5))
            .blur(radius: 8)
        }
    }

    // MARK: - Right Detail Panel
    private func rightDetailPanel(in geometry: GeometryProxy) -> some View {
        let currentStation = stations[safe: selectedIndex] ?? selectedStation

        return VStack(spacing: Spacing.l) {
            Spacer()

            // 电台图标
            ZStack {
                // 外圈光晕
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.timerActive.opacity(0.3),
                                Color.timerActive.opacity(0)
                            ],
                            center: .center,
                            startRadius: 30,
                            endRadius: 80
                        )
                    )
                    .frame(width: 160, height: 160)

                // 图标背景
                Circle()
                    .fill(currentStation.iconGradient)
                    .frame(width: 100, height: 100)
                    .shadow(color: .black.opacity(0.3), radius: 20, y: 10)

                // 图标
                Image(systemName: currentStation.iconSystemName)
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundColor(.white)
            }
            .opacity(showDetails ? 1 : 0)
            .scaleEffect(showDetails ? 1 : 0.8)

            // 电台名称
            Text(currentStation.name)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.textPrimary)
                .opacity(showDetails ? 1 : 0)
                .offset(y: showDetails ? 0 : 20)

            // 频率
            Text(currentStation.frequency)
                .font(.system(size: 17, weight: .medium, design: .monospaced))
                .foregroundColor(.timerActive)
                .opacity(showDetails ? 1 : 0)
                .offset(y: showDetails ? 0 : 20)

            // 分类标签
            HStack(spacing: Spacing.s) {
                if let country = currentStation.country {
                    CategoryTag(text: country, icon: "globe")
                }
                CategoryTag(text: currentStation.category.displayName, icon: currentStation.iconSystemName)
            }
            .opacity(showDetails ? 1 : 0)
            .offset(y: showDetails ? 0 : 20)

            Spacer()

            // 确认选择按钮
            Button(action: {
                confirmSelection()
            }) {
                HStack(spacing: Spacing.s) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20, weight: .semibold))
                    Text("选择此电台")
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, Spacing.xl)
                .padding(.vertical, Spacing.m)
                .background(
                    Capsule()
                        .fill(Color.timerActive)
                )
                .shadow(color: Color.timerActive.opacity(0.4), radius: 12, y: 6)
            }
            .opacity(showDetails ? 1 : 0)
            .scaleEffect(showDetails ? 1 : 0.9)
            .padding(.bottom, Spacing.xxl)
        }
        .padding(.horizontal, Spacing.l)
    }

    // MARK: - Rotation Gesture
    private var rotationGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                let dragDelta = value.translation.height - lastDragValue
                lastDragValue = value.translation.height

                // 转换拖拽距离为角度
                let angleDelta = Double(dragDelta) * 0.3
                rotationAngle += angleDelta

                // 计算新的选中索引
                let newIndex = Int(round(rotationAngle / anglePerCard))
                let clampedIndex = max(0, min(stations.count - 1, newIndex))

                if clampedIndex != selectedIndex {
                    selectedIndex = clampedIndex
                    HapticFeedback.selection()
                }
            }
            .onEnded { _ in
                lastDragValue = 0
                snapToNearestStation()
            }
    }

    // MARK: - Helper Functions

    private func angleForCard(at index: Int) -> Double {
        Double(index) * anglePerCard - rotationAngle
    }

    private func normalizeAngle(_ angle: Double) -> Double {
        angle
    }

    private func cardOpacity(for angle: Double) -> Double {
        let maxAngle = Double(visibleCards) * anglePerCard / 2
        let normalizedDistance = abs(angle) / maxAngle
        return max(0, 1 - normalizedDistance * 0.8)
    }

    private func cardScale(for angle: Double) -> Double {
        let maxAngle = Double(visibleCards) * anglePerCard / 2
        let normalizedDistance = abs(angle) / maxAngle
        return max(0.6, 1 - normalizedDistance * 0.3)
    }

    private func snapToNearestStation() {
        let targetAngle = Double(selectedIndex) * anglePerCard

        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            rotationAngle = targetAngle
        }
    }

    private func selectStation(at index: Int) {
        guard index != selectedIndex else { return }

        HapticFeedback.medium()

        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            selectedIndex = index
            rotationAngle = Double(index) * anglePerCard
        }

        // 更新详情面板
        withAnimation(.easeOut(duration: 0.2)) {
            showDetails = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.easeOut(duration: 0.3)) {
                showDetails = true
            }
        }
    }

    private func confirmSelection() {
        guard let station = stations[safe: selectedIndex] else { return }

        HapticFeedback.heavy()
        selectedStation = station
        onStationSelected(station)

        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isPresented = false
        }
    }

    private func dismissDial() {
        HapticFeedback.light()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isPresented = false
        }
    }
}

// MARK: - Dial Station Card (深泽直人风格卡片)
struct DialStationCard: View {
    let station: Station
    let isSelected: Bool
    let angle: Double

    var body: some View {
        HStack(spacing: Spacing.s) {
            // 小图标
            Image(systemName: station.iconSystemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(isSelected ? .timerActive : .textSecondary)

            // 电台名称 (简短版)
            Text(shortName)
                .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                .foregroundColor(isSelected ? .textPrimary : .textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.medium)
                .fill(isSelected ? Color.glassBackgroundSelected : Color.glassBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: CornerRadius.medium)
                .stroke(
                    isSelected ? Color.timerActive.opacity(0.6) : Color.glassBorder,
                    lineWidth: isSelected ? 1.5 : 1
                )
        )
        .shadow(
            color: isSelected ? Color.timerActive.opacity(0.3) : Color.black.opacity(0.2),
            radius: isSelected ? 8 : 4,
            y: 2
        )
        // 沿弧线旋转，使卡片朝向圆心
        .rotationEffect(.degrees(angle + 90))
    }

    // 简短名称 (最多6个字符)
    private var shortName: String {
        let name = station.name
        if name.count <= 8 {
            return name
        }
        return String(name.prefix(6)) + "..."
    }
}

// MARK: - Category Tag
struct CategoryTag: View {
    let text: String
    let icon: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
            Text(text)
                .font(.system(size: 11, weight: .medium))
        }
        .foregroundColor(.textSecondary)
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color.glassBackground)
        )
        .overlay(
            Capsule()
                .stroke(Color.glassBorder, lineWidth: 1)
        )
    }
}

// MARK: - Station Category Extension
extension StationCategory {
    var displayName: String {
        switch self {
        case .traffic:
            return "交通"
        case .news:
            return "新闻"
        case .music:
            return "音乐"
        case .voice:
            return "财经"
        case .classic:
            return "经典"
        }
    }
}

// MARK: - Safe Array Access
extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Preview
#Preview {
    ZStack {
        Color.black.ignoresSafeArea()

        LeftSemicircleDialView(
            selectedStation: .constant(Station.placeholder),
            isPresented: .constant(true),
            stations: [Station.placeholder],
            onStationSelected: { _ in }
        )
    }
}
