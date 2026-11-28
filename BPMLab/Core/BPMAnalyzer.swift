import Foundation

/// BPM reading state shown in the UI.
struct BPMReading: Equatable, Sendable {
    /// Stabilised BPM (median of the latest reliable estimates), nil if there is no clear rhythm.
    var bpm: Double?
    /// Latest reliable raw estimate.
    var rawBPM: Double?
    /// Confidence of the latest estimate, 0...1.
    var confidence: Double
    /// true when the latest estimates agree within ±0.15 BPM.
    var isStable: Bool
    /// Seconds of audio currently in the analysis window.
    var bufferedSeconds: Double
    /// Recent RMS level (linear, 0...1).
    var level: Float
    /// true if the signal is too weak to be analysed.
    var isTooQuiet: Bool

    static let empty = BPMReading(bpm: nil, rawBPM: nil, confidence: 0, isStable: false,
                                  bufferedSeconds: 0, level: 0, isTooQuiet: false)
}

/// Streaming BPM analyzer: takes blocks of mono samples and produces readings.
///
/// Not thread-safe: always use it from the same serial queue.
final class BPMAnalyzer {
    static let windowSeconds = 8.0
    static let minimumSeconds = 3.0
    static let updateInterval = 0.5
    static let confidenceThreshold = 0.4
    static let stableSpread = 0.15
    static let historySize = 5
    /// ≈ −66 dBFS: below this average level nothing is estimated.
    static let silenceRMS: Float = 0.0005

    let sampleRate: Double
    private(set) var range: TempoRange

    private var detector: OnsetDetector
    private var onsets: [Float] = []
    private var levels: [Float] = []
    private var framesSinceEstimate = 0
    private var history: [Double] = []
    private var misses = 0
    private var reading = BPMReading.empty

    init(sampleRate: Double, range: TempoRange = .standard) {
        self.sampleRate = sampleRate
        self.range = range
        detector = OnsetDetector(sampleRate: sampleRate)
    }

    var onsetRate: Double { detector.onsetRate }

    func setRange(_ newRange: TempoRange) {
        guard newRange != range else { return }
        range = newRange
        history.removeAll()
        misses = 0
        framesSinceEstimate = Int(Self.updateInterval * onsetRate)
        reading.bpm = nil
        reading.rawBPM = nil
        reading.isStable = false
    }

    func reset() {
        detector.reset()
        onsets.removeAll(keepingCapacity: true)
        levels.removeAll(keepingCapacity: true)
        history.removeAll()
        misses = 0
        framesSinceEstimate = 0
        reading = .empty
    }

    @discardableResult
    func process(_ samples: [Float]) -> BPMReading {
        let frames = detector.process(samples)
        guard !frames.isEmpty else { return reading }

        for frame in frames {
            onsets.append(frame.strength)
            levels.append(frame.rms)
        }
        let capacity = Int(Self.windowSeconds * onsetRate)
        if onsets.count > capacity {
            onsets.removeFirst(onsets.count - capacity)
            levels.removeFirst(levels.count - capacity)
        }

        let recent = levels.suffix(8)
        reading.level = recent.max() ?? 0
        reading.bufferedSeconds = Double(onsets.count) / onsetRate

        framesSinceEstimate += frames.count
        if framesSinceEstimate >= Int(Self.updateInterval * onsetRate) {
            framesSinceEstimate = 0
            updateEstimate()
        }
        return reading
    }

    private func updateEstimate() {
        guard reading.bufferedSeconds >= Self.minimumSeconds else { return }

        let meanLevel = levels.reduce(0, +) / Float(max(1, levels.count))
        reading.isTooQuiet = meanLevel < Self.silenceRMS

        var estimate: TempoEstimate?
        if !reading.isTooQuiet {
            estimate = TempoEstimator.estimate(onsets: onsets, rate: onsetRate, range: range)
        }
        reading.confidence = estimate?.confidence ?? 0

        if let estimate, estimate.confidence >= Self.confidenceThreshold {
            history.append(estimate.bpm)
            if history.count > Self.historySize { history.removeFirst() }
            misses = 0
            reading.rawBPM = estimate.bpm
        } else {
            misses += 1
            if misses >= 4 {
                history.removeAll()
                reading.rawBPM = nil
            }
        }

        reading.bpm = Self.median(history)
        if history.count >= 3, let lo = history.min(), let hi = history.max() {
            reading.isStable = hi - lo <= Self.stableSpread
        } else {
            reading.isStable = false
        }
    }

    static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 0 ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
    }
}
