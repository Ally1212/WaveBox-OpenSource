import WidgetKit
import SwiftUI

// MARK: - Widget Bundle
@main
struct WaveBoxWidgetBundle: WidgetBundle {
    var body: some Widget {
        // 主屏幕小组件
        NowPlayingWidget()

        // 锁屏小组件
        LockScreenWidget()
    }
}
