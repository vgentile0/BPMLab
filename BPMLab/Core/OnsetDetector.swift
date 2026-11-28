import Foundation

/// One frame of the onset function: how much "attack" there is, plus the RMS level.
struct OnsetFrame: Equatable {
    var strength: Float
    var rms: Float
}

/// Streaming onset detector based on *log spectral flux*.
///
/// For each frame (Hann, 1024 samples, hop 256) it computes the spectrum,
/// compresses it with log(1 + C·|X|) and sums only the energy increases relative
/// to the previous frame. The low band (kick drum) counts double: in electronic
/// music it is the most reliable reference for the beat.
struct OnsetDetector {
    let sampleRate: Double
    let frameSize: Int
    let hopSize: Int

    /// Onset frames per second (e.g. 48000/256 = 187.5 Hz).
    var onsetRate: Double { sampleRate / Double(hopSize) }

    private let fft: FFT
    private let window: [Float]
    private let firstBin: Int
    private let lastBin: Int
    private let lowSplitBin: Int
    private let compression: Float = 100
    private let lowBandWeight: Float = 2

    private var fifo: [Float] = []
    private var fifoStart = 0
    private var previous: [Float] = []
    private var real: [Float]
    private var imag: [Float]
    private var current: [Float]

    init(sampleRate: Double, frameSize: Int = 1024, hopSize: Int = 256) {
        self.sampleRate = sampleRate
        self.frameSize = frameSize
        self.hopSize = hopSize
        fft = FFT(size: frameSize)
        window = (0..<frameSize).map { i in
            Float(0.5 - 0.5 * cos(2.0 * Double.pi * Double(i) / Double(frameSize)))
        }
        let binWidth = sampleRate / Double(frameSize)
        firstBin = max(1, Int(30.0 / binWidth))
        lastBin = min(frameSize / 2, Int(11_000.0 / binWidth))
        lowSplitBin = Int(180.0 / binWidth)
        real = [Float](repeating: 0, count: frameSize)
        imag = [Float](repeating: 0, count: frameSize)
        current = [Float](repeating: 0, count: lastBin - firstBin + 1)
    }

    mutating func reset() {
        fifo.removeAll(keepingCapacity: true)
        fifoStart = 0
        previous.removeAll()
    }

    /// Queues mono samples (any length) and returns the completed frames.
    mutating func process(_ samples: [Float]) -> [OnsetFrame] {
        fifo.append(contentsOf: samples)
        var frames: [OnsetFrame] = []
        while fifo.count - fifoStart >= frameSize {
            frames.append(analyzeFrame(at: fifoStart))
            fifoStart += hopSize
        }
        if fifoStart >= 8192 {
            fifo.removeFirst(fifoStart)
            fifoStart = 0
        }
        return frames
    }

    private mutating func analyzeFrame(at offset: Int) -> OnsetFrame {
        var energy: Float = 0
        for i in 0..<frameSize {
            let x = fifo[offset + i]
            energy += x * x
            real[i] = x * window[i]
            imag[i] = 0
        }
        let rms = (energy / Float(frameSize)).squareRoot()

        fft.forward(real: &real, imag: &imag)

        for k in firstBin...lastBin {
            let magnitude = (real[k] * real[k] + imag[k] * imag[k]).squareRoot()
            current[k - firstBin] = log1pf(compression * magnitude)
        }

        if previous.isEmpty {
            previous = current
            return OnsetFrame(strength: 0, rms: rms)
        }

        let lowCount = lowSplitBin - firstBin + 1
        var low: Float = 0
        var high: Float = 0
        for i in 0..<current.count {
            let rise = current[i] - previous[i]
            if rise > 0 {
                if i < lowCount { low += rise } else { high += rise }
            }
            previous[i] = current[i]
        }
        return OnsetFrame(strength: high + lowBandWeight * low, rms: rms)
    }
}
