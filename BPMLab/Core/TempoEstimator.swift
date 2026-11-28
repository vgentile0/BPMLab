import Foundation

/// BPM search range: always exactly one octave (lower ... 2·lower).
///
/// One octave removes the half/double-tempo ambiguity: 87 and 174 cannot both
/// fall in the same range, so the DJ tells the app "what genre this is".
struct TempoRange: Hashable, Identifiable {
    let lower: Double
    var upper: Double { lower * 2 }
    var id: Double { lower }
    var label: String { "\(Int(lower))–\(Int(upper))" }

    static let presets: [TempoRange] = [70, 80, 90, 100].map { TempoRange(lower: $0) }
    /// 80–160: covers house, tech house, techno, hip-hop and dubstep.
    static let standard = TempoRange(lower: 80)
}

struct TempoEstimate: Equatable {
    var bpm: Double
    /// Peak-normalised autocorrelation (0 = no rhythm, 1 = perfectly periodic).
    var confidence: Double
    /// How many period multiples contributed to the fine estimate.
    var peakCount: Int
}

/// Tempo estimation from a window of the onset function.
///
/// 1. Removes the local mean and smooths the onset curve.
/// 2. Computes its autocorrelation.
/// 3. Coarse estimate: for each candidate BPM, sums the autocorrelation at
///    ½, 1, 2, 3 and 4 periods (harmonic sum) and picks the maximum.
/// 4. Fine estimate: finds the peaks at 1…32 periods with parabolic
///    interpolation and derives the period by least squares. The higher the
///    multiple, the better the precision: it gets down to a few hundredths of a BPM.
enum TempoEstimator {
    static func estimate(
        onsets: [Float],
        rate: Double,
        range: TempoRange,
        gridStep: Double = 0.1,
        priorCenter: Double = 120,
        priorSigmaOctaves: Double = 1
    ) -> TempoEstimate? {
        let n = onsets.count
        let lowBPM = range.lower
        let highBPM = range.upper
        let tauMax = 60 * rate / lowBPM
        let maxLag = Int(Double(n) * 0.75)
        guard maxLag > Int(tauMax) + 4 else { return nil }

        let envelope = prepare(onsets, rate: rate)
        let r = autocorrelation(envelope, maxLag: maxLag)
        let r0 = r[0] > 0 ? r[0] : 1

        var terms = [0.5, 1, 2, 3, 4].filter { $0 * tauMax + 2 < Double(maxLag) }
        if terms.isEmpty { terms = [1] }

        let count = Int(((highBPM - lowBPM) / gridStep + 1e-6).rounded(.down)) + 1
        var bestIndex = 0
        var bestWeighted = -Double.infinity
        var bestScore = 0.0
        for i in 0..<count {
            let bpm = lowBPM + Double(i) * gridStep
            let tau = 60 * rate / bpm
            var sum = 0.0
            for m in terms {
                let x = m * tau
                let j = Int(x)
                let f = x - Double(j)
                sum += r[j] * (1 - f) + r[j + 1] * f
            }
            let score = sum / Double(terms.count) / r0
            let octaves = log2(bpm / priorCenter) / priorSigmaOctaves
            let weighted = score * exp(-0.5 * octaves * octaves)
            if weighted > bestWeighted {
                bestWeighted = weighted
                bestIndex = i
                bestScore = score
            }
        }

        let coarseBPM = lowBPM + Double(bestIndex) * gridStep
        let (period, used) = refinePeriod(r, initial: 60 * rate / coarseBPM)
        var bpm = 60 * rate / period
        while bpm >= highBPM + gridStep { bpm /= 2 }
        while bpm < lowBPM - gridStep { bpm *= 2 }

        return TempoEstimate(bpm: bpm, confidence: min(1, max(0, bestScore)), peakCount: used)
    }

    /// Onsets → centred curve: subtracts the moving average (~0.25 s), rectifies,
    /// smooths with a 7-point Gaussian and removes the global mean.
    static func prepare(_ onsets: [Float], rate: Double) -> [Double] {
        let n = onsets.count
        var cumulative = [Double](repeating: 0, count: n + 1)
        for i in 0..<n { cumulative[i + 1] = cumulative[i] + Double(onsets[i]) }

        let half = max(1, Int(0.25 * rate)) / 2
        var rectified = [Double](repeating: 0, count: n)
        for i in 0..<n {
            let a = max(0, i - half)
            let b = min(n, i + half + 1)
            let localMean = (cumulative[b] - cumulative[a]) / Double(b - a)
            rectified[i] = max(0, Double(onsets[i]) - localMean)
        }

        let kernel = gaussianKernel
        var smoothed = [Double](repeating: 0, count: n)
        for i in 0..<n {
            var acc = 0.0
            for t in -3...3 {
                let idx = i + t
                if idx >= 0 && idx < n { acc += rectified[idx] * kernel[t + 3] }
            }
            smoothed[i] = acc
        }

        let mean = smoothed.reduce(0, +) / Double(max(1, n))
        for i in 0..<n { smoothed[i] -= mean }
        return smoothed
    }

    private static let gaussianKernel: [Double] = {
        let k = (-3...3).map { exp(-0.5 * Double($0 * $0)) }
        let total = k.reduce(0, +)
        return k.map { $0 / total }
    }()

    /// Unbiased autocorrelation: r[τ] = Σ e[i]·e[i+τ] / (n − τ).
    static func autocorrelation(_ e: [Double], maxLag: Int) -> [Double] {
        let n = e.count
        var r = [Double](repeating: 0, count: maxLag)
        e.withUnsafeBufferPointer { p in
            for lag in 0..<min(maxLag, n) {
                var acc = 0.0
                let m = n - lag
                for i in 0..<m { acc += p[i] * p[i + lag] }
                r[lag] = acc / Double(m)
            }
        }
        return r
    }

    /// Refines the period (in frames) by looking for autocorrelation peaks near
    /// m·τ for m = 1…maxMultiple. Each peak is interpolated with a parabola; the
    /// period is the slope of a least-squares line weighted by peak height.
    static func refinePeriod(_ r: [Double], initial tau: Double, maxMultiple: Int = 32) -> (period: Double, used: Int) {
        let lagCount = r.count
        var numerator = 0.0
        var denominator = 0.0
        var estimate = tau
        var used = 0
        for m in 1...maxMultiple {
            let predicted = Double(m) * estimate
            if predicted + 4 >= Double(lagCount) { break }
            let center = Int(predicted.rounded())
            let lo = center - 2
            let hi = center + 2
            guard lo >= 1 else { continue }

            var j = lo
            for k in lo...hi where r[k] > r[j] { j = k }
            if j <= lo || j >= hi { continue }

            let y0 = r[j - 1], y1 = r[j], y2 = r[j + 1]
            let curvature = y0 - 2 * y1 + y2
            if curvature >= 0 || y1 <= 0 { continue }

            let peak = Double(j) + 0.5 * (y0 - y2) / curvature
            numerator += y1 * Double(m) * peak
            denominator += y1 * Double(m * m)
            estimate = numerator / denominator
            used += 1
        }
        return (estimate, used)
    }
}
