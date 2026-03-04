import AVFoundation
import MediaPlayer
import Combine
import UIKit
import os

// MARK: - Audio Player Service
/// 音频播放服务，支持 HLS (m3u8) 和 Icecast/Shoutcast 流
@MainActor
class AudioPlayerService: ObservableObject {
    // MARK: - Published Properties

    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var currentStation: Station?
    @Published private(set) var error: AudioPlayerError?
    @Published var volume: Float = 0.8 {
        didSet {
            player?.volume = volume
        }
    }

    // MARK: - Private Properties

    private var player: AVPlayer?
    private var playerItem: AVPlayerItem?
    private var timeObserver: Any?
    private var playerCancellables = Set<AnyCancellable>()  // 播放器相关订阅
    private var sessionCancellables = Set<AnyCancellable>() // 音频会话订阅（不随stop清除）

    /// 网络权限预检查完成标志
    private var networkPermissionChecked = false
    /// 等待网络权限后需要播放的电台
    private var pendingStation: Station?
    /// 重试计数
    private var retryCount = 0
    private let maxRetries = 2

    // MARK: - Singleton

    static let shared = AudioPlayerService()

    // MARK: - Initialization

    private init() {
        setupAudioSession()
        setupRemoteCommandCenter()
        setupNotifications()
    }

    deinit {
        if let observer = timeObserver {
            player?.removeTimeObserver(observer)
        }
    }

    // MARK: - Public Methods

    /// 播放指定电台
    func play(station: Station) {
        // 空 URL 不播放（占位电台）
        guard !station.streamUrl.isEmpty,
              let url = URL(string: station.streamUrl) else {
            self.error = .invalidURL
            return
        }

        // 如果是同一个电台，直接继续播放
        if currentStation?.id == station.id, player != nil {
            // 确保音频会话已激活
            activateAudioSession()
            player?.play()
            isPlaying = true
            updateNowPlayingInfo(station: station)
            return
        }

        // 首次播放时，先进行网络预检查以触发权限弹窗
        if !networkPermissionChecked {
            pendingStation = station
            isLoading = true
            error = nil
            currentStation = station
            performNetworkPermissionCheck()
            return
        }

        // 重置重试计数
        retryCount = 0
        startPlayback(station: station, url: url)
    }

    /// 实际开始播放的内部方法
    private func startPlayback(station: Station, url: URL) {
        stop()

        // 在播放前确保音频会话已激活
        guard activateAudioSession() else {
            return
        }

        isLoading = true
        error = nil
        currentStation = station

        // 配置请求头
        let headers: [String: String] = [
            "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148",
            "Accept": "*/*"
        ]

        // 创建带请求头的 AVURLAsset
        let asset = AVURLAsset(url: url, options: ["AVURLAssetHTTPHeaderFieldsKey": headers])
        playerItem = AVPlayerItem(asset: asset)

        // 配置首选最大分辨率（对于 HLS）- 禁用视频以确保后台播放
        playerItem?.preferredMaximumResolution = .zero

        // 缓冲优化: 增加到 12 秒以提高网络不稳定时的可靠性
        // 对于直播流，较大缓冲能减少卡顿
        playerItem?.preferredForwardBufferDuration = 12

        // 关键：强制使用音频专用码率，防止下载视频轨道
        // 这会让 AVPlayer 优先选择音频轨道，即使 HLS 包含视频
        playerItem?.preferredPeakBitRate = 500_000  // 500kbps 足够高质量音频

        // 配置缓冲区大小提示（iOS 15+）
        if #available(iOS 15.0, *) {
            // 设置最小缓冲时长，避免过早开始播放
            playerItem?.configuredTimeOffsetFromLive = CMTime(seconds: 8, preferredTimescale: 1)
        }

        // 监听播放状态
        playerItem?.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                Task { @MainActor in
                    self?.handlePlayerItemStatus(status)
                }
            }
            .store(in: &playerCancellables)

        // 监听缓冲状态 - 优化: 组合多个缓冲状态判断
        playerItem?.publisher(for: \.isPlaybackBufferEmpty)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isEmpty in
                Task { @MainActor in
                    guard let self = self else { return }
                    if isEmpty && self.isPlaying {
                        // 只有在播放时缓冲为空才显示加载
                        self.isLoading = true
                        AppLogger.debug("Buffer empty, showing loading indicator", category: AppLogger.audio)
                    }
                }
            }
            .store(in: &playerCancellables)

        playerItem?.publisher(for: \.isPlaybackLikelyToKeepUp)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isReady in
                Task { @MainActor in
                    if isReady {
                        self?.isLoading = false
                    }
                }
            }
            .store(in: &playerCancellables)

        // 监听缓冲区已满状态
        playerItem?.publisher(for: \.isPlaybackBufferFull)
            .receive(on: DispatchQueue.main)
            .sink { isBufferFull in
                if isBufferFull {
                    AppLogger.debug("Buffer full, optimal playback conditions", category: AppLogger.audio)
                }
            }
            .store(in: &playerCancellables)

        // 监听播放器错误
        observePlayerErrors()

        // 创建播放器
        player = AVPlayer(playerItem: playerItem)
        player?.volume = volume
        player?.automaticallyWaitsToMinimizeStalling = true

        // 关键配置：禁用视频相关的显示睡眠防止
        // 对于收音机应用（纯音频流），这个必须设置为 false
        player?.preventsDisplaySleepDuringVideoPlayback = false

        // iOS 15+ 后台播放策略
        // 注意：这个属性只在有视频轨道时才有效果
        // 对于纯音频或已经通过 preferredPeakBitRate 限制为音频的流，这个设置是冗余的
        if #available(iOS 15.0, *) {
            player?.audiovisualBackgroundPlaybackPolicy = .continuesIfPossible
        }

        // 允许外部播放（AirPlay 等）
        player?.allowsExternalPlayback = true

        // 监听播放器时间控制状态（更准确地反映实际播放状态）
        player?.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                Task { @MainActor in
                    self?.handleTimeControlStatus(status)
                }
            }
            .store(in: &playerCancellables)

        // 开始播放
        AppLogger.debug("Starting playback: \(station.name) - \(station.streamUrl)", category: AppLogger.audio)
        player?.play()

        updateNowPlayingInfo(station: station)
    }

    /// 处理播放器时间控制状态变化
    private func handleTimeControlStatus(_ status: AVPlayer.TimeControlStatus) {
        switch status {
        case .playing:
            AppLogger.debug("Time control status: playing", category: AppLogger.audio)
            isPlaying = true
            isLoading = false
        case .paused:
            AppLogger.debug("Time control status: paused", category: AppLogger.audio)
            isPlaying = false
        case .waitingToPlayAtSpecifiedRate:
            AppLogger.debug("Time control status: waiting/buffering", category: AppLogger.audio)
            isLoading = true
        @unknown default:
            break
        }
        updateNowPlayingInfo(station: currentStation)
    }

    /// 暂停播放
    func pause() {
        player?.pause()
        isPlaying = false
        updateNowPlayingInfo(station: currentStation)
    }

    /// 停止播放
    func stop() {
        player?.pause()
        player = nil
        playerItem = nil
        isPlaying = false
        isLoading = false
        playerCancellables.removeAll()  // 只清除播放器订阅，保留会话订阅
    }

    /// 切换播放/暂停
    func togglePlayback() {
        if isPlaying {
            pause()
        } else if let station = currentStation {
            play(station: station)
        }
    }

    /// 设置音量
    func setVolume(_ volume: Float) {
        self.volume = max(0, min(1, volume))
    }

    // MARK: - Private Methods

    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            // 对于纯播放应用使用 .playback 类别
            // 注意: .defaultToSpeaker 只对 .playAndRecord 有效，这里不使用
            try session.setCategory(.playback, mode: .default, options: [.allowAirPlay])
            try session.setActive(true)
            AppLogger.debug("Audio session setup successfully", category: AppLogger.audio)
        } catch {
            AppLogger.error("Failed to setup audio session: \(error)", category: AppLogger.audio)
        }
    }

    /// 网络权限预检查 - 在实际播放前触发网络权限弹窗
    /// 这样可以避免 AVPlayer 在权限弹窗期间超时失败
    private func performNetworkPermissionCheck() {
        AppLogger.debug("Performing network permission check...", category: AppLogger.audio)

        // 使用一个简单的网络请求来触发权限弹窗
        // 请求一个轻量的公共 API 端点
        guard let checkURL = URL(string: "https://www.apple.com") else {
            // 如果 URL 无效，直接标记为已检查并继续播放
            networkPermissionChecked = true
            proceedWithPendingPlayback()
            return
        }

        var request = URLRequest(url: checkURL)
        request.httpMethod = "HEAD"  // 只请求头信息，最小化数据传输
        request.timeoutInterval = 10

        Task {
            do {
                let (_, response) = try await URLSession.shared.data(for: request)
                if let httpResponse = response as? HTTPURLResponse {
                    AppLogger.debug("Network permission check completed: \(httpResponse.statusCode)", category: AppLogger.audio)
                }
            } catch {
                // 即使失败也继续，因为目的是触发权限弹窗
                AppLogger.debug("Network permission check error (continuing anyway): \(error.localizedDescription)", category: AppLogger.audio)
            }

            // 无论成功失败，都标记已检查并继续播放
            await MainActor.run { [weak self] in
                self?.networkPermissionChecked = true
                // 短暂延迟确保权限弹窗处理完成
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                    self?.proceedWithPendingPlayback()
                }
            }
        }
    }

    /// 在网络权限检查后继续播放
    private func proceedWithPendingPlayback() {
        guard let station = pendingStation,
              let url = URL(string: station.streamUrl) else {
            pendingStation = nil
            isLoading = false
            return
        }

        pendingStation = nil
        retryCount = 0
        startPlayback(station: station, url: url)
    }


    /// 激活音频会话 - 在每次播放前调用
    @discardableResult
    private func activateAudioSession() -> Bool {
        do {
            let session = AVAudioSession.sharedInstance()
            // 确保类别正确设置
            if session.category != .playback {
                try session.setCategory(.playback, mode: .default, options: [.allowAirPlay])
            }
            // 激活会话
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            AppLogger.debug("Audio session activated successfully", category: AppLogger.audio)
            return true
        } catch {
            AppLogger.error("Failed to activate audio session: \(error)", category: AppLogger.audio)
            self.error = .audioSessionFailed(error)
            self.isLoading = false
            return false
        }
    }

    private func setupRemoteCommandCenter() {
        let commandCenter = MPRemoteCommandCenter.shared()

        commandCenter.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                if let station = self?.currentStation {
                    self?.play(station: station)
                }
            }
            return .success
        }

        commandCenter.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.pause()
            }
            return .success
        }

        commandCenter.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.togglePlayback()
            }
            return .success
        }
    }

    private func setupNotifications() {
        // 音频中断通知 - 使用 sessionCancellables（不随 stop 清除）
        NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                Task { @MainActor in
                    self?.handleInterruption(notification)
                }
            }
            .store(in: &sessionCancellables)

        // 路由变化通知（耳机插拔等）
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                Task { @MainActor in
                    self?.handleRouteChange(notification)
                }
            }
            .store(in: &sessionCancellables)

        NotificationCenter.default.publisher(for: .AVPlayerItemFailedToPlayToEndTime)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                Task { @MainActor in
                    if let error = notification.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error {
                        self?.error = .playbackFailed(error)
                    }
                }
            }
            .store(in: &sessionCancellables)
    }

    private func handlePlayerItemStatus(_ status: AVPlayerItem.Status) {
        switch status {
        case .readyToPlay:
            isLoading = false
            error = nil
            retryCount = 0  // 重置重试计数
            AppLogger.debug("Ready to play: \(currentStation?.name ?? "unknown")", category: AppLogger.audio)
        case .failed:
            if let playerError = playerItem?.error {
                AppLogger.error("Playback failed: \(playerError.localizedDescription)", category: AppLogger.audio)

                // 检查是否应该重试（网络相关错误且未超过重试次数）
                if shouldRetryPlayback(error: playerError) {
                    retryPlayback()
                } else {
                    isLoading = false
                    isPlaying = false
                    error = .playbackFailed(playerError)
                }
            } else {
                isLoading = false
                isPlaying = false
            }
        case .unknown:
            AppLogger.debug("Status unknown", category: AppLogger.audio)
            break
        @unknown default:
            break
        }
    }

    /// 判断是否应该重试播放
    private func shouldRetryPlayback(error: Error) -> Bool {
        guard retryCount < maxRetries else {
            AppLogger.warning("Max retries reached (\(maxRetries))", category: AppLogger.audio)
            return false
        }

        let nsError = error as NSError

        // 网络相关错误码（可能由权限弹窗导致）
        let networkErrorCodes = [
            NSURLErrorTimedOut,
            NSURLErrorCannotConnectToHost,
            NSURLErrorNetworkConnectionLost,
            NSURLErrorNotConnectedToInternet,
            NSURLErrorCannotFindHost,
            -1001, // kCFURLErrorTimedOut
            -1009, // kCFURLErrorNotConnectedToInternet
        ]

        let isNetworkError = nsError.domain == NSURLErrorDomain && networkErrorCodes.contains(nsError.code)
        let isAVError = nsError.domain == AVFoundationErrorDomain

        return isNetworkError || isAVError
    }

    /// 重试播放
    private func retryPlayback() {
        guard let station = currentStation,
              let url = URL(string: station.streamUrl) else {
            return
        }

        retryCount += 1
        AppLogger.info("Retrying playback (attempt \(retryCount)/\(maxRetries))...", category: AppLogger.audio)

        // 短暂延迟后重试
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self = self else { return }
            self.startPlayback(station: station, url: url)
        }
    }

    /// 监听播放器错误
    private func observePlayerErrors() {
        // 监听 AVPlayerItem 的错误日志
        playerItem?.publisher(for: \.error)
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                AppLogger.error("Item error: \(error.localizedDescription)", category: AppLogger.audio)
                Task { @MainActor in
                    self?.error = .playbackFailed(error)
                    self?.isPlaying = false
                    self?.isLoading = false
                }
            }
            .store(in: &playerCancellables)

        // 监听播放失败通知
        NotificationCenter.default.publisher(for: .AVPlayerItemNewErrorLogEntry)
            .receive(on: DispatchQueue.main)
            .sink { notification in
                if let item = notification.object as? AVPlayerItem,
                   let errorLog = item.errorLog(),
                   let lastEvent = errorLog.events.last {
                    AppLogger.error("Error log: \(lastEvent.errorComment ?? "unknown")", category: AppLogger.audio)
                }
            }
            .store(in: &playerCancellables)
    }

    private func handleInterruption(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }

        switch type {
        case .began:
            AppLogger.debug("Audio interruption began", category: AppLogger.audio)
            pause()
        case .ended:
            AppLogger.debug("Audio interruption ended", category: AppLogger.audio)
            if let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt {
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                if options.contains(.shouldResume), let station = currentStation {
                    // 使用 Task 延迟恢复播放，确保音频会话正确激活
                    Task { @MainActor [weak self] in
                        guard let self = self else { return }
                        // 延迟确保系统准备好
                        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s
                        // 先激活音频会话
                        if self.activateAudioSession() {
                            self.play(station: station)
                        } else {
                            AppLogger.warning("Failed to reactivate audio session after interruption", category: AppLogger.audio)
                        }
                    }
                }
            }
        @unknown default:
            break
        }
    }

    /// 处理音频路由变化（耳机插拔等）
    private func handleRouteChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            return
        }

        switch reason {
        case .oldDeviceUnavailable:
            // 耳机被拔出，暂停播放
            AppLogger.debug("Audio route: old device unavailable (headphones unplugged)", category: AppLogger.audio)
            pause()
        case .newDeviceAvailable:
            // 新设备可用（耳机插入），可以继续播放
            AppLogger.debug("Audio route: new device available", category: AppLogger.audio)
        default:
            AppLogger.debug("Audio route changed: \(reason.rawValue)", category: AppLogger.audio)
            break
        }
    }

    private func updateNowPlayingInfo(station: Station?) {
        guard let station = station else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }

        var nowPlayingInfo = [String: Any]()
        nowPlayingInfo[MPMediaItemPropertyTitle] = station.name
        nowPlayingInfo[MPMediaItemPropertyArtist] = station.frequency
        nowPlayingInfo[MPNowPlayingInfoPropertyIsLiveStream] = true
        nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0

        // 设置应用图标作为专辑封面（灵动岛/控制中心显示）
        if let appIcon = getAppIcon() {
            let artwork = MPMediaItemArtwork(boundsSize: appIcon.size) { _ in appIcon }
            nowPlayingInfo[MPMediaItemPropertyArtwork] = artwork
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }

    /// 获取应用图标用于 Now Playing 显示
    private func getAppIcon() -> UIImage? {
        let size = CGSize(width: 512, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        
        return renderer.image { context in
            let ctx = context.cgContext
            
            // 金属银色渐变背景
            let bgColors = [UIColor(white: 0.98, alpha: 1).cgColor,
                            UIColor(white: 0.83, alpha: 1).cgColor,
                            UIColor(white: 0.66, alpha: 1).cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors as CFArray, locations: [0, 0.5, 1]) {
                ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            
            // 圆环
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.5).cgColor)
            ctx.setLineWidth(20)
            ctx.addArc(center: CGPoint(x: 256, y: 256), radius: 180, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            ctx.strokePath()
            
            // FM 文字
            let text = "FM" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 160, weight: .bold),
                .foregroundColor: UIColor(red: 0.12, green: 0.23, blue: 0.37, alpha: 1)  // #1E3A5F
            ]
            let textSize = text.size(withAttributes: attrs)
            let textPoint = CGPoint(x: (size.width - textSize.width) / 2, y: (size.height - textSize.height) / 2 - 20)
            text.draw(at: textPoint, withAttributes: attrs)
            
            // 绿色脉冲点
            ctx.setFillColor(UIColor.systemGreen.cgColor)
            ctx.addArc(center: CGPoint(x: 256, y: 340), radius: 12, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            ctx.fillPath()
        }
    }
}

// MARK: - Error Types
enum AudioPlayerError: LocalizedError {
    case invalidURL
    case playbackFailed(Error)
    case audioSessionFailed(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的播放地址"
        case .playbackFailed(let error):
            return "播放失败: \(error.localizedDescription)"
        case .audioSessionFailed(let error):
            return "音频会话错误: \(error.localizedDescription)"
        }
    }
}
