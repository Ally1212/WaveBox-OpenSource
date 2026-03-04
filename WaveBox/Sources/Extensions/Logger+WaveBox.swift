import os
import Foundation

// MARK: - App Logger
/// 统一的日志工具，仅在 DEBUG 模式下输出日志
enum AppLogger {
    // MARK: - Subsystems
    private static let subsystem = Bundle.main.bundleIdentifier ?? "app.wavebox.radio"

    static let audio = Logger(subsystem: subsystem, category: "AudioPlayer")
    static let app = Logger(subsystem: subsystem, category: "App")
    static let scene = Logger(subsystem: subsystem, category: "Scene")
    static let ui = Logger(subsystem: subsystem, category: "UI")

    // MARK: - Debug Logging (only in DEBUG builds)
    static func debug(_ message: String, category: Logger = app) {
        #if DEBUG
        category.debug("\(message)")
        #endif
    }

    static func info(_ message: String, category: Logger = app) {
        #if DEBUG
        category.info("\(message)")
        #endif
    }

    static func warning(_ message: String, category: Logger = app) {
        #if DEBUG
        category.warning("\(message)")
        #endif
    }

    static func error(_ message: String, category: Logger = app) {
        // 错误日志在所有模式下都输出
        category.error("\(message)")
    }
}

// MARK: - Convenience Extensions
extension Logger {
    /// Debug level log - only in DEBUG builds
    func debugLog(_ message: String) {
        #if DEBUG
        self.debug("\(message)")
        #endif
    }

    /// Info level log - only in DEBUG builds
    func infoLog(_ message: String) {
        #if DEBUG
        self.info("\(message)")
        #endif
    }
}
