import Foundation

final class RhythmStorageService {
    private let clipsKey = "saved_rhythm_clips"
    private let mixKey = "saved_mix_tracks"
    private let mixesKey = "saved_mixes"
    private let seededKey = "demo_clips_seeded"

    func loadClips() -> [RhythmClip] {
        if !UserDefaults.standard.bool(forKey: seededKey) {
            let demos = Self.demoClips()
            persistClips(demos)
            UserDefaults.standard.set(true, forKey: seededKey)
            return demos
        }
        guard let data = UserDefaults.standard.data(forKey: clipsKey),
              let clips = try? JSONDecoder().decode([RhythmClip].self, from: data),
              !clips.isEmpty else {
            let demos = Self.demoClips()
            persistClips(demos)
            return demos
        }
        return clips.sorted { $0.createdAt > $1.createdAt }
    }

    func saveClip(_ clip: RhythmClip) {
        var clips = loadClips()
        if let idx = clips.firstIndex(where: { $0.id == clip.id }) {
            clips[idx] = clip
        } else {
            clips.insert(clip, at: 0)
        }
        persistClips(clips)
    }

    func deleteClip(_ clip: RhythmClip) {
        var clips = loadClips()
        clips.removeAll { $0.id == clip.id }
        persistClips(clips)
    }

    private func persistClips(_ clips: [RhythmClip]) {
        if let data = try? JSONEncoder().encode(clips) {
            UserDefaults.standard.set(data, forKey: clipsKey)
        }
    }

    func loadMixes() -> [RhythmMix] {
        if let data = UserDefaults.standard.data(forKey: mixesKey),
           let mixes = try? JSONDecoder().decode([RhythmMix].self, from: data),
           !mixes.isEmpty {
            return mixes.sorted { $0.updatedAt > $1.updatedAt }
        }
        if let data = UserDefaults.standard.data(forKey: mixKey),
           let tracks = try? JSONDecoder().decode([MixTrack].self, from: data),
           !tracks.isEmpty {
            let migrated = RhythmMix(name: "My Mix", tracks: tracks)
            persistMixes([migrated])
            UserDefaults.standard.removeObject(forKey: mixKey)
            return [migrated]
        }
        return []
    }

    func saveMixes(_ mixes: [RhythmMix]) {
        persistMixes(mixes)
    }

    private func persistMixes(_ mixes: [RhythmMix]) {
        if let data = try? JSONEncoder().encode(mixes) {
            UserDefaults.standard.set(data, forKey: mixesKey)
        }
    }

    func exportURL(for filename: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(filename)
    }

    static func demoClips() -> [RhythmClip] {
        let now = Date()
        return [
            makeClip(
                title: "Industrial Pulse",
                source: "Washing Machine",
                bpm: 84,
                pack: .kick,
                duration: 14,
                tags: ["PERC", "LOOP"],
                daysAgo: 0,
                now: now
            ),
            makeClip(
                title: "Ceiling Fan Swirl",
                source: "Ceiling Fan",
                bpm: 62,
                pack: .hihat,
                duration: 22,
                tags: ["AMBIENT"],
                daysAgo: 0,
                now: now
            ),
            makeClip(
                title: "Train Tracks Rattle",
                source: "Subway Rail",
                bpm: 128,
                pack: .snare,
                duration: 8,
                tags: ["PERC", "METAL"],
                daysAgo: 1,
                now: now
            ),
            makeClip(
                title: "Morning Coffee Grind",
                source: "Coffee Grinder",
                bpm: 92,
                pack: .kick,
                duration: 18,
                tags: ["PERC", "KITCHEN"],
                daysAgo: 2,
                now: now
            ),
        ]
    }

    private static func makeClip(
        title: String,
        source: String,
        bpm: Double,
        pack: SoundPack,
        duration: TimeInterval,
        tags: [String],
        daysAgo: Int,
        now: Date
    ) -> RhythmClip {
        let interval = 60.0 / bpm
        var beats: [TimeInterval] = []
        var t: TimeInterval = 0.1
        while t < duration - 0.1 {
            beats.append(t)
            t += interval
        }
        return RhythmClip(
            title: title,
            sourceTag: source,
            bpm: bpm,
            soundPack: pack,
            createdAt: Calendar.current.date(byAdding: .day, value: -daysAgo, to: now) ?? now,
            duration: duration,
            beatTimestamps: beats,
            tags: tags
        )
    }
}
