import AVFoundation
import Foundation

@MainActor
final class AudioMixerService: ObservableObject {
    @Published var isPlaying = false
    @Published var isLooping = false
    @Published var playbackPosition: TimeInterval = 0
    @Published var previewingClipID: UUID?

    private let drumEngine: DrumSoundEngine
    private var clips: [RhythmClip] = []
    private var tracks: [MixTrack] = []
    private var totalDuration: TimeInterval = 16

    init(drumEngine: DrumSoundEngine) {
        self.drumEngine = drumEngine
    }

    func configure(clips: [RhythmClip], tracks: [MixTrack], barDuration: TimeInterval = 4) {
        self.clips = clips
        self.tracks = tracks
        totalDuration = barDuration * 4
    }

    func play() {
        guard !tracks.isEmpty else { return }
        stop()
        isPlaying = true
        previewingClipID = nil

        var scheduled: [ScheduledBeat] = []
        for track in tracks where !track.isMuted {
            guard let clip = clips.first(where: { $0.id == track.clipID }) else { continue }
            let vol = Float(track.volume)
            for beat in clip.beatTimestamps {
                let t = beat + track.startOffset
                if t <= totalDuration {
                    scheduled.append(ScheduledBeat(time: t, pack: clip.soundPack, volume: vol))
                }
            }
        }

        drumEngine.playScheduled(
            beats: scheduled,
            duration: totalDuration,
            loop: isLooping,
            onPosition: { [weak self] pos in
                Task { @MainActor in self?.playbackPosition = pos }
            },
            onComplete: { [weak self] in
                Task { @MainActor in
                    guard let self else { return }
                    if !self.isLooping {
                        self.isPlaying = false
                        self.playbackPosition = 0
                    }
                }
            }
        )
    }

    func stop() {
        drumEngine.stop()
        isPlaying = false
        playbackPosition = 0
        previewingClipID = nil
    }

    func togglePlay() {
        if isPlaying { stop() } else { play() }
    }

    func previewClip(_ clip: RhythmClip) {
        stop()
        previewingClipID = clip.id
        drumEngine.playSequence(beats: clip.beatTimestamps, pack: clip.soundPack) { [weak self] in
            Task { @MainActor in self?.previewingClipID = nil }
        }
    }
}
