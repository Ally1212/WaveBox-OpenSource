# WaveBox CarPlay 适配方案

> 本文档详细说明如何为 WaveBox 电台应用适配 Apple CarPlay

---

## 一、概述

WaveBox 作为电台播放应用，属于 **CarPlay Audio App** 类型。Apple 为音频类应用提供了专门的 CarPlay 模板，可以在车载屏幕上提供安全、简洁的交互体验。

### 现有基础

WaveBox 已具备 CarPlay 适配的核心基础：

- ✅ `AudioPlayerService` 已支持 Now Playing Info
- ✅ 已实现 `MPRemoteCommandCenter` 远程控制
- ✅ 后台音频播放已配置
- ✅ 电台数据模型 (`Station`) 完善

---

## 二、CarPlay 模板系统

### 为什么只能用模板？

**驾驶安全** 是核心原因：

- 司机注意力必须在道路上
- Apple 预先设计了这些模板，确保：
  - 文字够大、对比度够高
  - 触摸目标够大（最小 44pt）
  - 交互步骤最少
  - 列表最多 5 层深度

### 模板体系结构

```
┌─────────────────────────────────────────────────────────────────────┐
│                     CarPlay 音频应用模板体系                          │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │ CPTabBarTemplate (根模板 - 底部标签栏)                        │   │
│  │ ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐          │   │
│  │ │  电台   │  │  收藏   │  │  搜索   │  │ 正在播放 │          │   │
│  │ └─────────┘  └─────────┘  └─────────┘  └─────────┘          │   │
│  │     最多 4 个标签 (音频类应用限制)                             │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                              │                                      │
│                              ▼                                      │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │                                                              │  │
│  │  CPListTemplate              CPNowPlayingTemplate            │  │
│  │  ┌────────────────────┐     ┌────────────────────┐          │  │
│  │  │ ▸ 交通广播         │     │                    │          │  │
│  │  │   ├─ 北京交通      │     │   🎵 北京交通广播   │          │  │
│  │  │   ├─ 上海交通      │     │      FM 103.9      │          │  │
│  │  │   └─ 广州交通      │     │                    │          │  │
│  │  │ ▸ 新闻频道         │     │  ───●─────────────  │          │  │
│  │  │ ▸ 音乐频道         │     │                    │          │  │
│  │  │ ▸ 文艺频道         │     │   ◀◀   ▶︎   ▶▶      │          │  │
│  │  │                    │     │  [♡]       [🔀]    │          │  │
│  │  └────────────────────┘     └────────────────────┘          │  │
│  │       可滚动列表                   正在播放界面                │  │
│  │      支持分组/嵌套                  系统共享模板                │  │
│  │                                                              │  │
│  └──────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │  其他可用模板                                                  │  │
│  │                                                              │  │
│  │  CPGridTemplate              CPAlertTemplate                 │  │
│  │  ┌────────────────────┐     ┌────────────────────┐          │  │
│  │  │ ┌────┐  ┌────┐    │     │                    │          │  │
│  │  │ │交通│  │新闻│    │     │    ⚠️ 网络错误      │          │  │
│  │  │ └────┘  └────┘    │     │                    │          │  │
│  │  │ ┌────┐  ┌────┐    │     │   无法连接到电台    │          │  │
│  │  │ │音乐│  │文艺│    │     │                    │          │  │
│  │  │ └────┘  └────┘    │     │  [重试]   [取消]   │          │  │
│  │  └────────────────────┘     └────────────────────┘          │  │
│  │      网格快捷入口                   弹窗警告                   │  │
│  │      最多 8 个按钮                                            │  │
│  │                                                              │  │
│  └──────────────────────────────────────────────────────────────┘  │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 三、各模板详细说明

### 3.1 CPTabBarTemplate - 标签栏模板

作为根模板，组织多个子模板。

```swift
let tabBar = CPTabBarTemplate(templates: [
    stationsListTemplate,    // Tab 1: 电台列表
    favoritesTemplate,       // Tab 2: 收藏
    nowPlayingTemplate       // Tab 3: 正在播放
])

// 限制: 音频类 App 最多 4 个标签
```

**视觉效果：**

```
┌─────────────────────────────────┐
│                                 │
│         [内容区域]               │
│                                 │
├────────┬────────┬────────┬─────┤
│  电台  │  收藏  │ 正在播放│     │
└────────┴────────┴────────┴─────┘
```

### 3.2 CPListTemplate - 列表模板

```swift
// 创建列表项
let item = CPListItem(
    text: "北京交通广播",           // 主标题
    detailText: "FM 103.9",        // 副标题
    image: UIImage(systemName: "radio")  // 图标
)

// 点击处理
item.handler = { item, completion in
    // 播放电台
    completion()  // 必须调用！
}

// 创建分组
let section = CPListSection(
    items: [item1, item2, item3],
    header: "交通广播",             // 分组标题
    sectionIndexTitle: "交"        // 索引字母
)

// 创建列表模板
let listTemplate = CPListTemplate(
    title: "电台列表",
    sections: [section1, section2]
)
```

**视觉效果：**

```
┌─────────────────────────────────┐
│  ◀  电台列表                    │
├─────────────────────────────────┤
│  ── 交通广播 ──                 │
│  🚗 北京交通广播                │
│     FM 103.9                    │
├─────────────────────────────────┤
│  🚗 上海交通广播                │
│     FM 105.7                    │
├─────────────────────────────────┤
│  ── 新闻频道 ──                 │
│  📰 中央新闻                    │
│     AM 639                      │
└─────────────────────────────────┘
```

### 3.3 CPNowPlayingTemplate - 正在播放模板 (最重要)

```swift
// 这是一个系统共享的单例模板！
let nowPlaying = CPNowPlayingTemplate.shared

// 添加自定义按钮（最多 2 个）
let prevButton = CPNowPlayingImageButton(
    image: UIImage(systemName: "backward.fill")!
) { _ in
    // 上一个电台
}

let nextButton = CPNowPlayingImageButton(
    image: UIImage(systemName: "forward.fill")!
) { _ in
    // 下一个电台
}

nowPlaying.updateNowPlayingButtons([prevButton, nextButton])

// 注意: 播放信息来自 MPNowPlayingInfoCenter
// 播放控制来自 MPRemoteCommandCenter
// WaveBox 的 AudioPlayerService 已经实现了这些！
```

**视觉效果：**

```
┌─────────────────────────────────┐
│                                 │
│         🎵                      │
│     [专辑封面图]                 │
│                                 │
│     北京交通广播                 │
│       FM 103.9                  │
│                                 │
│  ────────●──────────────        │
│                                 │
│    ◀◀      ▶︎      ▶▶           │
│                                 │
│   [⏮️]            [⏭️]          │  ← 自定义按钮
└─────────────────────────────────┘
```

### 3.4 CPGridTemplate - 网格模板

```swift
// 创建网格按钮
let buttons = Station.Category.allCases.map { category in
    CPGridButton(
        titleVariants: [category.displayName],
        image: UIImage(systemName: category.iconName)!
    ) { _ in
        // 导航到该分类的列表
    }
}

// 创建网格模板 (最多 8 个按钮)
let gridTemplate = CPGridTemplate(
    title: "选择分类",
    gridButtons: buttons
)
```

**视觉效果：**

```
┌─────────────────────────────────┐
│  ◀  选择分类                    │
├─────────────────────────────────┤
│  ┌───────┐    ┌───────┐        │
│  │  🚗   │    │  📰   │        │
│  │ 交通  │    │ 新闻  │        │
│  └───────┘    └───────┘        │
│                                 │
│  ┌───────┐    ┌───────┐        │
│  │  🎵   │    │  🎭   │        │
│  │ 音乐  │    │ 文艺  │        │
│  └───────┘    └───────┘        │
└─────────────────────────────────┘
```

### 3.5 CPAlertTemplate - 警告弹窗

```swift
let alert = CPAlertTemplate(
    titleVariants: ["网络错误", "错误"],  // 多个标题变体
    actions: [
        CPAlertAction(title: "重试", style: .default) { _ in
            // 重试逻辑
        },
        CPAlertAction(title: "取消", style: .cancel) { _ in
            // 取消
        }
    ]
)

// 显示弹窗
interfaceController?.presentTemplate(alert, animated: true)
```

**视觉效果：**

```
┌─────────────────────────────────┐
│                                 │
│           ⚠️ 网络错误            │
│                                 │
│      无法连接到电台服务器         │
│                                 │
│    ┌─────────┐  ┌─────────┐    │
│    │  重试   │  │  取消   │    │
│    └─────────┘  └─────────┘    │
│                                 │
└─────────────────────────────────┘
```

---

## 四、模板对比表

| 模板 | 用途 | 限制 | WaveBox 场景 |
|-----|------|------|-------------|
| `CPTabBarTemplate` | 底部导航 | 最多 4 个 Tab | 根模板 |
| `CPListTemplate` | 可滚动列表 | 最多 5 层嵌套 | 电台列表、收藏 |
| `CPNowPlayingTemplate` | 播放控制 | 系统单例，最多 2 按钮 | 正在播放页 |
| `CPGridTemplate` | 网格快捷入口 | 最多 8 个按钮 | 分类选择 |
| `CPAlertTemplate` | 弹窗提示 | 最多 2 个按钮 | 错误提示 |
| `CPActionSheetTemplate` | 操作菜单 | - | 更多选项 |

---

## 五、项目配置

### 5.1 申请 CarPlay Entitlement (必须)

> **重要：** CarPlay 应用需要向 Apple 申请权限才能使用。

1. 登录 [Apple Developer Portal](https://developer.apple.com/account)
2. 进入 **Certificates, Identifiers & Profiles** → **Identifiers**
3. 选择你的 App ID
4. 勾选 **CarPlay Audio App** capability
5. 申请会进入审核流程（通常 1-2 周）

### 5.2 创建 Entitlements 文件

创建 `WaveBox/WaveBox.entitlements`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- CarPlay 音频应用权限 -->
    <key>com.apple.developer.carplay-audio</key>
    <true/>
</dict>
</plist>
```

### 5.3 更新 Info.plist

添加 CarPlay Scene 配置：

```xml
<!-- 在 UIApplicationSceneManifest 中添加 CarPlay Scene -->
<key>UIApplicationSceneManifest</key>
<dict>
    <key>UIApplicationSupportsMultipleScenes</key>
    <true/>
    <key>UISceneConfigurations</key>
    <dict>
        <!-- 现有的 iOS Scene -->
        <key>UIWindowSceneSessionRoleApplication</key>
        <array>
            <dict>
                <key>UISceneConfigurationName</key>
                <string>Default Configuration</string>
                <key>UISceneDelegateClassName</key>
                <string>$(PRODUCT_MODULE_NAME).SceneDelegate</string>
            </dict>
        </array>

        <!-- 新增: CarPlay Scene -->
        <key>CPTemplateApplicationSceneSessionRoleApplication</key>
        <array>
            <dict>
                <key>UISceneConfigurationName</key>
                <string>CarPlay Configuration</string>
                <key>UISceneDelegateClassName</key>
                <string>$(PRODUCT_MODULE_NAME).CarPlaySceneDelegate</string>
            </dict>
        </array>
    </dict>
</dict>

<!-- 添加 CarPlay 支持的音频类型声明 -->
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
    <string>processing</string>
</array>
```

---

## 六、CarPlay Scene Delegate 实现

创建 `WaveBox/Sources/CarPlay/CarPlaySceneDelegate.swift`:

```swift
import CarPlay
import UIKit
import Combine

// MARK: - CarPlay Scene Delegate
class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    // MARK: - Properties

    var interfaceController: CPInterfaceController?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Scene Lifecycle

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController

        // 设置根模板
        let rootTemplate = createRootTemplate()
        interfaceController.setRootTemplate(rootTemplate, animated: true, completion: nil)

        // 监听播放状态变化
        setupStateBindings()

        debugPrint("[CarPlay] Connected")
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
        cancellables.removeAll()
        debugPrint("[CarPlay] Disconnected")
    }

    // MARK: - Template Creation

    /// 创建根模板 - 使用 TabBar 组织内容
    private func createRootTemplate() -> CPTabBarTemplate {
        let tabBarTemplate = CPTabBarTemplate(templates: [
            createStationsListTemplate(),
            createNowPlayingTemplate()
        ])
        return tabBarTemplate
    }

    /// 创建电台列表模板
    private func createStationsListTemplate() -> CPListTemplate {
        let sections = createStationSections()

        let listTemplate = CPListTemplate(title: "电台", sections: sections)
        listTemplate.tabTitle = "电台"
        listTemplate.tabImage = UIImage(systemName: "radio")

        return listTemplate
    }

    /// 创建正在播放模板
    private func createNowPlayingTemplate() -> CPNowPlayingTemplate {
        let nowPlayingTemplate = CPNowPlayingTemplate.shared

        // 添加自定义按钮（上一个/下一个电台）
        let previousButton = CPNowPlayingImageButton(
            image: UIImage(systemName: "backward.fill")!
        ) { [weak self] _ in
            Task { @MainActor in
                AppState.shared.previousStation()
            }
        }

        let nextButton = CPNowPlayingImageButton(
            image: UIImage(systemName: "forward.fill")!
        ) { [weak self] _ in
            Task { @MainActor in
                AppState.shared.nextStation()
            }
        }

        nowPlayingTemplate.updateNowPlayingButtons([previousButton, nextButton])

        return nowPlayingTemplate
    }

    /// 按分类创建电台列表分组
    private func createStationSections() -> [CPListSection] {
        let stations = Station.defaultStations

        // 按分类分组
        let grouped = Dictionary(grouping: stations) { $0.category }

        return Station.Category.allCases.compactMap { category in
            guard let categoryStations = grouped[category],
                  !categoryStations.isEmpty else {
                return nil
            }

            let items = categoryStations.map { station -> CPListItem in
                let item = CPListItem(
                    text: station.name,
                    detailText: station.frequency,
                    image: UIImage(systemName: category.iconName)
                )

                item.handler = { [weak self] _, completion in
                    Task { @MainActor in
                        AppState.shared.playStation(station)

                        // 切换到正在播放页面
                        if let tabBar = self?.interfaceController?.rootTemplate as? CPTabBarTemplate {
                            tabBar.selectTemplate(at: 1)
                        }

                        completion()
                    }
                }

                return item
            }

            return CPListSection(
                items: items,
                header: category.displayName,
                sectionIndexTitle: nil
            )
        }
    }

    // MARK: - State Bindings

    private func setupStateBindings() {
        Task { @MainActor in
            AppState.shared.$currentStation
                .receive(on: DispatchQueue.main)
                .sink { [weak self] station in
                    self?.updateListSelection(for: station)
                }
                .store(in: &cancellables)
        }
    }

    private func updateListSelection(for station: Station) {
        // CarPlay 列表会自动显示正在播放的项目
    }
}

// MARK: - Station Category Extension for CarPlay
extension Station.Category {
    var iconName: String {
        switch self {
        case .traffic: return "car.fill"
        case .news: return "newspaper.fill"
        case .music: return "music.note"
        case .voice: return "mic.fill"
        case .classic: return "theatermasks.fill"
        }
    }
}
```

---

## 七、WaveBox 推荐的 CarPlay 结构

```
CPTabBarTemplate (根)
├── Tab 1: CPListTemplate "电台"
│   ├── Section: 交通广播
│   │   ├── 北京交通 FM 103.9
│   │   └── 上海交通 FM 105.7
│   ├── Section: 新闻频道
│   └── Section: 音乐频道
│
├── Tab 2: CPListTemplate "收藏" (可选)
│   └── 用户收藏的电台
│
└── Tab 3: CPNowPlayingTemplate "正在播放"
    ├── 专辑封面 (App 图标)
    ├── 电台名称
    ├── 频率信息
    ├── [上一个] 按钮
    └── [下一个] 按钮
```

---

## 八、完整文件结构

```
WaveBox/
├── WaveBox.entitlements              # 新增：权限文件
├── Sources/
│   ├── CarPlay/                      # 新增：CarPlay 模块
│   │   ├── CarPlaySceneDelegate.swift
│   │   └── CarPlayTemplateManager.swift (可选)
│   ├── Models/
│   │   └── AppState.swift            # 修改：添加 shared 单例
│   └── ...
└── Info.plist                        # 修改：添加 CarPlay Scene 配置
```

---

## 九、测试 CarPlay

### 9.1 模拟器测试

1. 打开 **Simulator**
2. 菜单栏 **I/O** → **External Displays** → **CarPlay**
3. 会弹出一个 CarPlay 模拟器窗口

### 9.2 真机测试

1. 将 iPhone 连接到 CarPlay 兼容的车载系统
2. 或使用 CarPlay 模拟器盒子

---

## 十、进阶功能 (可选)

### 10.1 收藏电台列表

```swift
private func createFavoritesListTemplate() -> CPListTemplate {
    let favoriteStations = loadFavoriteStations()
    let items = favoriteStations.map { createListItem(for: $0) }

    let template = CPListTemplate(title: "收藏", sections: [
        CPListSection(items: items)
    ])
    template.tabTitle = "收藏"
    template.tabImage = UIImage(systemName: "heart.fill")

    return template
}
```

### 10.2 错误处理

```swift
private func showErrorAlert(message: String) {
    let alert = CPAlertTemplate(
        titleVariants: ["播放错误"],
        actions: [
            CPAlertAction(title: "重试", style: .default) { [weak self] _ in
                Task { @MainActor in
                    AppState.shared.togglePlayback()
                }
                self?.interfaceController?.dismissTemplate(animated: true, completion: nil)
            },
            CPAlertAction(title: "取消", style: .cancel) { [weak self] _ in
                self?.interfaceController?.dismissTemplate(animated: true, completion: nil)
            }
        ]
    )

    interfaceController?.presentTemplate(alert, animated: true, completion: nil)
}
```

---

## 十一、实施步骤清单

| 步骤 | 任务 | 优先级 |
|-----|------|-------|
| 1 | 向 Apple 申请 CarPlay Audio 权限 | 必须 |
| 2 | 创建 `WaveBox.entitlements` 文件 | 必须 |
| 3 | 更新 `Info.plist` 添加 CarPlay Scene | 必须 |
| 4 | 实现 `CarPlaySceneDelegate` | 必须 |
| 5 | 修改 `AppState` 添加 shared 单例 | 必须 |
| 6 | CarPlay 模拟器测试 | 必须 |
| 7 | 添加收藏电台功能 | 可选 |
| 8 | 添加搜索功能 | 可选 |
| 9 | 添加语音控制 | 可选 |

---

## 十二、注意事项

1. **审核要求**：CarPlay 应用需要额外审核，确保 UI 符合 Apple 的车载安全规范
2. **模板限制**：CarPlay 只能使用 Apple 提供的模板，无法自定义 UI
3. **列表深度**：最多支持 5 层嵌套
4. **按钮限制**：Now Playing 模板最多 2 个自定义按钮
5. **响应时间**：所有操作必须在 10 秒内响应

---

## 十三、与自定义 UI 的对比

| 方面 | CarPlay 模板 | 自定义 SwiftUI |
|-----|-------------|---------------|
| 布局 | 固定 | 完全自由 |
| 颜色 | 系统控制 | 自定义 |
| 字体 | 系统控制 | 自定义 |
| 动画 | 系统控制 | 自定义 |
| 安全性 | Apple 审核通过 | - |
| 一致性 | 与其他 CarPlay App 一致 | - |

**总结**：开发者只需要提供**数据和交互逻辑**，Apple 负责**渲染和样式**。

---

## 参考资料

- [CPTemplate | Apple Developer Documentation](https://developer.apple.com/documentation/carplay/cptemplate)
- [CarPlay | Apple Developer Documentation](https://developer.apple.com/documentation/carplay)
- [CarPlay Developer Guide](https://developer.apple.com/download/files/CarPlay-Developer-Guide.pdf)
- [CPNowPlayingTemplate | Apple Developer Documentation](https://developer.apple.com/documentation/carplay/cpnowplayingtemplate)
- [CPListTemplate | Apple Developer Documentation](https://developer.apple.com/documentation/carplay/cplisttemplate)
