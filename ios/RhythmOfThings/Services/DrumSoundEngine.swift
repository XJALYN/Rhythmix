import AVFoundation
import Foundation

struct ScheduledBeat: Equatable {
    let time: TimeInterval
    let pack: SoundPack
    let volume: Float
}

final class DrumSoundEngine {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var buffers: [SoundPack: AVAudioPCMBuffer] = [:]
    private var isSetup = false
    private var playbackTimer: Timer?
    private var passStart = Date()
    private var scheduledBeats: [ScheduledBeat] = []
    private var loopDuration: TimeInterval = 0
    private var shouldLoop = false
    private var onPositionUpdate: ((TimeInterval) -> Void)?
    private var onPlaybackComplete: (() -> Void)?

    init() {
        setupIfNeeded()
    }

    private func setupIfNeeded() {
        guard !isSetup else { return }
        engine.attach(player)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.connect(player, to: engine.mainMixerNode, format: format)
        for pack in SoundPack.allCases {
            buffers[pack] = synthesize(pack: pack, format: format)
        }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        try? engine.start()
        isSetup = true
    }

    func play(pack: SoundPack, volume: Float = 1.0) {
        setupIfNeeded()
        guard let buffer = buffers[pack] else { return }
        if !engine.isRunning { try? engine.start() }
        if !player.isPlaying { player.play() }
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
    }

    func playSequence(
        beats: [TimeInterval],
        pack: SoundPack,
        volume: Float = 1.0,
        onComplete: (() -> Void)? = nil
    ) {
        setupIfNeeded()
        guard let buffer = buffers[pack], !beats.isEmpty else {
            onComplete?()
            return
        }
        stopPlaybackTimer()
        player.stop()
        player.volume = volume
        player.play()

        let sampleRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        let lead = AVAudioFramePosition(0.05 * sampleRate)

        for beat in beats.sorted() {
            let sampleOffset = AVAudioFramePosition(beat * sampleRate)
            let time = AVAudioTime(sampleTime: lead + sampleOffset, atRate: sampleRate)
            player.scheduleBuffer(buffer, at: time, options: [], completionHandler: nil)
        }

        if let last = beats.max() {
            playbackTimer = Timer.scheduledTimer(withTimeInterval: last + 0.5, repeats: false) { [weak self] _ in
                self?.onPlaybackComplete?()
                onComplete?()
            }
        }
    }

    func playScheduled(
        beats: [ScheduledBeat],
        duration: TimeInterval,
        loop: Bool,
        onPosition: @escaping (TimeInterval) -> Void,
        onComplete: @escaping () -> Void
    ) {
        setupIfNeeded()
        stopPlaybackTimer()
        scheduledBeats = beats
        loopDuration = duration
        shouldLoop = loop
        onPositionUpdate = onPosition
        onPlaybackComplete = onComplete

        guard !beats.isEmpty else {
            onComplete()
            return
        }

        schedulePass()
        passStart = Date()

        playbackTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            let elapsed = Date().timeIntervalSince(self.passStart)
            let pos = loop ? elapsed.truncatingRemainder(dividingBy: duration) : elapsed
            onPosition(pos)

            if !loop && elapsed >= duration {
                timer.invalidate()
                self.stop()
                onComplete()
            } else if loop && elapsed >= duration {
                self.schedulePass()
                self.passStart = Date()
            }
        }
    }

    private func schedulePass() {
        player.stop()
        player.play()
        let sampleRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        for beat in scheduledBeats {
            guard let buffer = buffers[beat.pack] else { continue }
            let sampleOffset = AVAudioFramePosition(beat.time * sampleRate)
            let time = AVAudioTime(sampleTime: sampleOffset, atRate: sampleRate)
            player.volume = beat.volume
            player.scheduleBuffer(buffer, at: time, options: [], completionHandler: nil)
        }
    }

    func stop() {
        playbackTimer?.invalidate()
        playbackTimer = nil
        player.stop()
        onPositionUpdate = nil
        onPlaybackComplete = nil
    }

    private func stopPlaybackTimer() {
        playbackTimer?.invalidate()
        playbackTimer = nil
    }

    private func synthesize(pack: SoundPack, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let duration: Double
        let frequency: Double
        let decay: Double

        switch pack {
        case .kick: duration = 0.25; frequency = 80; decay = 12
        case .snare: duration = 0.15; frequency = 200; decay = 20
        case .hihat: duration = 0.08; frequency = 8000; decay = 40
        case .synth: duration = 0.3; frequency = 440; decay = 6
        }

        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        guard let data = buffer.floatChannelData?[0] else { return nil }

        for i in 0..<Int(frameCount) {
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
            data[i] = Float(sample)
        }
        return buffer
    }
}
