import SwiftUI

// MARK: - Region Tab Bar
/// 地区分类标签栏 - iOS原生Segmented Control风格
struct RegionTabBar: View {
    @Binding var selectedRegion: RegionCategory
    let onSelect: (RegionCategory) -> Void

    @Namespace private var animation

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(RegionCategory.allCases) { region in
                    RegionTab(
                        region: region,
                        isSelected: selectedRegion == region,
                        animation: animation,
                        onSelect: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                selectedRegion = region
                            }
                            HapticFeedback.selection()
                            onSelect(region)
                        }
                    )
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white.opacity(0.08))
            )
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.s)
        }
    }
}

// MARK: - Region Tab
/// 单个地区标签 - iOS原生风格
struct RegionTab: View {
    let region: RegionCategory
    let isSelected: Bool
    var animation: Namespace.ID
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 5) {
                Image(systemName: region.iconName)
                    .font(.system(size: 11, weight: .medium))

                Text(region.rawValue)
                    .font(.system(size: 13, weight: .medium))
            }
            .foregroundColor(isSelected ? .white : .textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color.white.opacity(0.2))
                        .matchedGeometryEffect(id: "regionTab", in: animation)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Province Chip Bar
/// 省份标签栏 - iOS原生Filter Pills风格
struct ProvinceChipBar: View {
    @Binding var selectedProvince: ChinaProvince
    let onSelect: (ChinaProvince) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ChinaProvince.allCases) { province in
                        ProvinceChip(
                            province: province,
                            isSelected: selectedProvince == province,
                            onSelect: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    selectedProvince = province
                                }
                                HapticFeedback.light()
                                onSelect(province)

                                // 自动滚动到选中项
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    proxy.scrollTo(province.id, anchor: .center)
                                }
                            }
                        )
                        .id(province.id)
                    }
                }
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, 6)
            }
        }
    }
}

// MARK: - Province Chip
/// 单个省份标签 - iOS原生Chip风格
struct ProvinceChip: View {
    let province: ChinaProvince
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            Text(province.rawValue)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isSelected ? .black : .textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.timerActive : Color.white.opacity(0.08))
                )
        }
        .buttonStyle(PlainButtonStyle())
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isSelected)
    }
}

// MARK: - Category Section Header
/// 分类段头 - iOS原生List Section Header风格
struct CategorySectionHeader: View {
    let category: StationCategory
    let count: Int

    var body: some View {
        HStack(spacing: 6) {
            Text(category.displayName.uppercased())
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.textTertiary)

            Text("·")
                .foregroundColor(.textTertiary)

            Text("\(count)")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.textTertiary)

            Spacer()
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.l)
        .padding(.bottom, Spacing.s)
    }
}

// MARK: - Preview
#Preview("Region Tab Bar") {
    ZStack {
        Color.black.ignoresSafeArea()

        VStack(spacing: Spacing.l) {
            RegionTabBar(
                selectedRegion: .constant(.china),
                onSelect: { _ in }
            )

            ProvinceChipBar(
                selectedProvince: .constant(.hebei),
                onSelect: { _ in }
            )

            CategorySectionHeader(category: .traffic, count: 5)

            Spacer()
        }
        .padding(.top, 60)
    }
}
