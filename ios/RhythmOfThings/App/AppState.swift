import SwiftUI
import Combine

@MainActor
final class AppState: ObservableObject {
    let storage = RhythmStorageService()
    let motion = MotionCaptureService()
    let drumEngine = DrumSoundEngine()
    lazy var mixer: AudioMixerService = AudioMixerService(drumEngine: drumEngine)
    let export = ExportService()
    let languageManager = LanguageManager()

    private var cancellables = Set<AnyCancellable>()

    @Published var selectedTab: AppTab = .capture
    @Published var clips: [RhythmClip] = []
    @Published var mixes: [RhythmMix] = []
    @Published var selectedMixID: UUID?
    @Published var mixTracks: [MixTrack] = []
    @Published var toastMessage: String?

    var selectedMix: RhythmMix? {
        mixes.first { $0.id == selectedMixID }
    }

    init() {
        clips = storage.loadClips()
        mixes = storage.loadMixes()
        if mixes.isEmpty, clips.count >= 2 {
            let defaultMix = RhythmMix(
                name: L10n.defaultMixName,
                tracks: [
                    MixTrack(clipID: clips[0].id, name: clips[0].title, colorIndex: 0, volume: 0.75),
                    MixTrack(clipID: clips[1].id, name: clips[1].title, colorIndex: 1, volume: 0.8),
                ]
            )
            mixes = [defaultMix]
            storage.saveMixes(mixes)
        }
        selectedMixID = mixes.first?.id
        mixTracks = mixes.first?.tracks ?? []

        motion.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        languageManager.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    func refreshClips() {
        clips = storage.loadClips()
    }

    func saveClip(_ clip: RhythmClip) {
        storage.saveClip(clip)
        refreshClips()
        showToast(L10n.saveClip + " ✓")
    }

    func renameClip(_ clip: RhythmClip, to title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var updated = clip
        updated.title = trimmed
        storage.saveClip(updated)
        refreshClips()
        for i in mixes.indices {
            for j in mixes[i].tracks.indices where mixes[i].tracks[j].clipID == clip.id {
                mixes[i].tracks[j].name = trimmed
            }
        }
        for i in mixTracks.indices where mixTracks[i].clipID == clip.id {
            mixTracks[i].name = trimmed
        }
        storage.saveMixes(mixes)
        showToast(L10n.rename + " ✓")
    }

    func deleteClip(_ clip: RhythmClip) {
        storage.deleteClip(clip)
        refreshClips()
        for i in mixes.indices {
            mixes[i].tracks.removeAll { $0.clipID == clip.id }
        }
        mixTracks.removeAll { $0.clipID == clip.id }
        storage.saveMixes(mixes)
    }

    func selectMix(_ id: UUID) {
        guard id != selectedMixID else { return }
        syncCurrentMixTracks()
        selectedMixID = id
        mixTracks = mixes.first(where: { $0.id == id })?.tracks ?? []
    }

    func createMix(name: String? = nil) {
        syncCurrentMixTracks()
        let mixName = name?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? name!.trimmingCharacters(in: .whitespacesAndNewlines)
            : nextMixName()
        let mix = RhythmMix(name: mixName)
        mixes.insert(mix, at: 0)
        selectedMixID = mix.id
        mixTracks = []
        storage.saveMixes(mixes)
        showToast(L10n.createMix + " ✓")
    }

    func renameMix(_ mix: RhythmMix, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let idx = mixes.firstIndex(where: { $0.id == mix.id }) else { return }
        mixes[idx].name = trimmed
        mixes[idx].updatedAt = Date()
        storage.saveMixes(mixes)
        showToast(L10n.rename + " ✓")
    }

    func deleteMix(_ mix: RhythmMix) {
        mixes.removeAll { $0.id == mix.id }
        if selectedMixID == mix.id {
            selectedMixID = mixes.first?.id
            mixTracks = mixes.first?.tracks ?? []
        }
        storage.saveMixes(mixes)
        if mixes.isEmpty {
            createMix(name: L10n.defaultMixName)
        }
    }

    func tracks(for mix: RhythmMix) -> [MixTrack] {
        mixes.first(where: { $0.id == mix.id })?.tracks ?? mix.tracks
    }

    func deleteMixTrack(at index: Int) {
        guard mixTracks.indices.contains(index) else { return }
        mixTracks.remove(at: index)
        persistMixTracks()
    }

    func persistMixTracks() {
        syncCurrentMixTracks()
    }

    private func syncCurrentMixTracks() {
        guard let idx = mixes.firstIndex(where: { $0.id == selectedMixID }) else { return }
        mixes[idx].tracks = mixTracks
        mixes[idx].updatedAt = Date()
        storage.saveMixes(mixes)
    }

    private func nextMixName() -> String {
        let existing = Set(mixes.map(\.name))
        var candidate = L10n.defaultMixName
        var counter = 2
        while existing.contains(candidate) {
            candidate = "\(L10n.defaultMixName) \(counter)"
            counter += 1
        }
        return candidate
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if toastMessage == message { toastMessage = nil }
        }
    }

    func mixTrackBinding(at index: Int) -> Binding<MixTrack> {
        Binding(
            get: { self.mixTracks[index] },
            set: { newValue in
                self.mixTracks[index] = newValue
                self.persistMixTracks()
            }
        )
    }
}

enum AppTab: Int, CaseIterable, Identifiable {
    case capture, library, mixer, export

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .capture: return L10n.tabCapture
        case .library: return L10n.tabLibrary
        case .mixer: return L10n.tabMixer
        case .export: return L10n.tabExport
        }
    }

    var icon: String {
        switch self {
        case .capture: return "circle.circle"
        case .library: return "square.grid.2x2"
        case .mixer: return "slider.vertical.3"
        case .export: return "square.and.arrow.up"
        }
    }
}

enum BPMFilter: String, CaseIterable, Identifiable {
    case all, slow, medium, fast

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return L10n.filterAll
        case .slow: return L10n.filterSlow
        case .medium: return L10n.filterMedium
        case .fast: return L10n.filterFast
        }
    }

    func matches(bpm: Double) -> Bool {
        switch self {
        case .all: return true
        case .slow: return bpm < 90
        case .medium: return bpm >= 90 && bpm < 120
        case .fast: return bpm >= 120
        }
    }
}
