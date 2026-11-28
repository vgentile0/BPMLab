import SwiftUI

@MainActor
@Observable
final class TapModel {
    private var tempo = TapTempo()

    private(set) var bpm: Double?
    private(set) var uncertainty: Double?
    private(set) var tapCount = 0
    private(set) var lastTapTime: TimeInterval?

    var timeout: TimeInterval { tempo.timeout }

    /// `time` is the touch event timestamp (seconds since system boot).
    func tap(at time: TimeInterval) {
        tempo.tap(at: time)
        tapCount = tempo.count
        lastTapTime = time
        // On the first tap of a new measurement the previous value stays visible.
        if let value = tempo.bpm {
            bpm = value
            uncertainty = tempo.uncertainty
        }
    }

    func reset() {
        tempo.reset()
        bpm = nil
        uncertainty = nil
        tapCount = 0
        lastTapTime = nil
    }

    func isIdle(now: TimeInterval) -> Bool {
        guard let lastTapTime else { return true }
        return now - lastTapTime > tempo.timeout
    }

    func statusText(now: TimeInterval) -> String {
        if tapCount == 0 { return "Tap the pad in time with the kick" }
        if isIdle(now: now) { return "The next tap starts a new measurement" }
        if tapCount == 1 { return "Keep tapping…" }
        var text = "\(tapCount) taps"
        if let uncertainty { text += " · ±\(Format.number(uncertainty, decimals: 1)) BPM" }
        return text
    }
}
