import AVFoundation
import Foundation

enum ExportError: LocalizedError {
    case noTracks
    case writeFailed

    var errorDescription: String? {
        switch self {
        case .noTracks: return "No tracks to export"
        case .writeFailed: return "Failed to write audio file"
        }
    }
}

final class ExportService {
    private let sampleRate: Double = 44100

    func exportMix(
        clips: [RhythmClip],
        tracks: [MixTrack],
        title: String,
        format: ExportFormat,
        duration: TimeInterval = 16
    ) throws -> URL {
        guard !tracks.isEmpty else { throw ExportError.noTracks }

        let frameCount = AVAudioFrameCount(duration * sampleRate)
        let audioFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: frameCount) else {
            throw ExportError.writeFailed
        }
        buffer.frameLength = frameCount

        guard let left = buffer.floatChannelData?[0],
              let right = buffer.floatChannelData?[1] else {
            throw ExportError.writeFailed
        }

        for i in 0..<Int(frameCount) {
            left[i] = 0
            right[i] = 0
        }

        for track in tracks where !track.isMuted {
            guard let clip = clips.first(where: { $0.id == track.clipID }) else { continue }
            let samples = synthesizeBeatSamples(pack: clip.soundPack)
            let vol = Float(track.volume)
            let pan = Float(track.pan)

            for beat in clip.beatTimestamps {
                let startFrame = Int((beat + track.startOffset) * sampleRate)
                for (offset, sample) in samples.enumerated() {
                    let idx = startFrame + offset
                    guard idx < Int(frameCount) else { break }
                    let panL = vol * (1 - max(0, pan))
                    let panR = vol * (1 + max(0, pan))
                    left[idx] += sample * panL
                    right[idx] += sample * panR
                }
            }
        }

        let safeTitle = title.replacingOccurrences(of: " ", with: "_")
        let filename: String
        switch format {
        case .wav: filename = "\(safeTitle).wav"
        case .mp3, .video: filename = "\(safeTitle).wav"
        }

        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(filename)

        let file = try AVAudioFile(forWriting: url, settings: audioFormat.settings)
        try file.write(from: buffer)

        return url
    }

    private func synthesizeBeatSamples(pack: SoundPack) -> [Float] {
        let duration: Double
        let frequency: Double
        let decay: Double

        switch pack {
        case .kick: duration = 0.25; frequency = 80; decay = 12
        case .snare: duration = 0.15; frequency = 200; decay = 20
        case .hihat: duration = 0.08; frequency = 8000; decay = 40
        case .synth: duration = 0.3; frequency = 440; decay = 6
        }

        let count = Int(duration * sampleRate)
        var samples = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let t = Double(i) / sampleRate
            let env = exp(-decay * t)
            let sample: Double
            switch pack {
            case .kick:
                let pitch = frequency * (1 + 4 * exp(-30 * t))
                sample = sin(2 * .pi * pitch * t) * env
            case .snare:
                sample = (sin(2 * .pi * frequency * t) * 0.3 + Double.random(in: -1...1) * 0.7) * env
            case .hihat:
                sample = Double.random(in: -1...1) * env * 0.5
            case .synth:
                sample = sin(2 * .pi * frequency * t) * env * 0.6
            }
            samples[i] = Float(sample)
        }
        return samples
    }
}
