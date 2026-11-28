import Foundation

/// Turntable pitch fader range.
enum PitchRange: Int, CaseIterable, Identifiable {
    case eight = 8
    case ten = 10
    case sixteen = 16

    var id: Int { rawValue }
    var percent: Double { Double(rawValue) }
    var label: String { "±\(rawValue)%" }
    /// Spacing, in percentage points, of the labels on the scale.
    var labelStep: Int { self == .sixteen ? 4 : 2 }
}

enum PitchMath {
    /// Resulting BPM: original × (1 + pitch/100).
    static func resultingBPM(original: Double, pitchPercent: Double) -> Double {
        original * (1 + pitchPercent / 100)
    }

    /// Pitch needed to bring `original` to `target`, in percent.
    static func pitchPercent(from original: Double, to target: Double) -> Double {
        guard original > 0 else { return 0 }
        return (target / original - 1) * 100
    }

    /// Key shift without key lock, in semitones: 12·log₂(1 + p/100).
    static func semitones(forPitchPercent pitch: Double) -> Double {
        12 * log2(1 + pitch / 100)
    }

    static func clamp(_ pitch: Double, to range: PitchRange) -> Double {
        min(max(pitch, -range.percent), range.percent)
    }

    /// The narrowest range that contains the requested pitch, if any.
    static func smallestRange(containing pitch: Double) -> PitchRange? {
        PitchRange.allCases.first { abs(pitch) <= $0.percent + 1e-9 }
    }
}
