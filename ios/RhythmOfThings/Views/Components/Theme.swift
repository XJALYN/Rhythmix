import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.07, green: 0.07, blue: 0.07)
    static let backgroundDark = Color(red: 0.04, green: 0.04, blue: 0.06)
    static let card = Color.white.opacity(0.05)
    static let border = Color.white.opacity(0.1)
    static let cyan = Color(red: 0.13, green: 0.83, blue: 0.93)
    static let fuchsia = Color(red: 0.85, green: 0.27, blue: 0.94)
    static let gradient = LinearGradient(
        colors: [Color(red: 0.4, green: 0.9, blue: 1), fuchsia],
        startPoint: .leading,
        endPoint: .trailing
    )
    static let gradientVertical = LinearGradient(
        colors: [fuchsia, cyan],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let trackColors: [Color] = [
        cyan, fuchsia, .green, .orange, .purple, .yellow
    ]
}

struct GlowBackground: View {
    var style: Int = 0

    var body: some View {
        ZStack {
            (style == 1 ? AppTheme.backgroundDark : AppTheme.background).ignoresSafeArea()
            Circle()
                .fill(AppTheme.cyan.opacity(0.1))
                .frame(width: 320, height: 320)
                .blur(radius: 60)
                .offset(x: style == 1 ? 0 : -40, y: style == 1 ? -80 : -120)
            Circle()
                .fill(AppTheme.fuchsia.opacity(0.1))
                .frame(width: 280, height: 280)
                .blur(radius: 50)
                .offset(x: 100, y: 180)
            if style == 0 {
                Circle()
                    .fill(AppTheme.cyan.opacity(0.05))
                    .frame(width: 240, height: 240)
                    .blur(radius: 40)
                    .offset(x: -80, y: 300)
            }
        }
    }
}

struct StatusBarStrip: View {
    let sensorLabel: String

    var body: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.cyan)
                Text(sensorLabel)
                    .font(.caption2.monospaced())
                    .foregroundStyle(AppTheme.cyan)
            }
            Spacer()
            Text(Date(), style: .time)
                .font(.caption2.monospaced())
                .foregroundStyle(.gray)
            Image(systemName: "battery.100")
                .font(.caption2)
                .foregroundStyle(.gray)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }
}

struct GradientTitle: View {
    let subtitle: String
    let title: String
    var centered = false

    var body: some View {
        VStack(alignment: centered ? .center : .leading, spacing: 2) {
            Text(subtitle.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(3)
                .foregroundStyle(AppTheme.fuchsia)
            Text(title)
                .font(.system(size: centered ? 18 : 20, weight: .bold))
                .foregroundStyle(AppTheme.gradient)
        }
        .frame(maxWidth: centered ? .infinity : nil)
    }
}

struct IconNavButton: View {
    let icon: String
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.gray.opacity(0.9))
                .frame(width: 40, height: 40)
                .background(AppTheme.card)
                .clipShape(Circle())
                .overlay(Circle().stroke(AppTheme.border))
        }
    }
}

struct RadialBar: View {
    let index: Int
    let height: CGFloat

    var body: some View {
        let angle = Double(index) / 16.0 * 2 * .pi - .pi / 2
        let innerR: CGFloat = 60
        let outerR: CGFloat = 60 + 18 * height
        let cx: CGFloat = 128
        let cy: CGFloat = 128
        Path { path in
            path.move(to: CGPoint(x: cx + innerR * CGFloat(cos(angle)), y: cy + innerR * CGFloat(sin(angle))))
            path.addLine(to: CGPoint(x: cx + outerR * CGFloat(cos(angle)), y: cy + outerR * CGFloat(sin(angle))))
        }
        .stroke(index % 4 == 0 ? AppTheme.fuchsia : AppTheme.cyan, style: StrokeStyle(lineWidth: index % 4 == 0 ? 2 : 3, lineCap: .round))
        .opacity(0.5 + Double(height) * 0.5)
    }
}

struct RadialWaveformView: View {
    let barHeights: [CGFloat]
    let bpm: Double
    let isStable: Bool
    let isRecording: Bool

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppTheme.cyan.opacity(0.2), lineWidth: 2)
                .frame(width: 256, height: 256)
                .shadow(color: AppTheme.cyan.opacity(0.25), radius: 30)

            Circle()
                .stroke(AppTheme.cyan.opacity(0.3), lineWidth: 1.5)
                .frame(width: 200, height: 200)

            Circle()
                .stroke(AppTheme.cyan.opacity(0.7), lineWidth: 2)
                .frame(width: 160, height: 160)

            ZStack {
                ForEach(0..<16, id: \.self) { i in
                    RadialBar(index: i, height: i < barHeights.count ? barHeights[i] : 0.3)
                }
            }
            .frame(width: 256, height: 256)

            Circle()
                .fill(RadialGradient(
                    colors: [AppTheme.cyan.opacity(0.6), AppTheme.cyan.opacity(0.1), .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: 45
                ))
                .frame(width: 90, height: 90)

            Circle()
                .fill(AppTheme.background)
                .frame(width: 44, height: 44)
                .overlay(Circle().stroke(AppTheme.cyan, lineWidth: 2))

            VStack(spacing: 2) {
                Text("BPM")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(AppTheme.cyan)
                Text(bpm > 0 ? String(format: "%.0f", bpm) : "—")
                    .font(.system(size: 48, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)
                Text(isStable ? "· STABLE ·" : "· LIVE ·")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.gray)
            }

            if isRecording {
                Circle()
                    .stroke(Color.red.opacity(0.5), lineWidth: 3)
                    .frame(width: 270, height: 270)
                    .scaleEffect(1.05)
                    .opacity(0.6)
            }
        }
        .frame(width: 256, height: 256)
    }
}

struct SoundPackTile: View {
    let pack: SoundPack
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: pack.icon)
                    .font(.title3)
                    .foregroundStyle(isSelected ? pack.accentColor : .gray)
                Text(pack.localizedName.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(isSelected ? pack.accentColor : .gray)
            }
            .frame(width: 80, height: 80)
            .background(
                isSelected
                    ? LinearGradient(colors: [pack.accentColor.opacity(0.3), pack.accentColor.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    : LinearGradient(colors: [Color.white.opacity(0.05), Color.white.opacity(0.02)], startPoint: .top, endPoint: .bottom)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? pack.accentColor : AppTheme.border, lineWidth: isSelected ? 1.5 : 1)
            )
            .shadow(color: isSelected ? pack.accentColor.opacity(0.4) : .clear, radius: 10)
        }
    }
}

struct CustomTabBar: View {
    @Binding var selected: AppTab

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [AppTheme.background.opacity(0), AppTheme.background], startPoint: .top, endPoint: .bottom)
                .frame(height: 24)
            HStack {
                ForEach(AppTab.allCases) { tab in
                    Button {
                        selected = tab
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 18))
                            Text(tab.label.uppercased())
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1)
                        }
                        .foregroundStyle(selected == tab ? AppTheme.cyan : .gray)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 24)
            .background(Color(red: 0.04, green: 0.04, blue: 0.04).opacity(0.95))
            .overlay(Rectangle().frame(height: 1).foregroundStyle(Color.white.opacity(0.05)), alignment: .top)
        }
    }
}

struct ToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .shadow(radius: 8)
    }
}

struct StereoWaveformView: View {
    let beats: [TimeInterval]
    let duration: TimeInterval
    var progress: Double = 0

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let mid = h / 2
            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: 0, y: mid))
                    p.addLine(to: CGPoint(x: w, y: mid))
                }
                .stroke(Color.white.opacity(0.06), lineWidth: 1)

                ForEach(0..<Int(w / 6), id: \.self) { i in
                    let x = CGFloat(i) * 6 + 3
                    let seed = sin(Double(i) * 0.7) * 0.5 + cos(Double(i) * 0.3) * 0.3
                    let barH = (0.15 + abs(seed) * 0.85) * mid * 0.9
                    let played = Double(i) / Double(w / 6) < progress
                    Path { p in
                        p.move(to: CGPoint(x: x, y: mid - barH))
                        p.addLine(to: CGPoint(x: x, y: mid + barH))
                    }
                    .stroke(
                        played
                            ? LinearGradient(colors: [AppTheme.cyan, AppTheme.fuchsia], startPoint: .top, endPoint: .bottom)
                            : LinearGradient(colors: [.gray.opacity(0.3), .gray.opacity(0.2)], startPoint: .top, endPoint: .bottom),
                        style: StrokeStyle(lineWidth: 2, lineCap: .round)
                    )
                }

                if !beats.isEmpty, duration > 0 {
                    ForEach(beats.indices, id: \.self) { i in
                        let x = beats[i] / duration * w
                        Path { p in
                            p.move(to: CGPoint(x: x, y: mid - h * 0.35))
                            p.addLine(to: CGPoint(x: x, y: mid + h * 0.35))
                        }
                        .stroke(AppTheme.cyan.opacity(0.5), lineWidth: 1)
                    }
                }

                if progress > 0 {
                    let px = w * progress
                    Path { p in
                        p.move(to: CGPoint(x: px, y: 4))
                        p.addLine(to: CGPoint(x: px, y: h - 4))
                    }
                    .stroke(.white, lineWidth: 1.5)
                    Circle()
                        .fill(.white)
                        .frame(width: 8, height: 8)
                        .overlay(Circle().fill(AppTheme.fuchsia).frame(width: 4, height: 4))
                        .position(x: px, y: 4)
                }
            }
        }
    }
}

extension SoundPack {
    var icon: String {
        switch self {
        case .kick: return "circle.circle.fill"
        case .snare: return "oval.fill"
        case .hihat: return "line.3.horizontal"
        case .synth: return "waveform.path"
        }
    }

    var accentColor: Color {
        switch self {
        case .kick, .hihat: return AppTheme.cyan
        case .snare: return .gray
        case .synth: return AppTheme.fuchsia
        }
    }
}
