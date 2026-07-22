import SwiftUI

struct CaptureStudioView: View {
    @EnvironmentObject private var appState: AppState
    @State private var selectedPack: SoundPack = .kick
    @State private var sensitivity: Double = 0.72
    @State private var showSaveSheet = false
    @State private var showSettings = false
    @State private var showIntro = false
    @State private var clipTitle = ""
    @State private var sourceTag = ""
    @State private var loopMode = false
    @State private var pendingResult: (beats: [TimeInterval], duration: TimeInterval, bpm: Double) = ([], 0, 0)

    var body: some View {
        ZStack {
            GlowBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    StatusBarStrip(sensorLabel: "GYRO · \(Int(appState.motion.sensorQuality * 100))%")

                    header
                    radialVisualizer
                    sessionBar
                    soundPackSection
                    sensitivitySection
                    recordControls
                }
                .padding(.bottom, 100)
            }
        }
        .onAppear {
            appState.motion.setSensitivity(sensitivity)
            appState.motion.startMonitoring()
            wireBeatHandler()
        }
        .onDisappear { appState.motion.stopMonitoring() }
        .onChange(of: sensitivity) { _, v in appState.motion.setSensitivity(v) }
        .onChange(of: selectedPack) { _, _ in wireBeatHandler() }
        .sheet(isPresented: $showSaveSheet) { saveSheet }
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(appState)
        }
        .sheet(isPresented: $showIntro) {
            AppIntroductionView()
        }
    }

    private var header: some View {
        HStack {
            IconNavButton(icon: "info.circle") { showIntro = true }
            Spacer()
            GradientTitle(subtitle: L10n.liveSession, title: L10n.captureTitle, centered: true)
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .foregroundStyle(.gray)
                    .frame(width: 40, height: 40)
                    .background(AppTheme.card)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(AppTheme.border))
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }

    private var radialVisualizer: some View {
        VStack(spacing: 12) {
            RadialWaveformView(
                barHeights: appState.motion.radialBarHeights,
                bpm: appState.motion.currentBPM,
                isStable: appState.motion.isStable,
                isRecording: appState.motion.isRecording
            )
            .padding(.vertical, 8)
            .onTapGesture { appState.motion.tapBeat() }
        }
    }

    private var sessionBar: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(appState.motion.isRecording ? Color.red : AppTheme.cyan)
                .frame(width: 8, height: 8)
                .shadow(color: AppTheme.cyan.opacity(0.8), radius: 4)
            Text(L10n.session)
                .font(.caption2.monospaced())
                .foregroundStyle(.gray)
            Text(formatTime(appState.motion.sessionElapsed))
                .font(.caption.monospaced().weight(.semibold))
            Text("|")
                .foregroundStyle(.gray.opacity(0.4))
            Text(appState.motion.isRecording ? L10n.recording : L10n.recReady)
                .font(.caption2.monospaced())
                .foregroundStyle(appState.motion.isRecording ? .red : AppTheme.fuchsia)
        }
        .padding(.bottom, 16)
    }

    private var soundPackSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.soundPack.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(.gray)
                Spacer()
                Text("4/4 KITS")
                    .font(.caption2.monospaced())
                    .foregroundStyle(AppTheme.cyan)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(SoundPack.allCases) { pack in
                        SoundPackTile(pack: pack, isSelected: selectedPack == pack) {
                            selectedPack = pack
                            appState.drumEngine.play(pack: pack)
                        }
                    }
                }
                .padding(.horizontal, 24)
            }
        }
        .padding(.top, 8)
    }

    private var sensitivitySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "waveform")
                    .foregroundStyle(AppTheme.fuchsia)
                Text(L10n.sensitivity.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(.gray)
                Spacer()
                Text("\(Int(sensitivity * 100))%")
                    .font(.caption.monospaced().weight(.bold))
                    .foregroundStyle(AppTheme.cyan)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.05))
                    Capsule()
                        .fill(LinearGradient(colors: [AppTheme.cyan, AppTheme.fuchsia], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * sensitivity)
                    Circle()
                        .fill(.white)
                        .frame(width: 20, height: 20)
                        .overlay(Circle().stroke(AppTheme.fuchsia, lineWidth: 2))
                        .offset(x: geo.size.width * sensitivity - 10)
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            sensitivity = min(1, max(0, v.location.x / geo.size.width))
                        }
                )
            }
            .frame(height: 20)
            HStack {
                Text(L10n.subtle).font(.system(size: 9, design: .monospaced)).foregroundStyle(.gray)
                Spacer()
                Text(L10n.balanced).font(.system(size: 9, design: .monospaced)).foregroundStyle(.gray)
                Spacer()
                Text(L10n.aggressive).font(.system(size: 9, design: .monospaced)).foregroundStyle(.gray)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
    }

    private var recordControls: some View {
        VStack(spacing: 12) {
            HStack(spacing: 32) {
                Button {
                    if !pendingResult.beats.isEmpty {
                        appState.showToast(L10n.saveClip + " ✓")
                    }
                } label: {
                    Image(systemName: "doc.fill")
                        .font(.title2)
                        .foregroundStyle(.gray)
                        .frame(width: 56, height: 56)
                        .background(AppTheme.card)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(AppTheme.border))
                }

                Button { toggleRecord() } label: {
                    ZStack {
                        Circle()
                            .fill((appState.motion.isRecording ? Color.red : AppTheme.fuchsia).opacity(0.3))
                            .frame(width: 96, height: 96)
                            .blur(radius: 8)
                        Circle()
                            .stroke(appState.motion.isRecording ? Color.red.opacity(0.8) : AppTheme.cyan.opacity(0.6), lineWidth: 2)
                            .frame(width: 96, height: 96)
                        Circle()
                            .fill(
                                appState.motion.isRecording
                                    ? LinearGradient(colors: [.red, .red.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    : LinearGradient(colors: [AppTheme.fuchsia, AppTheme.fuchsia.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .frame(width: 80, height: 80)
                            .shadow(color: (appState.motion.isRecording ? Color.red : AppTheme.fuchsia).opacity(0.7), radius: 15)
                        if appState.motion.isRecording {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(.white)
                                .frame(width: 28, height: 28)
                        } else {
                            Circle()
                                .fill(.white)
                                .frame(width: 28, height: 28)
                        }
                    }
                }

                Button { loopMode.toggle() } label: {
                    Image(systemName: "repeat")
                        .font(.title2)
                        .foregroundStyle(loopMode ? AppTheme.cyan : .gray)
                        .frame(width: 56, height: 56)
                        .background(AppTheme.card)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(loopMode ? AppTheme.cyan.opacity(0.4) : AppTheme.border))
                }
            }
            Text("HOLD OR TAP · \(L10n.quantizeOn)")
                .font(.caption2.monospaced())
                .foregroundStyle(.gray)
        }
        .padding(.top, 32)
    }

    private var saveSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L10n.clipTitle, text: $clipTitle)
                    TextField(L10n.sourceTag, text: $sourceTag)
                }
                Section {
                    LabeledContent(L10n.bpm, value: String(format: "%.0f", pendingResult.bpm))
                    LabeledContent("Beats", value: "\(pendingResult.beats.count)")
                }
            }
            .navigationTitle(L10n.saveClip)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel) { showSaveSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.save) {
                        let clip = RhythmClip(
                            title: clipTitle,
                            sourceTag: sourceTag,
                            bpm: pendingResult.bpm,
                            soundPack: selectedPack,
                            duration: max(pendingResult.duration, 1),
                            beatTimestamps: pendingResult.beats,
                            tags: [selectedPack.rawValue.uppercased()]
                        )
                        appState.saveClip(clip)
                        showSaveSheet = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func wireBeatHandler() {
        appState.motion.onBeatDetected = { _ in
            appState.drumEngine.play(pack: selectedPack)
        }
    }

    private func toggleRecord() {
        if appState.motion.isRecording {
            pendingResult = appState.motion.stopRecording()
            if pendingResult.beats.isEmpty {
                let interval = 60.0 / max(appState.motion.currentBPM, 120)
                var beats: [TimeInterval] = []
                var t = 0.1
                while t < max(pendingResult.duration, 2) {
                    beats.append(t)
                    t += interval
                }
                pendingResult.beats = beats
            }
            clipTitle = "\(sourceTag.isEmpty ? "Rhythm" : sourceTag) \(Date().formatted(date: .abbreviated, time: .shortened))"
            sourceTag = sourceTag.isEmpty ? L10n.captureTitle : sourceTag
            showSaveSheet = true
        } else {
            appState.motion.startRecording()
        }
    }

    private func formatTime(_ t: TimeInterval) -> String {
        let h = Int(t) / 3600
        let m = (Int(t) % 3600) / 60
        let s = Int(t) % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }
}
