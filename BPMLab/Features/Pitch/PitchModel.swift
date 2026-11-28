import SwiftUI

@MainActor
@Observable
final class PitchModel {
    private var storedOriginal: Double
    private var storedPitch: Double = 0
    private var storedRange: PitchRange
    private var storedPlusAtBottom: Bool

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

    /// BPM originali della traccia (1...400).
    var originalBPM: Double {
        get { storedOriginal }
        set {
            storedOriginal = newValue.isFinite ? min(max(newValue, 1), 400) : 124
            UserDefaults.standard.set(storedOriginal, forKey: Keys.original)
        }
    }

    /// Pitch in percento, sempre dentro la scala scelta.
    var pitch: Double {
        get { storedPitch }
        set { storedPitch = PitchMath.clamp(newValue, to: storedRange) }
    }

    var range: PitchRange {
        get { storedRange }
        set {
            storedRange = newValue
            storedPitch = PitchMath.clamp(storedPitch, to: newValue)
            UserDefaults.standard.set(newValue.rawValue, forKey: Keys.range)
        }
    }

    /// Come sui Technics: muovendo il fader verso di sé (in basso) il disco accelera.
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

    func nudge(by delta: Double) {
        pitch = ((pitch + delta) * 100).rounded() / 100
    }

    func resetPitch() {
        pitch = 0
    }

    /// Imposta il pitch per raggiungere `target`, allargando la scala se serve.
    /// Restituisce false se nemmeno ±16% basta.
    @discardableResult
    func match(target: Double) -> Bool {
        let needed = PitchMath.pitchPercent(from: originalBPM, to: target)
        guard let fitting = PitchMath.smallestRange(containing: needed) else { return false }
        if fitting.percent > range.percent { range = fitting }
        pitch = (needed * 100).rounded() / 100
        return true
    }
}
