import SwiftUI
import UIKit

struct ListenView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var model = app.listen

        NavigationStack {
            VStack(spacing: 18) {
                Spacer(minLength: 8)

                BPMReadout(value: displayedBPM, decimals: 1, size: 104, color: readoutColor)
                    .animation(.snappy, value: displayedBPM)

                if let raw = model.reading.rawBPM, model.isListening {
                    Text("grezzo \(Format.number(raw, decimals: 2))")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(.tertiary)
                }

                StatusChip(text: model.statusText, color: model.statusColor)

                Panel {
                    VStack(alignment: .leading, spacing: 10) {
                        meterRow(title: "Affidabilità", value: model.isListening ? model.reading.confidence : 0,
                                 tint: model.reading.confidence >= BPMAnalyzer.confidenceThreshold ? Theme.lock : Theme.amber)
                        meterRow(title: "Livello", value: levelValue, tint: Theme.led)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Intervallo BPM")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Picker("Intervallo BPM", selection: $model.range) {
                        ForEach(TempoRange.presets) { range in
                            Text(range.label).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if model.state == .denied {
                    PillButton(title: "Apri Impostazioni", systemImage: "gear", tint: Theme.led) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                HStack(spacing: 14) {
                    PillButton(title: "Reset", systemImage: "arrow.counterclockwise") {
                        model.reset()
                    }
                    MicButton(isListening: model.isListening) { model.toggle() }
                    PillButton(title: "Pitch", systemImage: "slider.vertical.3", tint: Theme.amber) {
                        if let bpm = model.lastBPM { app.sendToPitch(bpm) }
                    }
                    .disabled(model.lastBPM == nil)
                    .opacity(model.lastBPM == nil ? 0.4 : 1)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle("Ascolta")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var displayedBPM: Double? {
        let model = app.listen
        return model.isListening ? (model.reading.bpm ?? model.lastBPM) : model.lastBPM
    }

    private var readoutColor: Color {
        let model = app.listen
        if model.isListening {
            if model.reading.bpm == nil { return .white.opacity(0.35) }
            return model.reading.isStable ? .white : .white.opacity(0.8)
        }
        return model.lastBPM == nil ? .white.opacity(0.35) : .white.opacity(0.7)
    }

    /// RMS lineare → scala in dB da −60 a 0.
    private var levelValue: Double {
        let level = Double(app.listen.reading.level)
        guard level > 0 else { return 0 }
        return max(0, min(1, (20 * log10(level) + 60) / 60))
    }

    private func meterRow(title: String, value: Double, tint: Color) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 84, alignment: .leading)
            MeterBar(value: value, tint: tint)
        }
    }
}

/// Grande pulsante rotondo per avviare/fermare l'ascolto.
struct MicButton: View {
    let isListening: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(isListening ? Theme.led : Color.white.opacity(0.1))
                    .frame(width: 84, height: 84)
                Circle()
                    .stroke(Theme.led.opacity(isListening ? 0.5 : 0.25), lineWidth: 3)
                    .frame(width: 98, height: 98)
                Image(systemName: isListening ? "stop.fill" : "mic.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isListening ? "Ferma ascolto" : "Avvia ascolto")
        .sensoryFeedback(.impact(weight: .medium), trigger: isListening)
    }
}
