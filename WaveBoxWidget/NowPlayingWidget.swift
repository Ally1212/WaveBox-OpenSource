import WidgetKit
import SwiftUI

// MARK: - Now Playing Entry
struct NowPlayingEntry: TimelineEntry {
    let date: Date
    let station: SharedStation?
    let isPlaying: Bool
    let isFavorite: Bool

    static var placeholder: NowPlayingEntry {
        NowPlayingEntry(
            date: Date(),
            station: .placeholder,
            isPlaying: true,
            isFavorite: false
        )
    }

    static var empty: NowPlayingEntry {
        NowPlayingEntry(
            date: Date(),
            station: nil,
            isPlaying: false,
            isFavorite: false
        )
    }
}

// MARK: - Now Playing Provider
struct NowPlayingProvider: TimelineProvider {
    typealias Entry = NowPlayingEntry

    private let sharedDefaults = SharedUserDefaults.shared

    func placeholder(in context: Context) -> NowPlayingEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (NowPlayingEntry) -> Void) {
        completion(createEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NowPlayingEntry>) -> Void) {
        let entry = createEntry()
        let refreshInterval: TimeInterval = sharedDefaults.isPlaying ? 60 : 900
        let nextUpdate = Date().addingTimeInterval(refreshInterval)
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func createEntry() -> NowPlayingEntry {
        let station = sharedDefaults.currentStation
        let isPlaying = sharedDefaults.isPlaying
        let isFavorite = station.map { sharedDefaults.isFavorite($0.id) } ?? false

        return NowPlayingEntry(
            date: Date(),
            station: station,
            isPlaying: isPlaying,
            isFavorite: isFavorite
        )
    }
}

// MARK: - ========== Small Widget View ==========
/// 极简小组件 - 显示播放状态，点击进入App
struct NowPlayingSmallView: View {
    let entry: NowPlayingEntry

    var body: some View {
        Group {
            if let station = entry.station {
                stationContent(station)
            } else {
                emptyContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Station Content

    @ViewBuilder
    private func stationContent(_ station: SharedStation) -> some View {
        VStack(spacing: 8) {
            Spacer()

            // 电台图标 + 播放光晕
            ZStack {
                // 播放时的陶土橙光晕
                if entry.isPlaying {
                    // 外层扩散光晕
                    Circle()
                        .fill(Color.widgetPlayingGlow.opacity(0.15))
                        .frame(width: 80, height: 80)

                    // 中层光环
                    Circle()
                        .stroke(Color.widgetPlayingGlow.opacity(0.4), lineWidth: 2)
                        .frame(width: 72, height: 72)
                }

                // 主圆形背景
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 60, height: 60)

                // 电台分类图标（始终显示）
                Image(systemName: station.category.iconName)
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(
                        entry.isPlaying
                            ? Color.widgetPlayingGlow
                            : Color.white.opacity(0.7)
                    )
            }

            // 电台名称
            Text(station.name)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.white)
                .lineLimit(1)

            // 频率 + 状态指示
            HStack(spacing: 4) {
                if entry.isPlaying {
                    // 播放中 - 绿色小圆点
                    Circle()
                        .fill(Color.widgetStatusLive)
                        .frame(width: 6, height: 6)
                }
                Text(station.frequency)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.5))
            }

            Spacer()
        }
        .padding(.horizontal, 12)
    }

    // MARK: - Empty Content

    private var emptyContent: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 56, height: 56)

                Image(systemName: "radio")
                    .font(.system(size: 24, weight: .light))
                    .foregroundStyle(Color.white.opacity(0.3))
            }

            Text("WaveBox")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.6))

            Text("轻点开始收听")
                .font(.system(size: 11))
                .foregroundStyle(Color.white.opacity(0.35))
        }
    }
}

// MARK: - ========== Medium Widget View ==========
/// 中型小组件 - 极简收音机拟物设计 (Dieter Rams 风格)
struct NowPlayingMediumView: View {
    let entry: NowPlayingEntry

    var body: some View {
        Group {
            if let station = entry.station {
                radioContent(station)
            } else {
                radioEmptyContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Radio Content

    @ViewBuilder
    private func radioContent(_ station: SharedStation) -> some View {
        HStack(spacing: 0) {
            // 左侧 - 调频旋钮
            tuningDial(station)
                .padding(.leading, 24)

            // 右侧 - 信息区（居中）
            VStack(alignment: .center, spacing: 0) {
                // 顶部：状态 + 电台名
                HStack(spacing: 6) {
                    Circle()
                        .fill(entry.isPlaying ? Color(red: 0.2, green: 0.8, blue: 0.4) : Color.white.opacity(0.2))
                        .frame(width: 5, height: 5)

                    Text(station.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.6))
                        .lineLimit(1)
                }

                Spacer().frame(height: 6)

                // 中间：大号频率数字
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(formatFrequencyMain(station.frequency))
                        .font(.system(size: 42, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white)

                    Text(formatFrequencyDecimal(station.frequency))
                        .font(.system(size: 28, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.5))
                }

                Spacer().frame(height: 4)

                // 底部：FM 标识
                Text("FM · MHz")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(Color.white.opacity(0.25))
            }
            .frame(maxWidth: .infinity)
            .padding(.trailing, 24)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Format Frequency

    private func formatFrequencyMain(_ freq: String) -> String {
        let value = parseFrequency(freq)
        return String(Int(value))
    }

    private func formatFrequencyDecimal(_ freq: String) -> String {
        let value = parseFrequency(freq)
        let decimal = Int((value - Double(Int(value))) * 10)
        return ".\(decimal)"
    }

    // MARK: - Tuning Dial (调频旋钮)

    @ViewBuilder
    private func tuningDial(_ station: SharedStation) -> some View {
        let frequency = parseFrequency(station.frequency)
        let rotation = frequencyToRotation(frequency)

        ZStack {
            // 外圈 - 刻度
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 3)
                .frame(width: 72, height: 72)

            // 刻度点
            ForEach(0..<12, id: \.self) { i in
                Circle()
                    .fill(Color.white.opacity(i % 3 == 0 ? 0.4 : 0.15))
                    .frame(width: i % 3 == 0 ? 4 : 2, height: i % 3 == 0 ? 4 : 2)
                    .offset(y: -36)
                    .rotationEffect(.degrees(Double(i) * 30))
            }

            // 旋钮主体
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.25, green: 0.25, blue: 0.28),
                            Color(red: 0.15, green: 0.15, blue: 0.17)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 56, height: 56)

            // 旋钮高光
            Circle()
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.2), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
                .frame(width: 56, height: 56)

            // 指针
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 1)
                    .fill(entry.isPlaying ? Color.widgetPlayingGlow : Color.white.opacity(0.6))
                    .frame(width: 3, height: 12)
                Spacer()
            }
            .frame(width: 3, height: 44)
            .rotationEffect(.degrees(rotation))
        }
        .frame(width: 72, height: 72)
    }

    // MARK: - Empty Content

    private var radioEmptyContent: some View {
        HStack(spacing: 0) {
            // 左侧 - 静止旋钮
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.05), lineWidth: 3)
                    .frame(width: 72, height: 72)

                ForEach(0..<12, id: \.self) { i in
                    Circle()
                        .fill(Color.white.opacity(i % 3 == 0 ? 0.15 : 0.06))
                        .frame(width: i % 3 == 0 ? 4 : 2, height: i % 3 == 0 ? 4 : 2)
                        .offset(y: -36)
                        .rotationEffect(.degrees(Double(i) * 30))
                }

                Circle()
                    .fill(Color.white.opacity(0.04))
                    .frame(width: 56, height: 56)

                VStack(spacing: 0) {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.white.opacity(0.15))
                        .frame(width: 3, height: 12)
                    Spacer()
                }
                .frame(width: 3, height: 44)
                .rotationEffect(.degrees(-60))
            }
            .frame(width: 72, height: 72)
            .padding(.leading, 24)

            // 右侧 - 空状态信息（居中）
            VStack(alignment: .center, spacing: 0) {
                // 顶部：状态
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: 5, height: 5)

                    Text("WaveBox")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.3))
                }

                Spacer().frame(height: 6)

                // 中间：占位频率
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("--")
                        .font(.system(size: 42, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.15))

                    Text(".-")
                        .font(.system(size: 28, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.1))
                }

                Spacer().frame(height: 4)

                // 底部
                Text("轻点开始收听")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.2))
            }
            .frame(maxWidth: .infinity)
            .padding(.trailing, 24)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Helper Functions

    private func parseFrequency(_ freq: String) -> Double {
        let cleaned = freq.replacingOccurrences(of: "FM ", with: "")
            .replacingOccurrences(of: " MHz", with: "")
            .replacingOccurrences(of: "MHz", with: "")
        return Double(cleaned) ?? 98.0
    }

    private func frequencyToRotation(_ freq: Double) -> Double {
        // 88-108 MHz 映射到 -120° 到 120°
        let minFreq: Double = 88
        let maxFreq: Double = 108
        let clampedFreq = min(max(freq, minFreq), maxFreq)
        let ratio = (clampedFreq - minFreq) / (maxFreq - minFreq)
        return -120 + ratio * 240
    }
}

// MARK: - ========== Accessory Widgets (锁屏) ==========

/// 锁屏圆形小组件
struct AccessoryCircularView: View {
    let entry: NowPlayingEntry

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()

            if let station = entry.station {
                // 显示电台图标
                Image(systemName: station.category.iconName)
                    .font(.system(size: 20, weight: .medium))

                // 播放状态指示
                if entry.isPlaying {
                    Circle()
                        .stroke(lineWidth: 2)
                        .frame(width: 38, height: 38)
                }
            } else {
                Image(systemName: "radio")
                    .font(.system(size: 20))
            }
        }
    }
}

/// 锁屏矩形小组件
struct AccessoryRectangularView: View {
    let entry: NowPlayingEntry

    var body: some View {
        HStack(spacing: 10) {
            // 状态图标
            ZStack {
                Circle()
                    .strokeBorder(style: StrokeStyle(lineWidth: 1.5))
                    .frame(width: 32, height: 32)

                if let station = entry.station {
                    Image(systemName: station.category.iconName)
                        .font(.system(size: 14, weight: .medium))
                } else {
                    Image(systemName: "radio")
                        .font(.system(size: 14))
                }
            }

            // 电台信息
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.station?.name ?? "WaveBox")
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)

                HStack(spacing: 4) {
                    if entry.isPlaying {
                        Circle()
                            .frame(width: 4, height: 4)
                        Text("正在播放")
                    } else {
                        Text(entry.station?.frequency ?? "轻点收听")
                    }
                }
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
    }
}

/// 锁屏单行小组件
struct AccessoryInlineView: View {
    let entry: NowPlayingEntry

    var body: some View {
        HStack(spacing: 4) {
            if entry.isPlaying {
                Image(systemName: "waveform")
            } else {
                Image(systemName: "radio")
            }
            Text(entry.station?.name ?? "WaveBox")
        }
    }
}

/// 锁屏小组件视图选择器
struct LockScreenWidgetView: View {
    let entry: NowPlayingEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            AccessoryCircularView(entry: entry)
        case .accessoryRectangular:
            AccessoryRectangularView(entry: entry)
        case .accessoryInline:
            AccessoryInlineView(entry: entry)
        default:
            AccessoryCircularView(entry: entry)
        }
    }
}

// MARK: - ========== Widget Definitions ==========

// MARK: - ========== Widget Entry View ==========
/// 根据 Widget 尺寸选择对应视图
struct NowPlayingWidgetEntryView: View {
    let entry: NowPlayingEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            NowPlayingSmallView(entry: entry)
        case .systemMedium:
            NowPlayingMediumView(entry: entry)
        default:
            NowPlayingSmallView(entry: entry)
        }
    }
}

/// Small & Medium Widget - 此刻在听
struct NowPlayingWidget: Widget {
    let kind: String = "NowPlayingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NowPlayingProvider()) { entry in
            NowPlayingWidgetEntryView(entry: entry)
                .containerBackground(Color.black, for: .widget)
                .widgetURL(URL(string: "wavebox://open"))
        }
        .configurationDisplayName("此刻在听")
        .description("显示当前播放的电台")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

/// Accessory Widgets - 锁屏小组件
struct LockScreenWidget: Widget {
    let kind: String = "LockScreenWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NowPlayingProvider()) { entry in
            LockScreenWidgetView(entry: entry)
                .widgetURL(URL(string: "wavebox://open"))
        }
        .configurationDisplayName("WaveBox")
        .description("锁屏播放状态")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

// MARK: - ========== Previews ==========

#Preview("Small - Playing", as: .systemSmall) {
    NowPlayingWidget()
} timeline: {
    NowPlayingEntry(
        date: Date(),
        station: SharedStation.previewStations[0],
        isPlaying: true,
        isFavorite: true
    )
}

#Preview("Small - Paused", as: .systemSmall) {
    NowPlayingWidget()
} timeline: {
    NowPlayingEntry(
        date: Date(),
        station: SharedStation.previewStations[0],
        isPlaying: false,
        isFavorite: false
    )
}

#Preview("Small - Empty", as: .systemSmall) {
    NowPlayingWidget()
} timeline: {
    NowPlayingEntry.empty
}

#Preview("Medium - Playing", as: .systemMedium) {
    NowPlayingWidget()
} timeline: {
    NowPlayingEntry(
        date: Date(),
        station: SharedStation.previewStations[0],
        isPlaying: true,
        isFavorite: true
    )
}

#Preview("Medium - Paused", as: .systemMedium) {
    NowPlayingWidget()
} timeline: {
    NowPlayingEntry(
        date: Date(),
        station: SharedStation.previewStations[1],
        isPlaying: false,
        isFavorite: false
    )
}

#Preview("Medium - Empty", as: .systemMedium) {
    NowPlayingWidget()
} timeline: {
    NowPlayingEntry.empty
}

#Preview("Circular", as: .accessoryCircular) {
    LockScreenWidget()
} timeline: {
    NowPlayingEntry.placeholder
}

#Preview("Rectangular", as: .accessoryRectangular) {
    LockScreenWidget()
} timeline: {
    NowPlayingEntry.placeholder
}
