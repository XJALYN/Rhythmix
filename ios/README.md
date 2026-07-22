# RhythmOfThings iOS

万物节拍器 — 利用手机加速度计和陀螺仪捕捉规律性动作，实时转化为鼓点节奏。

## 功能

| 模块 | 说明 |
|------|------|
| **Capture Studio** | 实时运动捕捉、波形可视化、BPM 检测、音色包选择、灵敏度调节、录制保存 |
| **Rhythm Collection** | 浏览/搜索/筛选节奏片段、预览播放、添加到混音器、滑动删除 |
| **Life Mixer** | 多轨混音、音量/声像调节、静音、循环播放 |
| **Share & Save** | 波形预览、WAV 导出、系统分享面板 |
| **应用评分** | 首次启动满 24 小时后，若用户未评分则弹出评分提示（支持「立即评分」「以后再说」「不再询问」） |
| **多语言** | 英语、简体中文、日语、韩语、西班牙语，可在设置中切换 |

## 运行

1. 用 Xcode 打开 `ios/RhythmOfThings.xcodeproj`
2. 选择模拟器或真机
3. Command + R 运行

或在终端：

```bash
cd ios
xcodegen generate   # 若修改了 project.yml
xcodebuild -scheme RhythmOfThings -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0' build
```

## 测试评分弹窗

Debug 模式下：设置 → Debug → **Simulate 1 Day Passed** 可立即触发评分提示。

## 项目结构

```
ios/RhythmOfThings/
├── App/              # 入口与全局状态
├── Models/           # 数据模型
├── Services/         # 运动捕捉、音频、存储、评分、本地化
├── Views/            # SwiftUI 界面
└── Resources/        # 多语言字符串
```

## 权限

- **运动与健身**：捕捉设备加速度/陀螺仪数据（Info.plist 已配置 `NSMotionUsageDescription`）
