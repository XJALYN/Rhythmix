import SwiftUI

struct LifeMixerView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showAddTrack = false
    @State private var isLooping = false
    @State private var showNewMixSheet = false
    @State private var mixToRename: RhythmMix?
    @State private var renameMixName = ""
    @State private var newMixName = ""

    private var averageBPM: Double {
        let bpms = appState.mixTracks.compactMap { t in
            appState.clips.first(where: { $0.id == t.clipID })?.bpm
        }
        guard !bpms.isEmpty else { return 120 }
        return bpms.reduce(0, +) / Double(bpms.count)
    }

    var body: some View {
        ZStack {
            GlowBackground(style: 1)
            VStack(spacing: 0) {
                mixerHeader
                mixSelector
                sessionInfoCard
                timelineRuler
                trackList
                transportBar
            }
            .padding(.bottom, 90)
        }
        .sheet(isPresented: $showAddTrack) {
            AddTrackSheet(clips: appState.clips) { clip in
                let track = MixTrack(
                    clipID: clip.id,
                    name: clip.title,
                    colorIndex: appState.mixTracks.count % AppTheme.trackColors.count
                )
                appState.mixTracks.append(track)
                appState.persistMixTracks()
                appState.showToast(L10n.addTrack + " ✓")
            }
        }
        .sheet(isPresented: $showNewMixSheet) {
            RenameMixSheet(title: $newMixName, navigationTitle: L10n.newMix) {
                appState.createMix(name: newMixName)
                showNewMixSheet = false
            }
        }
        .sheet(item: $mixToRename) { mix in
            RenameMixSheet(title: $renameMixName, navigationTitle: L10n.rename) {
                appState.renameMix(mix, to: renameMixName)
                mixToRename = nil
            }
        }
        .onChange(of: isLooping) { _, v in appState.mixer.isLooping = v }
    }

    private var mixerHeader: some View {
        HStack {
            IconNavButton(icon: "chevron.left") { appState.selectedTab = .library }
            Spacer()
            VStack(spacing: 2) {
                Text(appState.selectedMix?.name ?? L10n.mixerTitle)
                    .font(.headline.bold())
                    .lineLimit(1)
                Text(String(format: L10n.tracks, appState.mixTracks.count) + " · " + String(format: L10n.bars, 16))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.gray)
            }
            Spacer()
            Button { appState.selectedTab = .export } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.body)
                    .foregroundStyle(AppTheme.cyan)
                    .frame(width: 36, height: 36)
                    .background(LinearGradient(colors: [AppTheme.cyan.opacity(0.2), AppTheme.fuchsia.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.border))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private var mixSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(appState.mixes) { mix in
                    mixChip(mix)
                }
                Button {
                    newMixName = ""
                    showNewMixSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.cyan)
                        .frame(width: 32, height: 32)
                        .background(AppTheme.card)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppTheme.border))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }

    private func mixChip(_ mix: RhythmMix) -> some View {
        let selected = appState.selectedMixID == mix.id
        return Button { appState.selectMix(mix.id) } label: {
            HStack(spacing: 4) {
                Text(mix.name)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Text("\(mix.tracks.count)")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(selected ? .black.opacity(0.6) : .gray)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(selected ? AnyShapeStyle(AppTheme.gradient) : AnyShapeStyle(AppTheme.card))
            .foregroundStyle(selected ? .black : .gray.opacity(0.9))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(selected ? Color.clear : AppTheme.border))
        }
        .contextMenu {
            Button(L10n.rename) {
                renameMixName = mix.name
                mixToRename = mix
            }
            Button(L10n.delete, role: .destructive) {
                appState.deleteMix(mix)
            }
        }
    }

    private var sessionInfoCard: some View {
        HStack {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.06), lineWidth: 3)
                    .frame(width: 48, height: 48)
                Circle()
                    .trim(from: 0, to: 0.75)
                    .stroke(AppTheme.gradient, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 48, height: 48)
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(String(format: "%.0f", averageBPM))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(AppTheme.gradient)
                    Text("BPM")
                        .font(.system(size: 7, design: .monospaced))
                        .foregroundStyle(.gray)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Circle().fill(AppTheme.cyan).frame(width: 6, height: 6)
                    Text(L10n.synced)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(AppTheme.cyan)
                }
                Text("Key: Am · 4/4")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.gray)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(formatPlaybackTime(appState.mixer.playbackPosition))
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                Text("Bar \(min(16, Int(appState.mixer.playbackPosition / 4) + 1)) / 16")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.gray)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.06)))
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private var timelineRuler: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: 52)
            HStack {
                ForEach(1...8, id: \.self) { bar in
                    Text("\(bar)")
                        .font(.system(size: 8, design: .monospaced))
                        .foregroundStyle(bar <= 4 ? AppTheme.cyan.opacity(0.6) : .gray.opacity(0.5))
                        .frame(maxWidth: .infinity)
                }
                Text("…")
                    .font(.system(size: 8, design: .monospaced))
                    .foregroundStyle(.gray.opacity(0.4))
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
    }

    private var trackList: some View {
        Group {
            if appState.mixTracks.isEmpty {
                ScrollView {
                    VStack(spacing: 16) {
                        Spacer(minLength: 60)
                        Image(systemName: "slider.vertical.3")
                            .font(.system(size: 40))
                            .foregroundStyle(.gray)
                        Text(L10n.addTrack)
                            .foregroundStyle(.gray)
                        Button(L10n.selectClip) { showAddTrack = true }
                            .buttonStyle(.borderedProminent)
                            .tint(AppTheme.cyan)
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                List {
                    ForEach(appState.mixTracks.indices, id: \.self) { index in
                        MixerTrackRow(
                            track: appState.mixTrackBinding(at: index),
                            clip: appState.clips.first { $0.id == appState.mixTracks[index].clipID },
                            playheadProgress: appState.mixer.playbackPosition / 16.0,
                            onDelete: { appState.deleteMixTrack(at: index) }
                        )
                        .listRowInsets(EdgeInsets(top: 3, leading: 20, bottom: 3, trailing: 20))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                appState.deleteMixTrack(at: index)
                            } label: {
                                Label(L10n.delete, systemImage: "trash")
                            }
                        }
                    }

                    Button { showAddTrack = true } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text(L10n.addTrack)
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.cyan)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
    }

    private var transportBar: some View {
        HStack(spacing: 28) {
            Button { isLooping.toggle() } label: {
                Image(systemName: "repeat")
                    .font(.title2)
                    .foregroundStyle(isLooping ? AppTheme.cyan : .gray)
            }
            Button {
                appState.mixer.configure(clips: appState.clips, tracks: appState.mixTracks)
                appState.mixer.isLooping = isLooping
                appState.mixer.togglePlay()
            } label: {
                Image(systemName: appState.mixer.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title)
                    .foregroundStyle(.black)
                    .frame(width: 64, height: 64)
                    .background(AppTheme.gradient)
                    .clipShape(Circle())
                    .shadow(color: AppTheme.fuchsia.opacity(0.4), radius: 12)
            }
            Button { showAddTrack = true } label: {
                Image(systemName: "plus")
                    .font(.title2)
                    .foregroundStyle(.gray)
            }
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
    }

    private func formatPlaybackTime(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        let s = Int(t) % 60
        let f = Int((t.truncatingRemainder(dividingBy: 1)) * 10)
        return String(format: "%02d:%02d:%01d", m, s, f)
    }
}

struct MixerTrackRow: View {
    @Binding var track: MixTrack
    let clip: RhythmClip?
    let playheadProgress: Double
    let onDelete: () -> Void
    @State private var expanded = false

    private var color: Color {
        AppTheme.trackColors[track.colorIndex % AppTheme.trackColors.count]
    }

    var body: some View {
        VStack(spacing: 0) {
        HStack(spacing: 0) {
            VStack(spacing: 2) {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(color)
                Text(String(track.name.prefix(6)))
                    .font(.system(size: 7, design: .monospaced))
                    .foregroundStyle(color.opacity(0.8))
                    .lineLimit(1)
            }
            .frame(width: 52)
            .frame(maxHeight: .infinity)
            .background(color.opacity(0.1))
            .overlay(Rectangle().frame(width: 1).foregroundStyle(Color.white.opacity(0.06)), alignment: .trailing)

            VStack(spacing: 2) {
                muteButton("S", active: false) {}
                muteButton("M", active: track.isMuted) { track.isMuted.toggle() }
            }
            .padding(.horizontal, 4)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    if let clip {
                        clipBlock(in: geo, clip: clip, offset: 0.02, width: 0.3)
                        clipBlock(in: geo, clip: clip, offset: 0.4, width: 0.22)
                    }
                    Rectangle()
                        .fill(color.opacity(0.5))
                        .frame(width: geo.size.width * CGFloat(track.volume) * 0.15, height: 4)
                        .clipShape(Capsule())
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, 8)
                }
            }
            .frame(height: 56)

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundStyle(.red.opacity(0.8))
                    .frame(width: 32, height: 32)
            }
            .padding(.trailing, 4)
        }
        .frame(height: 56)
        .background(Color.white.opacity(0.02))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.06)))
        .overlay(alignment: .leading) {
            GeometryReader { geo in
                Rectangle()
                    .fill(AppTheme.cyan)
                    .frame(width: 2)
                    .shadow(color: AppTheme.cyan.opacity(0.6), radius: 3)
                    .offset(x: geo.size.width * playheadProgress)
            }
        }
        .onTapGesture { expanded.toggle() }
        .contextMenu {
            Button(L10n.delete, role: .destructive, action: onDelete)
        }

        if expanded {
            HStack(spacing: 12) {
                Image(systemName: "speaker.fill")
                    .font(.caption2)
                    .foregroundStyle(.gray)
                Slider(value: $track.volume, in: 0...1)
                    .tint(color)
                Text("\(Int(track.volume * 100))%")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.gray)
                    .frame(width: 36)
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.red.opacity(0.8))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(color.opacity(0.05))
        }
        }
    }

    private func clipBlock(in geo: GeometryProxy, clip: RhythmClip, offset: CGFloat, width: CGFloat) -> some View {
        let heights: [CGFloat] = [0.3, 0.6, 0.45, 0.8, 0.5, 0.7, 0.4, 0.65, 0.35, 0.55, 0.75, 0.45]
        return RoundedRectangle(cornerRadius: 6)
            .fill(color.opacity(0.15))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(color.opacity(0.3)))
            .overlay(
                HStack(spacing: 2) {
                    ForEach(0..<12, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 1)
                            .fill(color.opacity(0.6))
                            .frame(width: 2, height: heights[i % heights.count] * 30)
                    }
                }
                .padding(.horizontal, 4)
            )
            .frame(width: geo.size.width * width, height: geo.size.height * 0.7)
            .offset(x: geo.size.width * offset, y: geo.size.height * 0.15)
    }

    private func muteButton(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 6, weight: .bold))
                .foregroundStyle(active ? color : .gray)
                .frame(width: 16, height: 12)
                .background(active ? color.opacity(0.3) : Color.white.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 2))
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(active ? color.opacity(0.4) : Color.white.opacity(0.1)))
        }
    }
}

struct RenameMixSheet: View {
    @Binding var title: String
    let navigationTitle: String
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                TextField(L10n.mixName, text: $title)
            }
            .navigationTitle(navigationTitle)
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

struct AddTrackSheet: View {
    let clips: [RhythmClip]
    let onSelect: (RhythmClip) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(clips) { clip in
                Button {
                    onSelect(clip)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(clip.title).font(.subheadline.weight(.medium))
                            Text("\(clip.formattedBPM) BPM · \(clip.sourceTag)")
                                .font(.caption).foregroundStyle(.gray)
                        }
                        Spacer()
                        Image(systemName: "plus.circle.fill").foregroundStyle(AppTheme.cyan)
                    }
                }
            }
            .navigationTitle(L10n.selectClip)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel) { dismiss() }
                }
            }
        }
    }
}
