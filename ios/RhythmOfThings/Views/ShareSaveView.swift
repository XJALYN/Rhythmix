import SwiftUI

struct ShareSaveView: View {
    @EnvironmentObject private var appState: AppState
    @State private var exportMixID: UUID?
    @State private var trackTitle = "Morning Coffee Percussion"
    @State private var artistName = L10n.appName
    @State private var selectedFormat: ExportFormat = .wav
    @State private var isExporting = false
    @State private var exportedURL: URL?
    @State private var showShareSheet = false
    @State private var showSuccess = false
    @State private var errorMessage: String?
    @State private var isPreviewPlaying = false
    @State private var previewProgress: Double = 0

    private var exportMix: RhythmMix? {
        guard let id = exportMixID else { return appState.selectedMix }
        return appState.mixes.first { $0.id == id }
    }

    private var exportTracks: [MixTrack] {
        guard let mix = exportMix else { return [] }
        return appState.tracks(for: mix)
    }

    private var combinedBeats: [TimeInterval] {
        var beats: [TimeInterval] = []
        for track in exportTracks where !track.isMuted {
            guard let clip = appState.clips.first(where: { $0.id == track.clipID }) else { continue }
            beats.append(contentsOf: clip.beatTimestamps.map { $0 + track.startOffset })
        }
        return beats.sorted()
    }

    private var mixDuration: TimeInterval {
        max(combinedBeats.last ?? 0, 16) + 1
    }

    var body: some View {
        ZStack {
            GlowBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    exportHeader
                    mixSelectionSection
                    previewCard
                    metadataSection
                    formatSection
                    shareRow
                    exportButton
                }
                .padding(.bottom, 100)
            }
        }
        .onAppear {
            if exportMixID == nil {
                exportMixID = appState.selectedMixID ?? appState.mixes.first?.id
            }
            if let mix = exportMix {
                trackTitle = mix.name
            }
        }
        .onChange(of: exportMixID) { _, _ in
            if let mix = exportMix {
                trackTitle = mix.name
            }
            stopPreview()
        }
        .alert(L10n.exportSuccess, isPresented: $showSuccess) {
            Button(L10n.share) { showShareSheet = true }
            Button("OK", role: .cancel) {}
        }
        .alert("Error", isPresented: .init(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = exportedURL {
                ShareSheet(items: [url])
            }
        }
    }

    private var exportHeader: some View {
        HStack {
            IconNavButton(icon: "chevron.left") { appState.selectedTab = .mixer }
            Spacer()
            GradientTitle(subtitle: L10n.exportSubtitle, title: L10n.exportTitle, centered: true)
            Spacer()
            IconNavButton(icon: "square.grid.2x2") { appState.selectedTab = .library }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }

    private var mixSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.selectMix.uppercased())
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .tracking(2)
                .foregroundStyle(AppTheme.cyan)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(appState.mixes) { mix in
                        let selected = exportMixID == mix.id
                        Button { exportMixID = mix.id } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(mix.name)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                                Text(String(format: L10n.tracks, mix.tracks.count))
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(selected ? .black.opacity(0.6) : .gray)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(selected ? AnyShapeStyle(AppTheme.gradient) : AnyShapeStyle(AppTheme.card))
                            .foregroundStyle(selected ? .black : .gray.opacity(0.9))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? Color.clear : AppTheme.border))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.previewStereo.uppercased())
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .tracking(2)
                        .foregroundStyle(AppTheme.cyan)
                    Text(exportMix?.name ?? "—")
                        .font(.subheadline)
                        .foregroundStyle(.gray.opacity(0.9))
                }
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(AppTheme.fuchsia).frame(width: 8, height: 8)
                    Text(formatDuration(mixDuration))
                        .font(.caption.monospaced())
                        .foregroundStyle(.gray)
                }
            }

            if exportTracks.isEmpty {
                Text(L10n.addTrack)
                    .font(.subheadline)
                    .foregroundStyle(.gray)
                    .frame(maxWidth: .infinity, minHeight: 96)
            } else {
                StereoWaveformView(
                    beats: combinedBeats,
                    duration: mixDuration,
                    progress: isPreviewPlaying ? previewProgress : 0
                )
                .frame(height: 96)

                HStack {
                    Text(formatDuration(mixDuration * previewProgress))
                    Spacer()
                    Text("-\(formatDuration(mixDuration * (1 - previewProgress)))")
                }
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.gray)

                HStack(spacing: 24) {
                    previewControl(icon: "backward.end.fill") { previewProgress = 0 }
                    Button { togglePreview() } label: {
                        Image(systemName: isPreviewPlaying ? "pause.fill" : "play.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.background)
                            .frame(width: 64, height: 64)
                            .background(AppTheme.gradient)
                            .clipShape(Circle())
                            .shadow(color: AppTheme.fuchsia.opacity(0.5), radius: 20)
                    }
                    previewControl(icon: "forward.end.fill") { previewProgress = 1 }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(20)
        .background(
            LinearGradient(colors: [Color.white.opacity(0.04), Color.white.opacity(0.01)], startPoint: .top, endPoint: .bottom)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppTheme.border))
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.trackDetails.uppercased())
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .tracking(2)
                .foregroundStyle(AppTheme.cyan)
            metadataField(label: L10n.trackTitle, text: $trackTitle)
            HStack(spacing: 12) {
                metadataField(label: L10n.artist, text: $artistName)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.bpm.uppercased())
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.gray)
                    Text(String(format: "%.0f", averageBPM))
                        .font(.subheadline.monospaced())
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.white.opacity(0.04))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }

    private var formatSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.exportFormat.uppercased())
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(AppTheme.cyan)
                Spacer()
                Text("1 of 3")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.gray)
            }
            HStack(spacing: 10) {
                ForEach(ExportFormat.allCases) { format in
                    Button { selectedFormat = format } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: format.icon)
                                .font(.body)
                                .foregroundStyle(selectedFormat == format ? AppTheme.fuchsia : .gray)
                            Text(format.localizedName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(selectedFormat == format ? .white : .gray)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(
                            selectedFormat == format
                                ? LinearGradient(colors: [AppTheme.fuchsia.opacity(0.15), AppTheme.cyan.opacity(0.05)], startPoint: .top, endPoint: .bottom)
                                : LinearGradient(colors: [Color.white.opacity(0.03), Color.white.opacity(0.02)], startPoint: .top, endPoint: .bottom)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(selectedFormat == format ? AppTheme.fuchsia.opacity(0.6) : AppTheme.border)
                        )
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }

    private var shareRow: some View {
        HStack(spacing: 20) {
            shareButton(icon: "camera.fill", color: .pink)
            shareButton(icon: "music.note", color: AppTheme.cyan)
            shareButton(icon: "message.fill", color: .green)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
    }

    private var exportButton: some View {
        Button { performExport(andShare: false) } label: {
            HStack {
                if isExporting { ProgressView().tint(.black) }
                Text(L10n.exportButton)
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(AppTheme.gradient)
            .foregroundStyle(.black)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: AppTheme.fuchsia.opacity(0.3), radius: 12)
        }
        .disabled(exportTracks.isEmpty || isExporting)
        .padding(.horizontal, 20)
        .padding(.top, 24)
    }

    private var averageBPM: Double {
        let bpms = exportTracks.compactMap { t in appState.clips.first(where: { $0.id == t.clipID })?.bpm }
        guard !bpms.isEmpty else { return 120 }
        return bpms.reduce(0, +) / Double(bpms.count)
    }

    private func metadataField(label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased())
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.gray)
            TextField(label, text: text)
                .padding(12)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
        }
    }

    private func previewControl(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .foregroundStyle(.gray)
                .frame(width: 44, height: 44)
                .background(AppTheme.card)
                .clipShape(Circle())
                .overlay(Circle().stroke(AppTheme.border))
        }
    }

    private func shareButton(icon: String, color: Color) -> some View {
        Button { performExport(andShare: true) } label: {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 52, height: 52)
                .background(color.opacity(0.15))
                .clipShape(Circle())
        }
        .disabled(exportTracks.isEmpty)
    }

    private func stopPreview() {
        appState.mixer.stop()
        isPreviewPlaying = false
        previewProgress = 0
    }

    private func togglePreview() {
        if isPreviewPlaying {
            stopPreview()
        } else {
            appState.mixer.configure(clips: appState.clips, tracks: exportTracks)
            appState.mixer.play()
            isPreviewPlaying = true
            animatePreview()
        }
    }

    private func animatePreview() {
        Task {
            let steps = 60
            let stepDuration = mixDuration / Double(steps)
            for i in 0...steps {
                guard isPreviewPlaying else { return }
                previewProgress = Double(i) / Double(steps)
                try? await Task.sleep(nanoseconds: UInt64(stepDuration * 1_000_000_000))
            }
            stopPreview()
        }
    }

    private func performExport(andShare: Bool) {
        isExporting = true
        Task {
            do {
                let url = try appState.export.exportMix(
                    clips: appState.clips,
                    tracks: exportTracks,
                    title: trackTitle,
                    format: selectedFormat,
                    duration: mixDuration
                )
                await MainActor.run {
                    exportedURL = url
                    isExporting = false
                    if andShare { showShareSheet = true }
                    else { showSuccess = true }
                }
            } catch {
                await MainActor.run {
                    isExporting = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func formatDuration(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%02d:%02d", m, s)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

extension ExportFormat {
    var icon: String {
        switch self {
        case .wav: return "waveform"
        case .mp3: return "music.note"
        case .video: return "video.fill"
        }
    }
}
