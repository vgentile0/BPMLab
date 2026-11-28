import AVFoundation

/// Captures microphone audio with AVAudioEngine and hands it to the `BPMAnalyzer`
/// on a dedicated serial queue. Readings are delivered on the main thread.
final class MicrophoneListener: @unchecked Sendable {
    enum ListenerError: LocalizedError {
        case noInput

        var errorDescription: String? {
            switch self {
            case .noInput: return "No microphone available."
            }
        }
    }

    /// Called on the main thread for every analysed block.
    var onReading: ((BPMReading) -> Void)?
    /// Called on the main thread if audio is interrupted (phone call, device change…).
    var onInterruption: (() -> Void)?

    private let engine = AVAudioEngine()
    private let queue = DispatchQueue(label: "bpmlab.analysis", qos: .userInitiated)
    private var analyzer: BPMAnalyzer?          // only used on `queue`
    private var observers: [NSObjectProtocol] = []
    private var currentRange: TempoRange = .standard
    private(set) var isRunning = false

    static func requestPermission() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return true
        case .denied:
            return false
        case .undetermined:
            return await AVAudioApplication.requestRecordPermission()
        @unknown default:
            return false
        }
    }

    func start(range: TempoRange) throws {
        guard !isRunning else { return }
        currentRange = range

        let session = AVAudioSession.sharedInstance()
        // .measurement disables AGC and voice processing; .mixWithOthers lets other
        // apps keep playing (e.g. a track playing on the same phone).
        try session.setCategory(.playAndRecord, mode: .measurement,
                                options: [.mixWithOthers, .defaultToSpeaker, .allowBluetoothA2DP])
        try session.setActive(true)

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw ListenerError.noInput }

        let sampleRate = format.sampleRate
        queue.sync { analyzer = BPMAnalyzer(sampleRate: sampleRate, range: range) }

        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
            guard let self, let channels = buffer.floatChannelData else { return }
            let samples = Array(UnsafeBufferPointer(start: channels[0], count: Int(buffer.frameLength)))
            self.queue.async { self.consume(samples) }
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            throw error
        }
        isRunning = true
        observeSession()
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        queue.async { self.analyzer = nil }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func setRange(_ range: TempoRange) {
        currentRange = range
        queue.async { self.analyzer?.setRange(range) }
    }

    func reset() {
        queue.async { self.analyzer?.reset() }
    }

    private func consume(_ samples: [Float]) {
        guard let analyzer else { return }
        let reading = analyzer.process(samples)
        let handler = onReading
        DispatchQueue.main.async { handler?(reading) }
    }

    private func observeSession() {
        let center = NotificationCenter.default
        let interruption = center.addObserver(forName: AVAudioSession.interruptionNotification,
                                              object: AVAudioSession.sharedInstance(),
                                              queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .began else { return }
            self?.handleInterruption()
        }
        let configuration = center.addObserver(forName: .AVAudioEngineConfigurationChange,
                                               object: engine,
                                               queue: .main) { [weak self] _ in
            self?.restartAfterConfigurationChange()
        }
        observers = [interruption, configuration]
    }

    private func handleInterruption() {
        stop()
        onInterruption?()
    }

    /// Audio device change (headphones, Bluetooth…): restart with the new format.
    private func restartAfterConfigurationChange() {
        guard isRunning else { return }
        stop()
        do {
            try start(range: currentRange)
        } catch {
            onInterruption?()
        }
    }
}
