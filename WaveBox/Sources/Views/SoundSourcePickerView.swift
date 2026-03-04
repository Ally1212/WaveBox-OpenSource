import SwiftUI

// MARK: - Sound Source Picker View (Nendo 折叠卡片风格)
/// 佐藤大 Nendo 工作室设计风格 - 堆叠卡片展开选择器
struct SoundSourcePickerView: View {
    @Binding var selectedSource: SoundSource
    @Binding var isPresented: Bool
    let onSourceSelected: (SoundSource) -> Void

    @State private var isExpanded = false
    @State private var hoveredIndex: Int? = nil

    private let sources = SoundSource.defaultSources
    private let cardHeight: CGFloat = 80
    private let collapsedOffset: CGFloat = 16  // 收起时卡片间距

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 半透明背景遮罩
                Color.black.opacity(isExpanded ? 0.6 : 0)
                    .ignoresSafeArea()
                    .onTapGesture {
                        dismissPicker()
                    }

                // 卡片堆叠
                VStack {
                    Spacer()

                    ZStack(alignment: .top) {
                        ForEach(Array(sources.enumerated().reversed()), id: \.element.id) { index, source in
                            NendoSourceCard(
                                source: source,
                                isSelected: source.id == selectedSource.id,
                                isExpanded: isExpanded,
                                index: index,
                                totalCount: sources.count,
                                isHovered: hoveredIndex == index,
                                onTap: {
                                    if isExpanded {
                                        selectSource(source)
                                    } else {
                                        expandCards()
                                    }
                                }
                            )
                            .offset(y: cardOffset(for: index))
                            .scaleEffect(cardScale(for: index))
                            .opacity(cardOpacity(for: index))
                            .zIndex(Double(sources.count - index))
                        }
                    }
                    .frame(height: isExpanded ? expandedHeight : collapsedHeight)
                    .padding(.horizontal, Spacing.l)

                    // 底部提示
                    Text(isExpanded ? "点击选择声音源" : "点击展开更多")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.textDim)
                        .padding(.top, Spacing.m)
                        .padding(.bottom, Spacing.xxl)
                        .opacity(0.8)
                }
            }
        }
        .onAppear {
            // 进入时自动展开
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                expandCards()
            }
        }
    }

    // MARK: - Computed Properties

    private var collapsedHeight: CGFloat {
        cardHeight + CGFloat(sources.count - 1) * collapsedOffset
    }

    private var expandedHeight: CGFloat {
        CGFloat(sources.count) * (cardHeight + Spacing.m) - Spacing.m
    }

    // MARK: - Card Layout Functions

    private func cardOffset(for index: Int) -> CGFloat {
        if isExpanded {
            // 展开状态：均匀分布
            return CGFloat(index) * (cardHeight + Spacing.m)
        } else {
            // 收起状态：堆叠效果
            return CGFloat(index) * collapsedOffset
        }
    }

    private func cardScale(for index: Int) -> CGFloat {
        if isExpanded {
            return 1.0
        } else {
            // 收起时，越往后的卡片越小
            let scaleReduction = CGFloat(index) * 0.03
            return max(0.85, 1.0 - scaleReduction)
        }
    }

    private func cardOpacity(for index: Int) -> CGFloat {
        if isExpanded {
            return 1.0
        } else {
            // 收起时，越往后越透明
            let opacityReduction = CGFloat(index) * 0.15
            return max(0.3, 1.0 - opacityReduction)
        }
    }

    // MARK: - Actions

    private func expandCards() {
        HapticFeedback.medium()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
            isExpanded = true
        }
    }

    private func collapseCards() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            isExpanded = false
        }
    }

    private func selectSource(_ source: SoundSource) {
        guard source.isAvailable else {
            // 不可用的声源 - 触觉提示
            HapticFeedback.warning()
            return
        }

        HapticFeedback.selection()
        selectedSource = source
        onSourceSelected(source)

        // 收起后关闭
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            isExpanded = false
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            isPresented = false
        }
    }

    private func dismissPicker() {
        HapticFeedback.light()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            isExpanded = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            isPresented = false
        }
    }
}

// MARK: - Nendo Style Source Card
/// 单张声音源卡片 - Nendo 风格
struct NendoSourceCard: View {
    let source: SoundSource
    let isSelected: Bool
    let isExpanded: Bool
    let index: Int
    let totalCount: Int
    let isHovered: Bool
    let onTap: () -> Void

    private let cardHeight: CGFloat = 80

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Spacing.m) {
                // 图标容器
                ZStack {
                    RoundedRectangle(cornerRadius: CornerRadius.medium)
                        .fill(source.isAvailable ? source.gradient : LinearGradient(
                            colors: [Color(hex: "3A3A3C"), Color(hex: "2C2C2E")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 52, height: 52)

                    Image(systemName: source.iconName)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(source.isAvailable ? .white : .textDim)
                }

                // 文字内容
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: Spacing.s) {
                        Text(source.name)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(source.isAvailable ? .textPrimary : .textDim)

                        if !source.isAvailable {
                            Text("即将推出")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.timerActive)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(Color.timerActive.opacity(0.15))
                                )
                        }
                    }

                    Text(source.description)
                        .font(.system(size: 13))
                        .foregroundColor(.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                // 选中指示器
                ZStack {
                    Circle()
                        .stroke(
                            isSelected ? Color.clear : Color.glassBorder,
                            lineWidth: 2
                        )
                        .frame(width: 24, height: 24)

                    if isSelected {
                        Circle()
                            .fill(Color.statusLive)
                            .frame(width: 24, height: 24)

                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    } else if source.isAvailable {
                        // 可用但未选中 - 空心圆
                        Circle()
                            .stroke(Color.glassBorder, lineWidth: 2)
                            .frame(width: 24, height: 24)
                    } else {
                        // 不可用 - 锁定图标
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.textDim)
                    }
                }
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.m)
            .frame(height: cardHeight)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.large)
                    .fill(isSelected ? Color.glassBackgroundSelected : Color.glassBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: CornerRadius.large)
                            .stroke(
                                isSelected ? Color.glassBorderSelected : Color.glassBorder,
                                lineWidth: 1
                            )
                    )
            )
            .shadow(
                color: .black.opacity(isExpanded ? 0.3 : 0.2),
                radius: isExpanded ? 12 : 8,
                y: isExpanded ? 6 : 4
            )
        }
        .buttonStyle(NendoCardButtonStyle())
        .disabled(!source.isAvailable && isExpanded)
    }
}

// MARK: - Nendo Card Button Style
struct NendoCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Flip Transition Modifier
/// 3D 翻转过渡效果 - 用于图标到卡片的变形
struct FlipTransition: ViewModifier {
    let isFlipped: Bool

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(
                .degrees(isFlipped ? 180 : 0),
                axis: (x: 0, y: 1, z: 0),
                perspective: 0.5
            )
            .opacity(isFlipped ? 0 : 1)
    }
}

extension View {
    func flipTransition(isFlipped: Bool) -> some View {
        modifier(FlipTransition(isFlipped: isFlipped))
    }
}

// MARK: - Preview
#Preview {
    ZStack {
        MinimalBackground()

        SoundSourcePickerView(
            selectedSource: .constant(SoundSource.defaultSources[0]),
            isPresented: .constant(true),
            onSourceSelected: { _ in }
        )
    }
}
