import SwiftUI

// MARK: - Sound Source Model
/// 声音源类型 - Nendo 风格设计
struct SoundSource: Identifiable, Equatable {
    let id: String
    let name: String
    let description: String
    let iconName: String
    let type: SoundSourceType
    var isAvailable: Bool = true

    var gradient: LinearGradient {
        type.gradient
    }
}

// MARK: - Sound Source Type
enum SoundSourceType: String, CaseIterable {
    case liveRadio      // 直播电台
    case fmBroadcast    // FM 广播
    case onlineStream   // 网络流媒体
    case podcast        // 播客
    case localFile      // 本地文件

    var gradient: LinearGradient {
        switch self {
        case .liveRadio:
            return LinearGradient(
                colors: [Color(hex: "34D399"), Color(hex: "10B981")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .fmBroadcast:
            return LinearGradient(
                colors: [Color(hex: "848789"), Color(hex: "B8B9BB")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .onlineStream:
            return LinearGradient(
                colors: [Color(hex: "60A5FA"), Color(hex: "3B82F6")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .podcast:
            return LinearGradient(
                colors: [Color(hex: "F472B6"), Color(hex: "EC4899")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .localFile:
            return LinearGradient(
                colors: [Color(hex: "FBBF24"), Color(hex: "F59E0B")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    var iconName: String {
        switch self {
        case .liveRadio:
            return "antenna.radiowaves.left.and.right"
        case .fmBroadcast:
            return "radio.fill"
        case .onlineStream:
            return "globe"
        case .podcast:
            return "mic.fill"
        case .localFile:
            return "folder.fill"
        }
    }
}

// MARK: - Default Sound Sources
extension SoundSource {
    static let defaultSources: [SoundSource] = [
        SoundSource(
            id: "live-radio",
            name: "直播电台",
            description: "实时收听全国各地电台",
            iconName: "antenna.radiowaves.left.and.right",
            type: .liveRadio,
            isAvailable: true
        ),
        SoundSource(
            id: "fm-broadcast",
            name: "FM 广播",
            description: "传统调频广播接收",
            iconName: "radio.fill",
            type: .fmBroadcast,
            isAvailable: true
        ),
        SoundSource(
            id: "online-stream",
            name: "网络流媒体",
            description: "全球网络电台和音乐流",
            iconName: "globe",
            type: .onlineStream,
            isAvailable: true
        ),
        SoundSource(
            id: "podcast",
            name: "播客",
            description: "精选播客节目",
            iconName: "mic.fill",
            type: .podcast,
            isAvailable: false  // 即将推出
        ),
        SoundSource(
            id: "local-file",
            name: "本地文件",
            description: "设备中的音频文件",
            iconName: "folder.fill",
            type: .localFile,
            isAvailable: false  // 即将推出
        )
    ]
}
