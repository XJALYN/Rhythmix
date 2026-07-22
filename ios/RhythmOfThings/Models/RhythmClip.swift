import Foundation

struct RhythmClip: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var title: String
    var sourceTag: String
    var bpm: Double
    var soundPack: SoundPack
    var createdAt: Date
    var duration: TimeInterval
    var beatTimestamps: [TimeInterval]
    var tags: [String]

    init(
        id: UUID = UUID(),
        title: String,
        sourceTag: String,
        bpm: Double,
        soundPack: SoundPack,
        createdAt: Date = Date(),
        duration: TimeInterval,
        beatTimestamps: [TimeInterval],
        tags: [String] = []
    ) {
        self.id = id
        self.title = title
        self.sourceTag = sourceTag
        self.bpm = bpm
        self.soundPack = soundPack
        self.createdAt = createdAt
        self.duration = duration
        self.beatTimestamps = beatTimestamps
        self.tags = tags
    }

    var formattedBPM: String { String(format: "%.0f", bpm) }
    var formattedDuration: String {
        let m = Int(duration) / 60
        let s = Int(duration) % 60
        return String(format: "%d:%02d", m, s)
    }
}

struct RhythmMix: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var tracks: [MixTrack]
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        tracks: [MixTrack] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.tracks = tracks
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

struct MixTrack: Identifiable, Codable, Equatable {
    var id: UUID
    var clipID: UUID
    var name: String
    var colorIndex: Int
    var volume: Double
    var pan: Double
    var isMuted: Bool
    var startOffset: TimeInterval

    init(
        id: UUID = UUID(),
        clipID: UUID,
        name: String,
        colorIndex: Int = 0,
        volume: Double = 0.8,
        pan: Double = 0,
        isMuted: Bool = false,
        startOffset: TimeInterval = 0
    ) {
        self.id = id
        self.clipID = clipID
        self.name = name
        self.colorIndex = colorIndex
        self.volume = volume
        self.pan = pan
        self.isMuted = isMuted
        self.startOffset = startOffset
    }
}

enum SoundPack: String, Codable, CaseIterable, Identifiable {
    case kick, snare, hihat, synth

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .kick: return L10n.soundKick
        case .snare: return L10n.soundSnare
        case .hihat: return L10n.soundHihat
        case .synth: return L10n.soundSynth
        }
    }
}

enum ExportFormat: String, CaseIterable, Identifiable {
    case wav, mp3, video

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .wav: return "WAV"
        case .mp3: return "MP3"
        case .video: return L10n.formatVideo
        }
    }
}
