import SwiftUI

// MARK: - Search View
/// 电台浏览与搜索界面 - 钛金属风格 + 地区分类
struct SearchView: View {
    @EnvironmentObject var appState: AppState
    @Binding var isPresented: Bool

    @State private var searchQuery: String = ""

    // 地区分类状态
    @State private var selectedRegion: RegionCategory = .china

    /// 所有电台按频率排序
    private var allStationsSorted: [Station] {
        appState.stations.sorted { station1, station2 in
            let freq1 = extractFrequency(from: station1.frequency)
            let freq2 = extractFrequency(from: station2.frequency)
            return freq1 < freq2
        }
    }

    /// 根据选中地区过滤的电台
    private var regionFilteredStations: [Station] {
        allStationsSorted.filter { station in
            selectedRegion.matches(station: station)
        }
    }

    /// 显示的电台列表：搜索时过滤，否则显示地区过滤后的电台
    private var displayedStations: [Station] {
        if searchQuery.isEmpty {
            return regionFilteredStations
        } else {
            // 在本地列表中过滤（名称、频率、国家）
            let query = searchQuery.lowercased()
            return allStationsSorted.filter { station in
                station.name.lowercased().contains(query) ||
                station.frequency.lowercased().contains(query) ||
                (station.country?.lowercased().contains(query) ?? false)
            }
        }
    }

    /// 按分类分组的电台（用于分段显示）
    private var groupedStations: [(category: StationCategory, stations: [Station])] {
        var result: [(category: StationCategory, stations: [Station])] = []

        for category in StationCategory.allCases {
            let stations = displayedStations.filter { $0.category == category }
            if !stations.isEmpty {
                result.append((category: category, stations: stations))
            }
        }

        return result
    }

    /// 提取频率数值用于排序
    private func extractFrequency(from frequency: String) -> Double {
        let pattern = #"(\d+\.?\d*)"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: frequency, range: NSRange(frequency.startIndex..., in: frequency)),
           let range = Range(match.range(at: 1), in: frequency) {
            return Double(frequency[range]) ?? 999
        }
        return 999
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 地区筛选（仅在非搜索模式下显示）
                if searchQuery.isEmpty {
                    filterBar
                }

                // 电台列表
                if displayedStations.isEmpty {
                    if !searchQuery.isEmpty {
                        noResultsState
                    } else {
                        noStationsInRegionState
                    }
                } else {
                    stationList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("广播电台")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $searchQuery,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "搜索电台"
            )
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") {
                        dismissSearch()
                    }
                    .foregroundColor(.white)
                }
            }
        }
        .tint(.timerActive)
    }

    // MARK: - Filter Bar
    private var filterBar: some View {
        Picker("地区", selection: $selectedRegion) {
            ForEach(RegionCategory.allCases) { region in
                Text(region.rawValue).tag(region)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
    }

    // MARK: - No Results State
    private var noResultsState: some View {
        ContentUnavailableView.search(text: searchQuery)
    }

    // MARK: - No Stations In Region State
    private var noStationsInRegionState: some View {
        ContentUnavailableView(
            "暂无电台",
            systemImage: "radio",
            description: Text("该地区暂无电台")
        )
    }

    // MARK: - Station List
    private var stationList: some View {
        List {
            ForEach(groupedStations, id: \.category) { group in
                Section(group.category.displayName) {
                    ForEach(group.stations) { station in
                        StationRow(
                            station: station,
                            isCurrentStation: station.id == appState.currentStation.id,
                            isActuallyPlaying: station.id == appState.currentStation.id && appState.isPlaying,
                            isFavorite: appState.isFavorite(station),
                            onSelect: { selectStation(station) },
                            onToggleFavorite: { appState.toggleFavorite(station) }
                        )
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - Actions

    private func selectStation(_ station: Station) {
        HapticFeedback.heavy()
        appState.playStation(station)
        dismissSearch()
    }

    private func dismissSearch() {
        HapticFeedback.light()
        isPresented = false
    }
}

// MARK: - Station Row (iOS原生List风格)
struct StationRow: View {
    let station: Station
    let isCurrentStation: Bool
    let isActuallyPlaying: Bool  // 当前电台且正在播放
    let isFavorite: Bool
    let onSelect: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.selection()
            onSelect()
        }) {
            HStack {
                // 电台信息
                VStack(alignment: .leading, spacing: 2) {
                    Text(station.name)
                        .font(.body)
                        .foregroundColor(.primary)

                    HStack(spacing: 6) {
                        Text(station.frequency)
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        // Apple Music 风格播放指示器 - 只有正在播放时才显示
                        if isActuallyPlaying {
                            AppleMusicIndicator(
                                isPlaying: true,
                                barCount: 3,
                                barWidth: 3,
                                barSpacing: 2,
                                minHeight: 4,
                                maxHeight: 12,
                                color: .timerActive
                            )
                        }
                    }
                }

                Spacer()
            }
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing) {
            Button {
                HapticFeedback.light()
                onToggleFavorite()
            } label: {
                Image(systemName: isFavorite ? "heart.slash" : "heart")
            }
            .tint(isFavorite ? .gray : .red)
        }
    }
}

// MARK: - Station List Card (带收藏功能)
struct StationListCard: View {
    let station: Station
    let isCurrentStation: Bool
    let isFavorite: Bool
    let onSelect: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        HStack(spacing: Spacing.m) {
            // 主内容区域 - 点击播放
            Button(action: {
                HapticFeedback.selection()
                onSelect()
            }) {
                HStack(spacing: Spacing.m) {
                    // Station icon
                    ZStack {
                        Circle()
                            .fill(Color.glassBackground)
                            .frame(width: 52, height: 52)

                        Image(systemName: station.iconSystemName)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(ThemeGradients.logo)
                    }

                    // Station info
                    VStack(alignment: .leading, spacing: 3) {
                        Text(station.name)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.textPrimary)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            Text(station.frequency)
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .foregroundColor(.textSecondary)

                            if let country = station.country {
                                Text("·")
                                    .foregroundColor(.textTertiary)
                                Text(StationListCard.localizedCountry(country))
                                    .font(.system(size: 12, weight: .regular))
                                    .foregroundColor(.textTertiary)
                            }
                        }
                    }

                    Spacer(minLength: 0)

                    // Playing indicator
                    if isCurrentStation {
                        // 正在播放指示器
                        HStack(spacing: 2) {
                            ForEach(0..<3, id: \.self) { index in
                                RoundedRectangle(cornerRadius: 1)
                                    .fill(Color.timerActive)
                                    .frame(width: 3, height: 12 + CGFloat(index) * 4)
                            }
                        }
                        .padding(.trailing, 4)
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())

            // 收藏按钮
            Button(action: {
                HapticFeedback.light()
                onToggleFavorite()
            }) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(isFavorite ? .red : .textTertiary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(ControlButtonStyle())
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s + 4)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.medium)
                .fill(isCurrentStation ? Color.glassBackgroundSelected : Color.glassBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: CornerRadius.medium)
                .stroke(
                    isCurrentStation ? Color.timerActive.opacity(0.4) : Color.glassBorder,
                    lineWidth: 1
                )
        )
    }

    /// 国家名称本地化
    static func localizedCountry(_ country: String) -> String {
        let countryMap: [String: String] = [
            "China": "中国",
            "CN": "中国",
            "Singapore": "新加坡",
            "SG": "新加坡",
            "United States": "美国",
            "US": "美国",
            "USA": "美国",
            "Hong Kong": "中国香港",
            "HK": "中国香港",
            "Taiwan": "台湾",
            "TW": "台湾",
            "Japan": "日本",
            "JP": "日本",
            "Korea": "韩国",
            "KR": "韩国",
            "United Kingdom": "英国",
            "UK": "英国",
            "GB": "英国",
        ]
        return countryMap[country] ?? country
    }
}

// MARK: - Search Result Card (兼容保留)
struct SearchResultCard: View {
    let station: Station
    let isCurrentStation: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.selection()
            action()
        }) {
            HStack(spacing: Spacing.m) {
                // Station icon
                Image(systemName: station.iconSystemName)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(ThemeGradients.logo)
                    .frame(width: 56, height: 56)

                // Station info
                VStack(alignment: .leading, spacing: 4) {
                    Text(station.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.textPrimary)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Text(station.frequency)
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundColor(.textSecondary)

                        if let country = station.country {
                            Text("·")
                                .foregroundColor(.textTertiary)
                            Text(FullInfoStationCard.localizedCountry(country))
                                .font(.system(size: 13, weight: .regular))
                                .foregroundColor(.textTertiary)
                        }
                    }
                }

                Spacer(minLength: 0)

                // Playing indicator or chevron
                if isCurrentStation {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.timerActive)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.textTertiary)
                }
            }
            .padding(Spacing.m + 4)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isCurrentStation ? Color.glassBackgroundSelected : Color.glassBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(
                        isCurrentStation ? Color.timerActive.opacity(0.4) : Color.glassBorder,
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(CardButtonStyle())
    }
}

// MARK: - Preview
#Preview {
    SearchView(isPresented: .constant(true))
        .environmentObject(AppState())
}
