import SwiftUI

struct RhythmCollectionView: View {
    @EnvironmentObject private var appState: AppState
    @State private var searchText = ""
    @State private var bpmFilter: BPMFilter = .all
    @State private var soundFilter: SoundPack?
    @State private var showSettings = false
    @State private var clipToRename: RhythmClip?
    @State private var renameTitle = ""

    private var filteredClips: [RhythmClip] {
        appState.clips.filter { clip in
            let q = searchText.lowercased()
            let matchSearch = searchText.isEmpty
                || clip.title.lowercased().contains(q)
                || clip.sourceTag.lowercased().contains(q)
                || clip.tags.contains { $0.lowercased().contains(q) }
            let matchBPM = bpmFilter.matches(bpm: clip.bpm)
            let matchSound = soundFilter == nil || clip.soundPack == soundFilter
            return matchSearch && matchBPM && matchSound
        }
    }

    var body: some View {
        ZStack {
            GlowBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    StatusBarStrip(sensorLabel: "GYRO · 98%")
                    libraryHeader
                    searchBar
                    filterChips
                    sectionHeader
                    clipList
                }
                .padding(.bottom, 100)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(appState)
        }
        .sheet(item: $clipToRename) { clip in
            RenameClipSheet(title: $renameTitle) {
                appState.renameClip(clip, to: renameTitle)
                clipToRename = nil
            }
        }
    }

    private var libraryHeader: some View {
        HStack(alignment: .top) {
            GradientTitle(subtitle: L10n.librarySubtitle, title: L10n.libraryTitle)
            Spacer()
            HStack(spacing: 8) {
                Text(String(format: L10n.clipsCount, filteredClips.count))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(AppTheme.cyan)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.card)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(AppTheme.border))
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape.fill")
                        .foregroundStyle(.gray)
                        .frame(width: 40, height: 40)
                        .background(AppTheme.card)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(AppTheme.border))
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 4)
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.gray)
            TextField(L10n.searchPlaceholder, text: $searchText)
                .foregroundStyle(.white)
            Button {} label: {
                Image(systemName: "line.3.horizontal.decrease")
                    .foregroundStyle(AppTheme.cyan)
                    .frame(width: 32, height: 32)
                    .background(LinearGradient(colors: [AppTheme.cyan.opacity(0.2), AppTheme.fuchsia.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(AppTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .padding(.horizontal, 24)
        .padding(.top, 12)
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(BPMFilter.allCases) { f in
                    chip(title: f.label, selected: bpmFilter == f) { bpmFilter = f }
                }
                ForEach(SoundPack.allCases) { pack in
                    chip(title: pack.localizedName, selected: soundFilter == pack) {
                        soundFilter = soundFilter == pack ? nil : pack
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
    }

    private func chip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(selected ? AnyShapeStyle(AppTheme.gradient) : AnyShapeStyle(AppTheme.card))
                .foregroundStyle(selected ? .black : .gray.opacity(0.9))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(selected ? Color.clear : AppTheme.border))
        }
    }

    private var sectionHeader: some View {
        HStack {
            RoundedRectangle(cornerRadius: 2)
                .fill(AppTheme.gradient)
                .frame(width: 4, height: 16)
            Text(L10n.recentCaptures)
                .font(.subheadline.weight(.semibold))
            Text("· \(filteredClips.count)")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.gray)
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    private var clipList: some View {
        LazyVStack(spacing: 12) {
            if filteredClips.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "waveform.badge.plus")
                        .font(.system(size: 40))
                        .foregroundStyle(.gray)
                    Text(L10n.noClips)
                        .foregroundStyle(.gray)
                    Button(L10n.tabCapture) { appState.selectedTab = .capture }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.cyan)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else {
                ForEach(filteredClips) { clip in
                    LibraryClipCard(
                        clip: clip,
                        isPlaying: appState.mixer.previewingClipID == clip.id,
                        onPlay: { togglePlay(clip) },
                        onAdd: { addToMixer(clip: clip) },
                        onRename: {
                            renameTitle = clip.title
                            clipToRename = clip
                        },
                        onDelete: { appState.deleteClip(clip) }
                    )
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            appState.deleteClip(clip)
                        } label: {
                            Label(L10n.delete, systemImage: "trash")
                        }
                        Button {
                            renameTitle = clip.title
                            clipToRename = clip
                        } label: {
                            Label(L10n.rename, systemImage: "pencil")
                        }
                        .tint(AppTheme.cyan)
                    }
                }
            }
        }
        .padding(.horizontal, 24)
    }

    private func togglePlay(_ clip: RhythmClip) {
        if appState.mixer.previewingClipID == clip.id {
            appState.mixer.stop()
        } else {
            appState.mixer.previewClip(clip)
        }
    }

    private func addToMixer(clip: RhythmClip) {
        let track = MixTrack(
            clipID: clip.id,
            name: clip.title,
            colorIndex: appState.mixTracks.count % AppTheme.trackColors.count
        )
        appState.mixTracks.append(track)
        appState.persistMixTracks()
        appState.showToast(L10n.addToMixer + " ✓")
        appState.selectedTab = .mixer
    }
}

struct LibraryClipCard: View {
    let clip: RhythmClip
    let isPlaying: Bool
    let onPlay: () -> Void
    let onAdd: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 0.04, green: 0.04, blue: 0.04))
                    .frame(width: 64, height: 64)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
                MiniWaveform(beats: clip.beatTimestamps, duration: clip.duration)
                    .frame(width: 52, height: 32)
                Text(clip.formattedDuration)
                    .font(.system(size: 8, design: .monospaced))
                    .foregroundStyle(AppTheme.cyan)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(4)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(clip.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(clip.sourceTag)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(AppTheme.fuchsia.opacity(0.9))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppTheme.fuchsia.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(AppTheme.fuchsia.opacity(0.2)))
                    Text("· \(clip.formattedBPM) BPM")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(.gray)
                }
                HStack(spacing: 4) {
                    ForEach(clip.tags.prefix(2), id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(AppTheme.cyan)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(AppTheme.cyan.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                    Spacer()
                    Text(relativeDate(clip.createdAt))
                        .font(.system(size: 9))
                        .foregroundStyle(.gray)
                }
            }

            VStack(spacing: 8) {
                Button(action: onPlay) {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.body)
                        .foregroundStyle(.black)
                        .frame(width: 48, height: 48)
                        .background(isPlaying ? AnyShapeStyle(.white.opacity(0.2)) : AnyShapeStyle(LinearGradient(colors: [AppTheme.cyan, AppTheme.cyan.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                        .clipShape(Circle())
                        .shadow(color: AppTheme.cyan.opacity(0.3), radius: 6)
                }
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.fuchsia)
                }
            }
        }
        .padding(14)
        .background(
            LinearGradient(colors: [Color.white.opacity(0.07), Color.white.opacity(0.02)], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .contextMenu {
            Button(L10n.addToMixer, action: onAdd)
            Button(L10n.rename, action: onRename)
            Button(L10n.delete, role: .destructive, action: onDelete)
        }
    }

    private func relativeDate(_ date: Date) -> String {
        let days = Calendar.current.dateComponents([.day], from: date, to: Date()).day ?? 0
        if days == 0 { return "Today" }
        if days == 1 { return "Yesterday" }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}

struct RenameClipSheet: View {
    @Binding var title: String
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                TextField(L10n.clipTitle, text: $title)
            }
            .navigationTitle(L10n.rename)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.save) {
                        onSave()
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct MiniWaveform: View {
    let beats: [TimeInterval]
    let duration: TimeInterval

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Path { path in
                    let steps = 30
                    for i in 0..<steps {
                        let x = CGFloat(i) / CGFloat(steps) * geo.size.width
                        let y = geo.size.height / 2 + sin(Double(i) * 0.8) * geo.size.height * 0.35
                        if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                        else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                .stroke(AppTheme.gradient, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))

                ForEach(beats.indices, id: \.self) { i in
                    let x = duration > 0 ? beats[i] / duration * geo.size.width : 0
                    RoundedRectangle(cornerRadius: 1)
                        .fill(AppTheme.cyan.opacity(0.6))
                        .frame(width: 2, height: geo.size.height * 0.6)
                        .offset(x: x)
                }
            }
        }
    }
}
