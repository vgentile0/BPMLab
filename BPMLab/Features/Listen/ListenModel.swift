import SwiftUI
import UIKit

@MainActor
@Observable
final class ListenModel {
    enum State: Equatable {
        case idle
        case listening
        case denied
        case failed(String)
    }

    private(set) var state: State = .idle
    private(set) var reading = BPMReading.empty
    /// Ultimo BPM affidabile: resta visibile anche dopo lo stop.
    private(set) var lastBPM: Double?
    private(set) var lastWasStable = false

    private var storedRange: TempoRange

    /// Intervallo di ricerca (un'ottava). Cambiarlo azzera la misura corrente.
    var range: TempoRange {
        get { storedRange }
        set {
            guard newValue != storedRange else { return }
            storedRange = newValue
            listener.setRange(newValue)
            lastBPM = nil
            lastWasStable = false
            UserDefaults.standard.set(newValue.lower, forKey: Self.rangeKey)
        }
    }

    var isListening: Bool { state == .listening }

    private let listener = MicrophoneListener()
    private static let rangeKey = "listen.range.lower"

    init() {
        let saved = UserDefaults.standard.double(forKey: Self.rangeKey)
        storedRange = TempoRange.presets.first { $0.lower == saved } ?? .standard

        listener.onReading = { [weak self] reading in
            MainActor.assumeIsolated { self?.apply(reading) }
        }
        listener.onInterruption = { [weak self] in
            MainActor.assumeIsolated { self?.didStop() }
        }
    }

    func toggle() {
        if isListening {
            stop()
        } else {
            Task { await start() }
        }
    }

    func start() async {
        guard !isListening else { return }
        guard await MicrophoneListener.requestPermission() else {
            state = .denied
            return
        }
        do {
            try listener.start(range: range)
            reading = .empty
            state = .listening
            UIApplication.shared.isIdleTimerDisabled = true
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func stop() {
        listener.stop()
        didStop()
    }

    /// Ricomincia l'analisi da zero (es. quando cambia traccia).
    func reset() {
        listener.reset()
        reading = .empty
        lastBPM = nil
        lastWasStable = false
    }

    private func didStop() {
        if state == .listening { state = .idle }
        reading.level = 0
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func apply(_ newReading: BPMReading) {
        guard isListening else { return }
        reading = newReading
        if let bpm = newReading.bpm {
            lastBPM = bpm
            lastWasStable = newReading.isStable
        }
    }

    /// Testo di stato sotto al display.
    var statusText: String {
        switch state {
        case .denied:
            return "Accesso al microfono negato"
        case .failed(let message):
            return message
        case .idle:
            return lastBPM == nil ? "Premi il microfono e avvicinati alla musica" : "Ultima misura"
        case .listening:
            if reading.isTooQuiet { return "Segnale troppo basso" }
            if reading.bufferedSeconds < BPMAnalyzer.minimumSeconds {
                return "Ascolto… \(Int(reading.bufferedSeconds.rounded(.down)))/\(Int(BPMAnalyzer.minimumSeconds)) s"
            }
            if reading.bpm == nil { return "Ritmo non chiaro" }
            return reading.isStable ? "Stabile" : "Sto affinando…"
        }
    }

    var statusColor: Color {
        switch state {
        case .denied, .failed: return Theme.led
        case .idle: return .secondary
        case .listening:
            if reading.isStable { return Theme.lock }
            if reading.bpm != nil { return Theme.amber }
            return .secondary
        }
    }
}
