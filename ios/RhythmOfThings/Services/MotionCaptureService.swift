import CoreMotion
import Combine
import Foundation

@MainActor
final class MotionCaptureService: ObservableObject {
    @Published var isRecording = false
    @Published var currentBPM: Double = 0
    @Published var waveformSamples: [Float] = Array(repeating: 0.1, count: 16)
    @Published var sensorQuality: Double = 0.98
    @Published var isMotionAvailable = false
    @Published var sessionElapsed: TimeInterval = 0
    @Published var isStable = false

    private let motionManager = CMMotionManager()
    private var beatTimestamps: [TimeInterval] = []
    private var recordingStart: Date?
    private var sessionStart = Date()
    private var lastBeatTime: TimeInterval = 0
    private var sensitivity: Double = 0.72
    private var peakThreshold: Double = 0.35
    private var lastMagnitude: Double = 0
    private var bpmHistory: [Double] = []
    private var sessionTimer: Timer?
    private var simulatorTimer: Timer?
    private var simPhase: Double = 0

    var onBeatDetected: ((TimeInterval) -> Void)?

    var radialBarHeights: [CGFloat] {
        waveformSamples.enumerated().map { i, s in
            let base = CGFloat(0.3 + Double(s) * 0.7)
            let wave = sin(simPhase + Double(i) * 0.5) * 0.15
            return min(1.0, base + CGFloat(wave))
        }
    }

    func setSensitivity(_ value: Double) {
        sensitivity = value
        peakThreshold = 0.15 + (1.0 - value) * 0.6
    }

    func startMonitoring() {
        sessionStart = Date()
        sessionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.sessionElapsed = Date().timeIntervalSince(self?.sessionStart ?? Date())
            }
        }

        #if targetEnvironment(simulator)
        startSimulatorMotion()
        #else
        if motionManager.isDeviceMotionAvailable {
            isMotionAvailable = true
            motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
            motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
                guard let self, let motion, error == nil else { return }
                self.processMotion(motion)
            }
        } else {
            startSimulatorMotion()
        }
        #endif
    }

    func stopMonitoring() {
        motionManager.stopDeviceMotionUpdates()
        sessionTimer?.invalidate()
        simulatorTimer?.invalidate()
    }

    func tapBeat() {
        updateWaveform(magnitude: 0.9)
        if isRecording {
            registerBeat(magnitude: 1.0)
        }
    }

    func startRecording() {
        beatTimestamps = []
        recordingStart = Date()
        lastBeatTime = 0
        bpmHistory = []
        currentBPM = 0
        isRecording = true
    }

    func stopRecording() -> (beats: [TimeInterval], duration: TimeInterval, bpm: Double) {
        isRecording = false
        let duration = recordingStart.map { Date().timeIntervalSince($0) } ?? 0
        var bpm = currentBPM
        if bpmHistory.isEmpty, beatTimestamps.count >= 2 {
            let intervals = zip(beatTimestamps.dropFirst(), beatTimestamps).map { $0 - $1 }
            let avg = intervals.reduce(0, +) / Double(intervals.count)
            if avg > 0 { bpm = 60.0 / avg }
        } else if !bpmHistory.isEmpty {
            bpm = bpmHistory.reduce(0, +) / Double(bpmHistory.count)
        }
        if bpm == 0 { bpm = 120 }
        return (beatTimestamps, max(duration, 0.5), bpm)
    }

    private func startSimulatorMotion() {
        isMotionAvailable = true
        sensorQuality = 0.98
        simulatorTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tickSimulator() }
        }
    }

    private func tickSimulator() {
        simPhase += 0.2
        let magnitude = 0.3 + abs(sin(simPhase)) * 0.5 + Double.random(in: 0...0.15)
        updateWaveform(magnitude: magnitude)
        if magnitude > peakThreshold + 0.2 && magnitude > lastMagnitude {
            registerBeat(magnitude: magnitude)
        }
        lastMagnitude = magnitude * 0.8
    }

    private func processMotion(_ motion: CMDeviceMotion) {
        let accel = motion.userAcceleration
        let magnitude = sqrt(accel.x * accel.x + accel.y * accel.y + accel.z * accel.z)
        let gyro = motion.rotationRate
        let gyroMag = sqrt(gyro.x * gyro.x + gyro.y * gyro.y + gyro.z * gyro.z)

        sensorQuality = min(1.0, 0.5 + (magnitude + gyroMag * 0.15) * 1.5)
        updateWaveform(magnitude: magnitude)

        guard isRecording else { return }

        let rising = magnitude > lastMagnitude
        let aboveThreshold = magnitude > peakThreshold
        if rising && aboveThreshold {
            registerBeat(magnitude: magnitude)
        }
        lastMagnitude = magnitude
    }

    private func updateWaveform(magnitude: Double) {
        let sample = Float(min(1.0, magnitude * 2.5))
        if waveformSamples.count >= 16 {
            waveformSamples.removeFirst()
        }
        waveformSamples.append(sample)
    }

    private func registerBeat(magnitude: Double) {
        guard isRecording, let start = recordingStart else { return }
        let elapsed = Date().timeIntervalSince(start)
        guard elapsed - lastBeatTime > 0.12 else { return }

        lastBeatTime = elapsed
        beatTimestamps.append(elapsed)
        onBeatDetected?(elapsed)

        if beatTimestamps.count >= 2 {
            let intervals = zip(beatTimestamps.dropFirst(), beatTimestamps).map { $0 - $1 }
            let avgInterval = intervals.reduce(0, +) / Double(intervals.count)
            if avgInterval > 0 {
                let bpm = 60.0 / avgInterval
                bpmHistory.append(bpm)
                currentBPM = bpm
                isStable = bpmHistory.count >= 3
            }
        }
        _ = magnitude
    }
}
