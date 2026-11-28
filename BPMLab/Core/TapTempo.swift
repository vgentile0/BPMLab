import Foundation

/// Tap tempo using linear regression on the tap times.
///
/// Instead of averaging the intervals, it fits a line t = t₀ + i·T to the taps:
/// the period T is the slope. A single early or late tap therefore has little
/// weight, and the estimate improves with every tap.
struct TapTempo {
    /// After this pause the next tap starts a new measurement.
    var timeout: TimeInterval = 2.0
    /// Maximum number of recent taps to use.
    var maxTaps = 32
    /// An interval that deviates from the current period by more than this restarts the measurement.
    var outlierTolerance = 0.35

    private(set) var taps: [TimeInterval] = []

    var count: Int { taps.count }

    /// Registers a tap. Returns true if a new measurement has started.
    @discardableResult
    mutating func tap(at time: TimeInterval) -> Bool {
        if let last = taps.last {
            let interval = time - last
            if interval < 0.06 { return false }          // accidental double touch
            if interval > timeout {
                taps = [time]
                return true
            }
            if let current = period, abs(interval - current) > outlierTolerance * current {
                taps = [last, time]
                return true
            }
        }
        taps.append(time)
        if taps.count > maxTaps { taps.removeFirst(taps.count - maxTaps) }
        return taps.count == 1
    }

    mutating func reset() {
        taps.removeAll()
    }

    /// Period in seconds (slope of the least-squares line).
    var period: Double? {
        let n = taps.count
        guard n >= 2 else { return nil }
        let meanX = Double(n - 1) / 2
        let meanY = taps.reduce(0, +) / Double(n)
        var sxy = 0.0
        var sxx = 0.0
        for (i, t) in taps.enumerated() {
            let dx = Double(i) - meanX
            sxy += dx * (t - meanY)
            sxx += dx * dx
        }
        let slope = sxy / sxx
        return slope > 0 ? slope : nil
    }

    var bpm: Double? {
        guard let period else { return nil }
        return 60 / period
    }

    /// Standard error of the estimate in BPM (needs at least 3 taps).
    var uncertainty: Double? {
        let n = taps.count
        guard n >= 3, let slope = period else { return nil }
        let meanX = Double(n - 1) / 2
        let meanY = taps.reduce(0, +) / Double(n)
        let intercept = meanY - slope * meanX
        var residuals = 0.0
        var sxx = 0.0
        for (i, t) in taps.enumerated() {
            let predicted = intercept + slope * Double(i)
            residuals += (t - predicted) * (t - predicted)
            let dx = Double(i) - meanX
            sxx += dx * dx
        }
        let slopeError = (residuals / Double(n - 2) / sxx).squareRoot()
        return 60 / (slope * slope) * slopeError
    }
}
