import SwiftUI
import Combine

// MARK: - 苹果推荐的方向检测器
final class OrientationManager: ObservableObject {
    enum LayoutMode {
        case compact    // 竖屏或紧凑布局
        case expanded   // 横屏或扩展布局
    }
    
    @Published var layoutMode: LayoutMode = .compact
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        // 监听设备方向变化（仅作为辅助）
        NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)
            .compactMap { _ in UIDevice.current.orientation }
            .filter { $0.isValidInterfaceOrientation }
            .sink { [weak self] orientation in
                self?.updateLayoutMode(for: orientation)
            }
            .store(in: &cancellables)
    }
    
    private func updateLayoutMode(for orientation: UIDeviceOrientation) {
        DispatchQueue.main.async {
            self.layoutMode = orientation.isLandscape ? .expanded : .compact
        }
    }
    
    // 基于 Size Classes 的布局判断（主要方法）
    func shouldUseExpandedLayout(
        horizontalSizeClass: UserInterfaceSizeClass?,
        verticalSizeClass: UserInterfaceSizeClass?,
        geometrySize: CGSize
    ) -> Bool {
        // 方法1: Size Classes（苹果推荐）
        if horizontalSizeClass == .regular && verticalSizeClass == .compact {
            return true
        }
        
        // 方法2: 几何尺寸（备用）
        if geometrySize.width > geometrySize.height && geometrySize.width > 600 {
            return true
        }
        
        return false
    }
}
