# iOS 后台音频播放问题排查与解决

## 问题描述

WaveBox 电台应用在播放音频时，一旦切换到后台（按 Home 键或切换到其他 App），音频立即停止播放。

**症状表现：**
- 前台播放正常
- 切换后台后，日志显示播放状态从 `playing` 变为 `paused`
- 锁屏控制中心无法控制播放

## 排查过程

### 第一步：检查 AVAudioSession 配置

首先确认 `AudioPlayerService.swift` 中的音频会话配置：

```swift
let session = AVAudioSession.sharedInstance()
try session.setCategory(.playback, mode: .default, options: [.allowAirPlay])
try session.setActive(true)
```

**结论：** 配置正确，`.playback` 类别支持后台播放。

### 第二步：检查 AVPlayer 配置

确认 AVPlayer 的相关配置：

```swift
player?.preventsDisplaySleepDuringVideoPlayback = false
player?.allowsExternalPlayback = true
if #available(iOS 15.0, *) {
    player?.audiovisualBackgroundPlaybackPolicy = .continuesIfPossible
}
```

**结论：** 配置正确。

### 第三步：检查 Info.plist 中的 UIBackgroundModes

这是**关键发现**！

检查项目的 Build Settings 发现：
- `GENERATE_INFOPLIST_FILE = YES`（Xcode 自动生成 Info.plist）
- `INFOPLIST_KEY_UIBackgroundModes = audio`

但是检查构建后的 `WaveBox.app/Info.plist`，发现 **`UIBackgroundModes` 根本不存在！**

```bash
$ plutil -p WaveBox.app/Info.plist | grep UIBackgroundModes
# 无输出！
```

## 根本原因

**Xcode 的自动生成 Info.plist 功能（`GENERATE_INFOPLIST_FILE=YES`）不支持 `UIBackgroundModes` 这个 key！**

尝试过的格式：
- `INFOPLIST_KEY_UIBackgroundModes = "(audio)"` ❌ 不生效
- `INFOPLIST_KEY_UIBackgroundModes = audio` ❌ 不生效

无论使用什么格式，Xcode 都不会将 `UIBackgroundModes` 添加到自动生成的 Info.plist 中。

## 解决方案

### 方案：使用手动 Info.plist 文件

**步骤 1：创建 `WaveBox/Info.plist` 文件**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- 必需的 Bundle 标识 -->
    <key>CFBundleDevelopmentRegion</key>
    <string>$(DEVELOPMENT_LANGUAGE)</string>
    <key>CFBundleDisplayName</key>
    <string>WaveBox</string>
    <key>CFBundleExecutable</key>
    <string>$(EXECUTABLE_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$(PRODUCT_NAME)</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$(MARKETING_VERSION)</string>
    <key>CFBundleVersion</key>
    <string>$(CURRENT_PROJECT_VERSION)</string>
    
    <!-- 应用类别 -->
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.music</string>
    
    <!-- ⭐ 关键：后台音频模式 -->
    <key>UIBackgroundModes</key>
    <array>
        <string>audio</string>
    </array>
    
    <!-- Scene 配置 -->
    <key>UIApplicationSceneManifest</key>
    <dict>
        <key>UIApplicationSupportsMultipleScenes</key>
        <false/>
        <key>UISceneConfigurations</key>
        <dict/>
    </dict>
    
    <!-- 其他 UI 配置 -->
    <key>UIApplicationSupportsIndirectInputEvents</key>
    <true/>
    <key>UILaunchScreen</key>
    <dict/>
    <key>UIStatusBarStyle</key>
    <string>UIStatusBarStyleLightContent</string>
    <key>UISupportedInterfaceOrientations</key>
    <array>
        <string>UIInterfaceOrientationPortrait</string>
        <string>UIInterfaceOrientationLandscapeLeft</string>
        <string>UIInterfaceOrientationLandscapeRight</string>
    </array>
    <key>UISupportedInterfaceOrientations~ipad</key>
    <array>
        <string>UIInterfaceOrientationPortrait</string>
        <string>UIInterfaceOrientationPortraitUpsideDown</string>
        <string>UIInterfaceOrientationLandscapeLeft</string>
        <string>UIInterfaceOrientationLandscapeRight</string>
    </array>
</dict>
</plist>
```

**步骤 2：修改 Build Settings**

在 `project.pbxproj` 中修改 Debug 和 Release 配置：

```diff
- GENERATE_INFOPLIST_FILE = YES;
- INFOPLIST_KEY_CFBundleDisplayName = WaveBox;
- INFOPLIST_KEY_LSApplicationCategoryType = "public.app-category.music";
- INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
- INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
- INFOPLIST_KEY_UIBackgroundModes = audio;
- INFOPLIST_KEY_UILaunchScreen_Generation = YES;
- INFOPLIST_KEY_UIStatusBarStyle = UIStatusBarStyleLightContent;
- INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad = "...";
- INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = "...";
+ GENERATE_INFOPLIST_FILE = NO;
+ INFOPLIST_FILE = WaveBox/Info.plist;
```

**步骤 3：将 Info.plist 添加到项目**

在 `project.pbxproj` 的 `PBXFileReference` 和 `PBXGroup` 中添加 Info.plist 文件引用。

**步骤 4：清理并重新构建**

```bash
# 清理 DerivedData
rm -rf ~/Library/Developer/Xcode/DerivedData/WaveBox-*

# 从设备删除旧版本 App
# 在 Xcode 中 Cmd+Shift+K 清理，Cmd+R 重新构建
```

## 验证结果

构建后检查 Info.plist：

```bash
$ plutil -p WaveBox.app/Info.plist | grep -A2 UIBackgroundModes
"UIBackgroundModes" => [
  0 => "audio"
]
```

✅ `UIBackgroundModes` 正确包含 `audio` 值，后台播放功能正常工作。

## 经验总结

| 问题 | 原因 | 解决方案 |
|------|------|----------|
| UIBackgroundModes 不生效 | Xcode 自动生成 Info.plist 不支持此 key | 使用手动 Info.plist |
| 安装失败：invalid bundle | 手动 Info.plist 缺少必要字段 | 添加 CFBundleIdentifier 等必要字段 |

### 最佳实践建议

1. **对于需要后台能力的 App**，建议使用手动 Info.plist 而非 Xcode 自动生成
2. **手动 Info.plist 必须包含**以下 key：
   - `CFBundleIdentifier`
   - `CFBundleExecutable`
   - `CFBundleName`
   - `CFBundleVersion`
   - `CFBundleShortVersionString`
3. **可以使用 Xcode 变量**如 `$(PRODUCT_BUNDLE_IDENTIFIER)` 来保持与 Build Settings 同步
4. **修改 Info.plist 后**，务必清理 DerivedData 并从设备删除旧版本 App

---

*文档更新日期：2026-01-03*
