import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass

    // 追踪方向变化以触发反馈
    @State private var lastIsLandscape: Bool?

    var body: some View {
        GeometryReader { geometry in
            let isLandscape = shouldUseExpandedLayout(geometry: geometry)

            Group {
                if !appState.hasCompletedOnboarding {
                    OnboardingView()
                } else {
                    if isLandscape {
                        LandscapePlayerView()
                    } else {
                        PlayerView()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onChange(of: isLandscape) { _, newValue in
                // 方向变化时触发触觉反馈
                if lastIsLandscape != nil {
                    HapticFeedback.rigid()
                }
                lastIsLandscape = newValue
            }
            .onAppear {
                lastIsLandscape = isLandscape
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.35), value: horizontalSizeClass)
        .animation(.easeInOut(duration: 0.35), value: verticalSizeClass)
    }

    // 横屏布局判断逻辑 - 优化 iPad 支持
    private func shouldUseExpandedLayout(geometry: GeometryProxy) -> Bool {
        // iPhone: compact height 表示横屏
        if verticalSizeClass == .compact {
            return true
        }

        // iPad: 根据实际宽高比判断
        if UIDevice.current.userInterfaceIdiom == .pad {
            // iPad 横屏：宽度明显大于高度
            let aspectRatio = geometry.size.width / geometry.size.height
            return aspectRatio > 1.2
        }

        // iPhone 其他情况：宽度大于高度
        return geometry.size.width > geometry.size.height
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
