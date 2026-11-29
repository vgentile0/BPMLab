import SwiftUI

@MainActor
@Observable
final class PitchModel {
    private var storedOriginal: Double
    private var storedPitch: Double = 0
    private var storedRange: PitchRange
    private var storedPlusAtBottom: Bool
    private var storedTarget: Double? = nil

    private enum Keys {
        static let original = "pitch.original"
        static let range = "pitch.range"
        static let plusAtBottom = "pitch.plusAtBottom"
    }

    init() {
        let defaults = UserDefaults.standard
        let savedOriginal = defaults.double(forKey: Keys.original)
        storedOriginal = savedOriginal > 0 ? savedOriginal : 124
        storedRange = PitchRange(rawValue: defaults.integer(forKey: Keys.range)) ?? .eight
        storedPlusAtBottom = defaults.object(forKey: Keys.plusAtBottom) as? Bool ?? true
    }

    /// Original BPM of the track (1...400). With a target set, the pitch follows automatically.
    var originalBPM: Double {
        get { storedOriginal }
        set {
            storedOriginal = newValue.isFinite ? min(max(newValue, 1), 400) : 124
            UserDefaults.standard.set(storedOriginal, forKey: Keys.original)
            applyTarget(widenRange: true)
        }
    }

    /// Pitch in percent, always within the selected range.
    /// Setting it by hand (fader, buttons) leaves target mode.
    var pitch: Double {
        get { storedPitch }
        set {
            storedTarget = nil
            storedPitch = PitchMath.clamp(newValue, to: storedRange)
        }
    }

    var range: PitchRange {
        get { storedRange }
        set {
            storedRange = newValue
            storedPitch = PitchMath.clamp(storedPitch, to: newValue)
            UserDefaults.standard.set(newValue.rawValue, forKey: Keys.range)
            applyTarget(widenRange: false)
        }
    }

    /// BPM to reach. While set, the pitch is recalculated on every change of
    /// the target or of the original BPM, widening the range if needed.
    var target: Double? {
        get { storedTarget }
        set {
            if let value = newValue, value.isFinite, value > 0 {
                storedTarget = value
                applyTarget(widenRange: true)
            } else {
                storedTarget = nil
            }
        }
    }

    /// As on Technics decks: moving the fader towards you (down) speeds the record up.
    var plusAtBottom: Bool {
        get { storedPlusAtBottom }
        set {
            storedPlusAtBottom = newValue
            UserDefaults.standard.set(newValue, forKey: Keys.plusAtBottom)
        }
    }

    var resultingBPM: Double { PitchMath.resultingBPM(original: originalBPM, pitchPercent: pitch) }
    var deltaBPM: Double { resultingBPM - originalBPM }
    var semitones: Double { PitchMath.semitones(forPitchPercent: pitch) }

    /// Pitch needed to reach the target, if one is set.
    var pitchNeededForTarget: Double? {
        storedTarget.map { PitchMath.pitchPercent(from: storedOriginal, to: $0) }
    }

    func nudge(by delta: Double) {
        pitch = ((pitch + delta) * 100).rounded() / 100
    }

    func resetPitch() {
        pitch = 0
    }

    /// Moves the pitch to the target. A target beyond ±16% leaves the pitch untouched
    /// (this also avoids jumps while the number is still being typed).
    private func applyTarget(widenRange: Bool) {
        guard let needed = pitchNeededForTarget,
              let fitting = PitchMath.smallestRange(containing: needed) else { return }
        if widenRange && fitting.percent > storedRange.percent {
            storedRange = fitting
            UserDefaults.standard.set(fitting.rawValue, forKey: Keys.range)
        }
        storedPitch = PitchMath.clamp(needed, to: storedRange)
    }
}
