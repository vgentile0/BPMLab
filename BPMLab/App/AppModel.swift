import SwiftUI

enum AppTab: Hashable {
    case listen, tap, pitch
}

/// Stato condiviso tra le tre schede.
@MainActor
@Observable
final class AppModel {
    var selectedTab: AppTab = .listen
    let listen: ListenModel
    let tap: TapModel
    let pitch: PitchModel

    init() {
        listen = ListenModel()
        tap = TapModel()
        pitch = PitchModel()
    }

    /// Porta un BPM misurato nel simulatore di pitch come "BPM originali".
    func sendToPitch(_ bpm: Double) {
        pitch.originalBPM = (bpm * 100).rounded() / 100
        selectedTab = .pitch
    }
}
