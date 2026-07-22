<div align="center">

# Rhythmix · 万物节拍

**Turn everyday motion into beats · 把日常万物变成你的节拍**

An open-source, on-device iOS app that captures any rhythmic motion via the iPhone's accelerometer and gyroscope, converts it into drum beats in real time, and lets you mix everyday rhythms into a track.

开源、本地优先的 iOS 应用——用 iPhone 的加速度计与陀螺仪捕捉任何规律性动作，实时转化为鼓点节奏，并把日常万物的节奏混成一首曲子。

[![Platform](https://img.shields.io/badge/platform-iOS%2016%2B-22D3EE?style=flat-square)](#)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-D946EF?style=flat-square)](#)
[![License](https://img.shields.io/badge/license-MIT-22D3EE?style=flat-square)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-D946EF?style=flat-square)](#contributing)

[Features](#features) · [Screens](#screens) · [How it works](#how-it-works) · [Quick Start](#quick-start) · [中文说明](#中文说明)

</div>

---

## ✨ Concept

> Strap it to your leg while running, and your cadence becomes driving drums. Stick it on a washing machine, and the spinning drum becomes electronic music. Collect the *rhythms of life*, mix them locally, and compose a track co-performed by everyday objects.

Rhythmix reads CoreMotion accelerometer/gyroscope data, detects periodic motion peaks, estimates BPM, and triggers a sound engine on every detected beat — all in real time, entirely on-device. No cloud, no uploads, no tracking.

## 🎬 Screens

The repository ships with both an **iOS native app** (`ios/`) and a set of **HTML interactive prototypes** at the repo root for quick preview in any browser.

| # | Screen | Prototype | Purpose |
|---|--------|-----------|---------|
| 01 | Capture Studio | [`Capture_Studio-capture.html`](Capture_Studio-capture.html) | Record real-time motion data via accelerometer and instantly hear it converted into drum sounds. |
| 02 | Rhythm Collection | [`Rhythm_Collection-library.html`](Rhythm_Collection-library.html) | Browse, tag, and manage saved rhythm clips captured from daily objects. |
| 03 | Life Mixer | [`Life_Mixer-mixer.html`](Life_Mixer-mixer.html) | Layer multiple captured rhythms onto a timeline to compose a cohesive track. |
| 04 | Share & Save | [`Share_Save-export.html`](Share_Save-export.html) | Finalize the mix and export as audio or share directly to social platforms. |

Open [`index.html`](index.html) for the project landing page.

## 🚀 Features

| Module | Description |
|--------|-------------|
| **Capture Studio** | Real-time motion capture, radial waveform visualization, BPM detection, sound-pack selection, sensitivity control, record & save. |
| **Rhythm Collection** | Browse / search / filter saved clips, inline preview playback, add to mixer, swipe-to-delete. |
| **Life Mixer** | Multi-track timeline, per-track volume & pan, mute/solo, loop playback. |
| **Share & Save** | Stereo waveform preview, WAV export, system share sheet (Instagram / TikTok / WeChat). |
| **Rating prompt** | Prompts for an App Store rating after 24h of use, with *Rate now / Later / Never* options. |
| **i18n** | English · 简体中文 · 日本語 · 한국어 · Español, switchable in Settings. |

**Privacy:** 100% on-device. No backend, no analytics, no cloud storage.

## ⚙️ How it works

1. **Motion Sampling** — High-frequency accelerometer readings are combined into a 1-D energy signal.
2. **Peak Detection** — Threshold (driven by the sensitivity slider) decides which motion peaks count as beats.
3. **Tempo Estimation** — A sliding window averages beat intervals into a stable BPM.
4. **Sound Synthesis** — `AVAudioEngine` triggers the selected sound pack on every beat. Motion becomes sound.

```swift
manager.accelerometerUpdateInterval = 1.0 / 100.0
manager.startAccelerometerUpdates(to: .main) { data, _ in
    guard let v = data?.acceleration else { return }
    let energy = sqrt(v.x*v.x + v.y*v.y + v.z*v.z)
    if energy > threshold {
        engine.trigger(.kick)   // 🥁 beat
        onBeat(energy)
    }
}
```

## 🛠 Tech Stack

- **SwiftUI** — declarative UI, all screens & animations
- **CoreMotion** — accelerometer + gyroscope high-rate sampling
- **AVAudioEngine** — real-time sound synthesis & multi-track mixing
- **Codable + File Storage** — local persistence for clips & mixes
- **XcodeGen** — project generation from `project.yml`

## 🏃 Quick Start

```bash
# 1. clone
git clone https://github.com/<you>/rhythmix.git
cd rhythmix/ios

# 2. (optional) regenerate the Xcode project after editing project.yml
brew install xcodegen
xcodegen generate

# 3. open & run (⌘R)
open RhythmOfThings.xcodeproj
```

> ⚠️ Accelerometer & gyroscope require a **physical device**. The simulator runs the UI but cannot capture real motion.
> In Debug builds: **Settings → Debug → Simulate 1 Day Passed** triggers the rating prompt for testing.

### Permissions

- **Motion & Fitness** — required to read accelerometer/gyroscope data (`NSMotionUsageDescription` configured in Info.plist).

## 📁 Project Structure

```
.
├── index.html                      # Landing page (dark cyberpunk theme)
├── Capture_Studio-capture.html     # Prototype 01
├── Rhythm_Collection-library.html  # Prototype 02
├── Life_Mixer-mixer.html           # Prototype 03
├── Share_Save-export.html          # Prototype 04
├── 截图/                            # Screenshots
└── ios/
    ├── README.md                   # iOS-specific docs
    ├── project.yml                 # XcodeGen config
    └── RhythmOfThings/
        ├── App/                    # Entry & global state
        ├── Models/                 # RhythmClip, RhythmMix, MixTrack, SoundPack
        ├── Services/               # Motion, audio, storage, rating, i18n
        ├── Views/                  # SwiftUI screens & components
        └── Resources/              # Localized strings (en / zh-Hans / ja / ko / es)
```

## 🤝 Contributing

Contributions are welcome! Please open an issue first to discuss what you'd like to change.

1. Fork the repo
2. Create your feature branch (`git checkout -b feat/amazing-feature`)
3. Commit your changes (`git commit -m 'feat: add amazing feature'`)
4. Push to the branch (`git push origin feat/amazing-feature`)
5. Open a Pull Request

## 📄 License

Released under the **MIT License**. See [LICENSE](LICENSE) for details.

---

# 中文说明

<div align="center">

**万物节拍器 · Rhythmix**

用 iPhone 把日常万物的运动转化为节拍，本地混音，导出分享。完全开源、完全本地。

</div>

## 核心理念

> 绑在腿上跑步，你的步频变成激昂的鼓点；贴在洗衣机上，滚筒的旋转变成电子乐。你可以收集"生活的节奏"，在本地混音，创作一首由日常万物协奏的曲子。

Rhythmix 读取 iPhone 的 CoreMotion 加速度与陀螺仪信号，检测周期性运动峰值，估算 BPM，并按检测到的节拍触发音色引擎——所有处理在设备本地实时完成。零云端、零上传、零追踪。

## 四个核心界面

仓库同时包含 **iOS 原生 App**（`ios/`）与一组 **HTML 交互原型**（仓库根目录），可直接在浏览器预览。

| 编号 | 界面 | 原型链接 | 说明 |
|------|------|----------|------|
| 01 | 捕捉工作室 | [`Capture_Studio-capture.html`](Capture_Studio-capture.html) | 实时采集运动数据，立即听到转化为鼓点的声音。 |
| 02 | 节奏收藏 | [`Rhythm_Collection-library.html`](Rhythm_Collection-library.html) | 浏览、搜索、标签管理来自日常万物的节奏片段。 |
| 03 | 生活混音器 | [`Life_Mixer-mixer.html`](Life_Mixer-mixer.html) | 多轨时间线，把不同来源的节奏叠成一首完整曲目。 |
| 04 | 分享与保存 | [`Share_Save-export.html`](Share_Save-export.html) | 完成混音后导出音频或直接分享到社交平台。 |

打开 [`index.html`](index.html) 可查看项目主页。

## 功能特性

| 模块 | 说明 |
|------|------|
| **捕捉工作室** | 实时运动捕捉、环形波形可视化、BPM 检测、音色包选择、灵敏度调节、录制保存。 |
| **节奏收藏** | 浏览/搜索/筛选节奏片段、预览播放、添加到混音器、滑动删除。 |
| **生活混音器** | 多轨混音、音量/声像调节、静音/独奏、循环播放。 |
| **分享与保存** | 立体声波形预览、WAV 导出、系统分享面板（Instagram / TikTok / 微信）。 |
| **应用评分** | 首次启动满 24 小时后，若用户未评分则弹出评分提示（立即评分 / 以后再说 / 不再询问）。 |
| **多语言** | 英语、简体中文、日本語、한국어、Español，可在设置中切换。 |

**隐私：** 100% 本地处理。无后端、无分析 SDK、无云存储。

## 工作原理

1. **运动采集** — 高频率读取加速度向量，合成一维能量信号。
2. **峰值检测** — 阈值（由灵敏度滑块控制）决定哪些运动峰被识别为节拍。
3. **BPM 估算** — 滑动窗口平均节拍间隔，输出稳定 BPM。
4. **音色合成** — `AVAudioEngine` 实时触发所选音色包，节拍即声音。

## 技术栈

- **SwiftUI** — 声明式 UI，全部界面与动画
- **CoreMotion** — 加速度计 + 陀螺仪高频采样
- **AVAudioEngine** — 实时音色合成与多轨混音
- **Codable + 文件存储** — 节奏与混音本地持久化
- **XcodeGen** — 由 `project.yml` 生成 Xcode 工程

## 快速开始

```bash
# 1. 克隆仓库
git clone https://github.com/<你的用户名>/rhythmix.git
cd rhythmix/ios

# 2.（可选）修改 project.yml 后重新生成工程
brew install xcodegen
xcodegen generate

# 3. 打开并运行（⌘R）
open RhythmOfThings.xcodeproj
```

> ⚠️ 加速度计与陀螺仪只在**真机**上有意义，模拟器可运行 UI 但无法捕捉真实运动。
> Debug 模式下：**设置 → Debug → Simulate 1 Day Passed** 可立即触发评分弹窗测试。

### 所需权限

- **运动与健身**：捕捉设备加速度/陀螺仪数据（Info.plist 已配置 `NSMotionUsageDescription`）。

## 项目结构

```
.
├── index.html                      # 项目主页（深色赛博朋克风格）
├── Capture_Studio-capture.html     # 原型 01
├── Rhythm_Collection-library.html  # 原型 02
├── Life_Mixer-mixer.html           # 原型 03
├── Share_Save-export.html          # 原型 04
├── 截图/                            # 截图
└── ios/
    ├── README.md                   # iOS 专属文档
    ├── project.yml                 # XcodeGen 配置
    └── RhythmOfThings/
        ├── App/                    # 入口与全局状态
        ├── Models/                 # RhythmClip / RhythmMix / MixTrack / SoundPack
        ├── Services/               # 运动、音频、存储、评分、本地化
        ├── Views/                  # SwiftUI 界面与组件
        └── Resources/              # 多语言字符串（en / zh-Hans / ja / ko / es）
```

## 参与贡献

欢迎贡献！请先开 Issue 讨论你想改动的内容。

1. Fork 本仓库
2. 创建功能分支（`git checkout -b feat/your-feature`）
3. 提交修改（`git commit -m 'feat: 添加某某功能'`）
4. 推送分支（`git push origin feat/your-feature`）
5. 发起 Pull Request

## 许可证

基于 **MIT License** 开源，详见 [LICENSE](LICENSE)。

---

<div align="center">

Made with CoreMotion + AVAudioEngine · 本地优先，万物可节拍 · MIT © 2026

</div>
