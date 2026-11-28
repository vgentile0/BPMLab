import SwiftUI

enum AppTab: Hashable {
    case listen, tap, pitch
}

/// State shared by the three tabs.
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

    /// Sends a measured BPM to the pitch simulator as the "original BPM".
    func sendToPitch(_ bpm: Double) {
        pitch.originalBPM = (bpm * 100).rounded() / 100
        selectedTab = .pitch
    }
}
