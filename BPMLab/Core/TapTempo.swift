import Foundation

/// Tap tempo con regressione lineare sui tempi dei tocchi.
///
/// Invece di fare la media degli intervalli, adatta una retta t = t₀ + i·T ai
/// tocchi: il periodo T è la pendenza. Così un singolo tocco in anticipo o in
/// ritardo pesa poco e la stima migliora a ogni tocco.
struct TapTempo {
    /// Dopo questa pausa il tocco successivo inizia una nuova misura.
    var timeout: TimeInterval = 2.0
    /// Quanti tocchi recenti usare al massimo.
    var maxTaps = 32
    /// Un intervallo che si scosta più di così dal periodo corrente riavvia la misura.
    var outlierTolerance = 0.35

    private(set) var taps: [TimeInterval] = []

    var count: Int { taps.count }

    /// Registra un tocco. Restituisce true se è iniziata una nuova misura.
    @discardableResult
    mutating func tap(at time: TimeInterval) -> Bool {
        if let last = taps.last {
            let interval = time - last
            if interval < 0.06 { return false }          // doppio tocco accidentale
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

    /// Periodo in secondi (pendenza della retta dei minimi quadrati).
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

    /// Errore standard della stima in BPM (servono almeno 3 tocchi).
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
