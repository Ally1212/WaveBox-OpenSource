import SwiftUI

// MARK: - 原生方向变化修饰符
struct NativeOrientationModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass

    func body(content: Content) -> some View {
        content
            .animation(.easeInOut(duration: 0.35), value: horizontalSizeClass)
            .animation(.easeInOut(duration: 0.35), value: verticalSizeClass)
    }
}

extension View {
    func nativeOrientationHandling() -> some View {
        modifier(NativeOrientationModifier())
    }
}

// MARK: - 自适应布局助手
struct AdaptiveLayout<CompactContent: View, RegularContent: View>: View {
    let compactContent: CompactContent
    let regularContent: RegularContent
    
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass
    
    init(
        @ViewBuilder compact: () -> CompactContent,
        @ViewBuilder regular: () -> RegularContent
    ) {
        self.compactContent = compact()
        self.regularContent = regular()
    }
    
    var body: some View {
        GeometryReader { geometry in
            Group {
                if shouldUseRegularLayout(geometry: geometry) {
                    regularContent
                } else {
                    compactContent
                }
            }
        }
        .nativeOrientationHandling()
    }
    
    private func shouldUseRegularLayout(geometry: GeometryProxy) -> Bool {
        // 苹果推荐的判断逻辑
        if horizontalSizeClass == .regular && verticalSizeClass == .compact {
            return true
        }
        
        // iPad 全屏横屏
        if horizontalSizeClass == .regular && verticalSizeClass == .regular && 
           geometry.size.width > geometry.size.height {
            return true
        }
        
        return false
    }
}
