# WaveBox UI 重设计方案

> 极简 | 独立开发者风格 | 有质感 | 横屏适配

---

## 一、设计理念

### 1.1 核心定位

```
"在嘈杂的世界，我们只做一件事 —— 让你纯粹地听。"
```

**品牌人格**：
- 像无印良品一样克制
- 像 Apple 产品一样精致
- 像独立开发者一样有温度

### 1.2 设计原则

| 原则 | 描述 | 实现方式 |
|------|------|----------|
| **极致克制** | 每个元素都要证明存在的必要性 | 删除一切不必要的装饰 |
| **大胆留白** | 呼吸空间是设计的一部分 | 使用 2025 夸张极简主义趋势 |
| **工艺细节** | 细节体现独立开发者的匠心 | 微交互、触觉反馈、动画 |
| **功能优先** | 形式服务于功能 | 所有设计决策基于用户场景 |

---

## 二、配色方案优化

### 2.1 当前问题

当前紫色渐变较为强烈，建议采用更柔和的配色：

```swift
// 当前配色 (过于饱和)
purpleDeep: #1e0f2e
purpleMid: #442160
purpleGlow: #a855f7
pinkGlow: #ec4899
```

### 2.2 新配色方案：温暖极简 (Warm Minimalism)

推荐方案：**深空灰 + 琥珀强调色**

```swift
// 新配色方案
struct WaveBoxColors {
    // 背景层级
    static let backgroundPrimary = Color(hex: "0A0A0B")   // 纯净深黑
    static let backgroundSecondary = Color(hex: "141415") // 卡片背景
    static let backgroundTertiary = Color(hex: "1C1C1E")  // 悬浮层

    // 强调色 (温暖琥珀)
    static let accentPrimary = Color(hex: "F59E0B")       // 主强调色
    static let accentSecondary = Color(hex: "FBBF24")     // 次强调色

    // 文字
    static let textPrimary = Color.white                   // 主文字
    static let textSecondary = Color.white.opacity(0.7)   // 次文字
    static let textTertiary = Color.white.opacity(0.4)    // 弱文字

    // 分隔线
    static let separator = Color.white.opacity(0.06)
}
```

**配色理由**：
- 深空灰背景：更现代、更专业、护眼
- 琥珀强调色：温暖、高端、与银色图标呼应
- 符合 2025 "Warm Minimalism" 设计趋势

### 2.3 渐变方案

```swift
// 背景渐变 (极其微妙)
static let backgroundGradient = LinearGradient(
    colors: [
        Color(hex: "0A0A0B"),
        Color(hex: "0D0D0E")
    ],
    startPoint: .top,
    endPoint: .bottom
)

// 播放按钮渐变 (温暖)
static let playButtonGradient = LinearGradient(
    colors: [
        Color(hex: "FBBF24"),
        Color(hex: "F59E0B")
    ],
    startPoint: .topLeading,
    endPoint: .bottomTrailing
)
```

---

## 三、设计系统规范

### 3.1 间距系统 (8pt Grid)

```swift
struct Spacing {
    static let xs: CGFloat = 4    // 图标与文字
    static let s: CGFloat = 8     // 紧凑元素
    static let m: CGFloat = 16    // 标准间距
    static let l: CGFloat = 24    // 区块间距
    static let xl: CGFloat = 32   // 大区块
    static let xxl: CGFloat = 48  // 主要区域
    static let xxxl: CGFloat = 64 // 页面边距
}
```

### 3.2 圆角规范

```swift
struct CornerRadius {
    static let small: CGFloat = 8     // 小按钮
    static let medium: CGFloat = 12   // 卡片
    static let large: CGFloat = 16    // 大卡片
    static let xlarge: CGFloat = 24   // 底部弹窗
    static let full: CGFloat = 999    // 胶囊
}
```

### 3.3 字体层级

```swift
struct Typography {
    // 大标题 - 电台名称
    static let largeTitle = Font.system(size: 32, weight: .bold, design: .default)

    // 标题 - 频率
    static let title = Font.system(size: 20, weight: .medium, design: .default)

    // 正文
    static let body = Font.system(size: 17, weight: .regular, design: .default)

    // 次要文字
    static let caption = Font.system(size: 13, weight: .regular, design: .default)

    // 等宽数字 - 时间、频率
    static let mono = Font.system(size: 17, weight: .medium, design: .monospaced)
}
```

---

## 四、竖屏播放界面重设计

### 4.1 布局结构

```
┌─────────────────────────────────┐
│                                 │ 8pt
├─────────────────────────────────┤
│           [设置按钮]         ← │ 顶部栏 (44pt)
├─────────────────────────────────┤
│                                 │
│                                 │
│         [电台图标]              │ 96x96
│         中国之声               │ 32pt Bold
│         FM 106.1 MHz           │ 17pt
│         ● 正在直播              │ 13pt + 脉冲动画
│                                 │
├─────────────────────────────────┤
│                                 │
│                                 │
│     ┌─────────┐ ┌─────────┐    │
│     │  ⏯️   │ │  ⏭️   │    │ 100x100pt
│     └─────────┘ └─────────┘    │
│                                 │
├─────────────────────────────────┤
│   ▁▂▃▄▅▆▇█▇▆▅▄▃▂▁▂▃▄▅▆▇...    │ 波形 50pt
├─────────────────────────────────┤
│         [定时关闭]              │ 胶囊按钮
├─────────────────────────────────┤
│                                 │ 安全区域
└─────────────────────────────────┘
```

### 4.2 关键改动

**1. 移除粒子背景动画**
```swift
// 移除
AnimatedBackground(enableParticles: true, enableRisingParticles: true, enableGlowOrbs: true)

// 替换为纯色/微妙渐变
Color.backgroundPrimary
    .ignoresSafeArea()
```

**2. 放大电台名称字体**
```swift
// 从 18pt → 32pt
Text(station.name)
    .font(.system(size: 32, weight: .bold))
    .foregroundColor(.textPrimary)
```

**3. 简化顶部栏**
```swift
// 只保留设置按钮，移除定时器徽章 (移到定时按钮上)
HStack {
    Spacer()

    Button(action: { showSettings = true }) {
        Image(systemName: "gearshape")
            .font(.system(size: 20, weight: .medium))
            .foregroundColor(.textSecondary)
    }
}
```

**4. 波形可视化简化**
```swift
// 减少柱数，增加间距
WaveVisualizer(barCount: 20, barWidth: 4, spacing: 8)
    .foregroundColor(.accentPrimary.opacity(0.6))
```

### 4.3 视觉效果

**播放按钮光晕**
```swift
Circle()
    .fill(WaveBoxColors.playButtonGradient)
    .frame(width: 100, height: 100)
    .shadow(color: .accentPrimary.opacity(0.4), radius: 30, y: 10)
```

**直播指示灯**
```swift
HStack(spacing: 6) {
    Circle()
        .fill(.green)
        .frame(width: 8, height: 8)
        .overlay(
            Circle()
                .stroke(.green.opacity(0.3), lineWidth: 4)
                .scaleEffect(isAnimating ? 1.5 : 1)
                .opacity(isAnimating ? 0 : 1)
        )

    Text("直播中")
        .font(.caption)
        .foregroundColor(.textSecondary)
}
```

---

## 五、横屏/车载模式重设计

### 5.1 布局结构

```
┌──────────────────────────────────────────────────────────────┐
│                                                              │
│  ┌──────────────┐        ┌─────────────┐      ┌──────────┐  │
│  │              │        │             │      │          │  │
│  │  [电台图标]   │        │    ⏯️     │      │  ⏰ 定时  │  │
│  │  中国之声    │        │   160pt    │      │          │  │
│  │  FM 106.1   │        │             │      │  ⚙️ 设置  │  │
│  │  ● 直播中    │        │             │      │          │  │
│  │              │        └─────────────┘      └──────────┘  │
│  └──────────────┘                                            │
│       max 300pt              center                 160pt    │
│                                                              │
├──────────────────────────────────────────────────────────────┤
│  ▁▂▃▄▅▆▇█▇▆▅▄▃▂▁▂▃▄▅▆▇█▇▆▅▄▃▂▁▂▃▄▅▆▇█▇▆▅...               │
│                          波形可视化 (60pt)                    │
└──────────────────────────────────────────────────────────────┘
```

### 5.2 关键改动

**1. 超大播放按钮 (160pt)**
```swift
// 车载场景：盲操作优化
private let landscapePlayButtonSize: CGFloat = 160
```

**2. 移除前进/后退按钮**
```swift
// 简化为单一大播放按钮
// 切换电台通过手势完成 (左右滑动)
```

**3. 快捷操作卡片**
```swift
VStack(spacing: 16) {
    QuickActionButton(
        icon: "timer",
        title: "定时",
        subtitle: appState.sleepTimerMinutes > 0 ? "\(appState.formattedSleepTimer)" : "关闭"
    )

    QuickActionButton(
        icon: "gearshape",
        title: "设置",
        subtitle: ""
    )
}
.frame(width: 160)
```

**4. 手势控制**
```swift
.gesture(
    DragGesture()
        .onEnded { value in
            if value.translation.width < -50 {
                // 左滑：下一个电台
                appState.nextStation()
            } else if value.translation.width > 50 {
                // 右滑：上一个电台
                appState.previousStation()
            }
        }
)
```

### 5.3 智能模式切换

```swift
// 检测车载蓝牙连接
func checkCarPlayConnection() {
    let session = AVAudioSession.sharedInstance()
    let route = session.currentRoute

    for output in route.outputs {
        if output.portType == .carAudio || output.portType == .bluetoothA2DP {
            // 自动进入横屏模式
            isCarModeEnabled = true
        }
    }
}
```

---

## 六、微交互设计

### 6.1 触觉反馈规范

| 操作 | 反馈类型 | 强度 |
|------|----------|------|
| 播放/暂停 | `.impact(.heavy)` | 强 |
| 切换电台 | `.impact(.medium)` | 中 |
| 定时设置 | `.impact(.light)` | 轻 |
| 收藏 | `.notification(.success)` | 成功 |
| 错误 | `.notification(.error)` | 警告 |

### 6.2 动画规范

**弹簧动画**
```swift
.animation(.spring(response: 0.3, dampingFraction: 0.7), value: isPressed)
```

**播放按钮呼吸**
```swift
Circle()
    .scaleEffect(isPlaying ? 1.02 : 1.0)
    .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: isPlaying)
```

**电台切换**
```swift
.transition(.asymmetric(
    insertion: .move(edge: .trailing).combined(with: .opacity),
    removal: .move(edge: .leading).combined(with: .opacity)
))
```

### 6.3 加载状态

```swift
// 骨架屏
if isLoading {
    RoundedRectangle(cornerRadius: 12)
        .fill(Color.backgroundSecondary)
        .shimmering()
}
```

---

## 七、独立开发者细节

### 7.1 文案人性化

```swift
// 加载文案
let loadingMessages = [
    "正在连接电台...",
    "为您准备节目中...",
    "马上就好..."
]

// 错误提示
let errorMessages = [
    "network": "网络好像走丢了，稍后再试试吧",
    "stream": "电台信号不太好，换一个试试？",
    "unknown": "出了点小问题，我们正在修复"
]

// 空状态
let emptyStateMessage = """
还没有收藏电台
点击 ⭐ 收藏你喜欢的声音
"""
```

### 7.2 节日彩蛋

```swift
// 检测节日
func getCurrentHoliday() -> Holiday? {
    let today = Date()
    // 春节、元宵、中秋等...
    return detectHoliday(from: today)
}

// 应用彩蛋
if let holiday = getCurrentHoliday() {
    switch holiday {
    case .spring:
        // Logo 添加红丝带
    case .midAutumn:
        // 播放按钮月亮形状
    case .christmas:
        // 雪花粒子效果
    }
}
```

### 7.3 关于页面

```markdown
## 关于 WaveBox

在一个充满噪音的世界，
我们需要一个纯粹收听的角落。

WaveBox 诞生于一个下午的灵感——
当时我正开车回家，被收音机主持人的声音治愈。
但手机上的电台 App 却用复杂的界面打断了这份宁静。

所以我决定做一款不一样的收音机：
没有广告，没有推送，没有多余的功能。
只有电台，只有声音，只有你。

—— WaveBox 开发者

---

感谢 Radio-Browser.info 提供的开放电台数据
感谢每一位选择 WaveBox 的听众 ❤️
```

---

## 八、实施优先级

### P0 - 必须实现 (1周)

1. [x] 配色方案更新 (深空灰 + 琥珀)
2. [ ] 字体层级调整 (电台名 32pt)
3. [ ] 移除粒子背景动画
4. [ ] 简化顶部栏
5. [ ] 播放按钮光晕优化

### P1 - 重要改进 (2周)

1. [ ] 横屏布局重设计 (160pt 播放按钮)
2. [ ] 手势控制 (左右滑动切换)
3. [ ] 触觉反馈强化
4. [ ] 波形可视化简化
5. [ ] 加载骨架屏

### P2 - 体验增强 (1个月)

1. [ ] 文案人性化
2. [ ] 空状态设计
3. [ ] 错误提示美化
4. [ ] 关于页面
5. [ ] 节日彩蛋系统

---

## 九、效果对比

### 改动前

- 紫色渐变背景 + 粒子动画
- 电台名 18pt
- 双按钮控制 (播放 + 下一个)
- 横屏按钮 70-140pt
- 复杂的光效

### 改动后

- 纯净深黑背景
- 电台名 32pt (大胆极简)
- 单播放按钮 + 手势控制
- 横屏按钮 160pt (车载优化)
- 温暖琥珀强调色
- 极简但有质感

---

**设计版本**: v2.0
**创建日期**: 2026-01-03
**状态**: 待实施
