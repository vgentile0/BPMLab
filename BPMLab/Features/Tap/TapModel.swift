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

    /// `time` è il timestamp dell'evento touch (secondi dall'avvio del sistema).
    func tap(at time: TimeInterval) {
        tempo.tap(at: time)
        tapCount = tempo.count
        lastTapTime = time
        // Al primo tocco di una nuova misura resta visibile il valore precedente.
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
        if tapCount == 0 { return "Tocca il pad a tempo con la cassa" }
        if isIdle(now: now) { return "Il prossimo tocco inizia una nuova misura" }
        if tapCount == 1 { return "Continua a toccare…" }
        var text = "\(tapCount) tocchi"
        if let uncertainty { text += " · ±\(Format.number(uncertainty, decimals: 1)) BPM" }
        return text
    }
}
