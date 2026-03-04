import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Control Console Entry
struct ControlConsoleEntry: TimelineEntry {
    let date: Date
    let station: SharedStation?
    let isPlaying: Bool
    let isFavorite: Bool
    let sleepTimerEndDate: Date?
    let recentStations: [SharedStation]

    var sleepTimerRemaining: TimeInterval? {
        guard let endDate = sleepTimerEndDate else { return nil }
        let remaining = endDate.timeIntervalSinceNow
        return remaining > 0 ? remaining : nil
    }

    static var placeholder: ControlConsoleEntry {
        ControlConsoleEntry(
            date: Date(),
            station: .placeholder,
            isPlaying: false,
            isFavorite: false,
            sleepTimerEndDate: nil,
            recentStations: SharedStation.previewStations
        )
    }

    static var empty: ControlConsoleEntry {
        ControlConsoleEntry(
            date: Date(),
            station: nil,
            isPlaying: false,
            isFavorite: false,
            sleepTimerEndDate: nil,
            recentStations: []
        )
    }
}

// MARK: - Control Console Provider
struct ControlConsoleProvider: TimelineProvider {
    typealias Entry = ControlConsoleEntry

    private let sharedDefaults = SharedUserDefaults.shared

    func placeholder(in context: Context) -> ControlConsoleEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (ControlConsoleEntry) -> Void) {
        completion(createEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ControlConsoleEntry>) -> Void) {
        var entries: [ControlConsoleEntry] = []
        let currentDate = Date()

        // 如果有定时器，生成多个 entry 以更新倒计时
        if let endDate = sharedDefaults.sleepTimerEndDate, endDate > currentDate {
            let minutesRemaining = min(Int(endDate.timeIntervalSince(currentDate) / 60), 60)

            for minute in 0...minutesRemaining {
                let entryDate = currentDate.addingTimeInterval(TimeInterval(minute * 60))
                entries.append(createEntry(at: entryDate))
            }

            let timeline = Timeline(entries: entries, policy: .after(endDate))
            completion(timeline)
        } else {
            // 无定时器，常规刷新
            let entry = createEntry()
            let refreshInterval: TimeInterval = sharedDefaults.isPlaying ? 300 : 900
            let timeline = Timeline(entries: [entry], policy: .after(currentDate.addingTimeInterval(refreshInterval)))
            completion(timeline)
        }
    }

    private func createEntry(at date: Date = Date()) -> ControlConsoleEntry {
        let station = sharedDefaults.currentStation

        return ControlConsoleEntry(
            date: date,
            station: station,
            isPlaying: sharedDefaults.isPlaying,
            isFavorite: station.map { sharedDefaults.isFavorite($0.id) } ?? false,
            sleepTimerEndDate: sharedDefaults.sleepTimerEndDate,
            recentStations: Array(sharedDefaults.recentStations.prefix(3))
        )
    }
}

// MARK: - Control Console View
struct ControlConsoleView: View {
    let entry: ControlConsoleEntry

    var body: some View {
        VStack(spacing: 0) {
            // 顶部：电台信息
            topSection
                .padding(.horizontal, WidgetSpacing.l)
                .padding(.top, WidgetSpacing.l)

            Spacer()

            // 中部：播放控制
            controlSection
                .padding(.vertical, WidgetSpacing.m)

            Spacer()

            // 底部：状态 + 最近播放
            bottomSection
                .padding(.horizontal, WidgetSpacing.l)
                .padding(.bottom, WidgetSpacing.l)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .widgetURL(URL(string: "wavebox://open"))
    }

    // MARK: - Top Section

    private var topSection: some View {
        HStack(spacing: WidgetSpacing.m) {
            // 电台图标
            ZStack {
                Circle()
                    .fill(Color.widgetIconBackground)
                    .frame(width: 56, height: 56)

                if let station = entry.station {
                    Image(systemName: station.category.iconName)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(Color.widgetAccent)
                } else {
                    Image(systemName: "radio")
                        .font(.system(size: 24))
                        .foregroundStyle(Color.widgetTextTertiary)
                }

                // 播放状态
                if entry.isPlaying {
                    Circle()
                        .fill(Color.widgetStatusLive)
                        .frame(width: 10, height: 10)
                        .offset(x: 20, y: 20)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                // 电台名称
                Text(entry.station?.name ?? "WaveBox")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.widgetTextPrimary)
                    .lineLimit(1)

                // 频率 + 分类
                HStack(spacing: 6) {
                    Text(entry.station?.frequency ?? "--")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(Color.widgetTextSecondary)

                    if let category = entry.station?.category {
                        Text(category.displayName)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.widgetAccent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(Color.widgetAccent.opacity(0.15))
                            )
                    }
                }
            }

            Spacer()

            // 收藏按钮
            Button(intent: ToggleFavoriteIntent()) {
                Image(systemName: entry.isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 20))
                    .foregroundStyle(entry.isFavorite ? Color.widgetTimerActive : Color.widgetTextSecondary)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Control Section

    private var controlSection: some View {
        HStack(spacing: 28) {
            // 上一个
            Button(intent: PreviousStationIntent()) {
                controlButton(icon: "backward.end.fill", size: 44, isPrimary: false)
            }
            .buttonStyle(.plain)

            // 播放/暂停
            Button(intent: PlayPauseIntent()) {
                controlButton(
                    icon: entry.isPlaying ? "pause.fill" : "play.fill",
                    size: 64,
                    isPrimary: true
                )
            }
            .buttonStyle(.plain)

            // 下一个
            Button(intent: NextStationIntent()) {
                controlButton(icon: "forward.end.fill", size: 44, isPrimary: false)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func controlButton(icon: String, size: CGFloat, isPrimary: Bool) -> some View {
        ZStack {
            if isPrimary {
                Circle()
                    .fill(WidgetGradients.playButton)
                    .frame(width: size, height: size)
            } else {
                Circle()
                    .fill(Color.widgetIconBackground)
                    .frame(width: size, height: size)
            }

            Image(systemName: icon)
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(isPrimary ? .white : Color.widgetTextPrimary)
                .offset(x: isPrimary && !entry.isPlaying ? 2 : 0)
        }
    }

    // MARK: - Bottom Section

    private var bottomSection: some View {
        HStack {
            // 睡眠定时器状态
            HStack(spacing: 4) {
                Image(systemName: "timer")
                    .font(.system(size: 12))

                if let remaining = entry.sleepTimerRemaining {
                    Text(formatTime(remaining))
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                } else {
                    Text("未设置")
                        .font(.system(size: 12))
                }
            }
            .foregroundStyle(entry.sleepTimerRemaining != nil ? Color.widgetTimerActive : Color.widgetTextTertiary)

            Spacer()

            // 最近播放（最多 3 个）
            HStack(spacing: 8) {
                ForEach(entry.recentStations.prefix(3), id: \.id) { station in
                    Button(intent: SelectStationIntent(stationId: station.id)) {
                        Circle()
                            .fill(Color.widgetIconBackground)
                            .frame(width: 32, height: 32)
                            .overlay(
                                Image(systemName: station.category.iconName)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color.widgetAccent)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Helpers

    private func formatTime(_ interval: TimeInterval) -> String {
        let minutes = Int(interval) / 60
        let seconds = Int(interval) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - Control Console Widget
struct ControlConsoleWidget: Widget {
    let kind: String = "ControlConsoleWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ControlConsoleProvider()) { entry in
            ControlConsoleView(entry: entry)
                .containerBackground(Color.widgetBackground, for: .widget)
        }
        .configurationDisplayName("沉浸控制台")
        .description("完整的电台播放控制面板")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}

// MARK: - Preview
#Preview(as: .systemLarge) {
    ControlConsoleWidget()
} timeline: {
    ControlConsoleEntry.placeholder
    ControlConsoleEntry(
        date: Date(),
        station: SharedStation.previewStations[0],
        isPlaying: true,
        isFavorite: true,
        sleepTimerEndDate: Date().addingTimeInterval(1800),
        recentStations: SharedStation.previewStations
    )
}
