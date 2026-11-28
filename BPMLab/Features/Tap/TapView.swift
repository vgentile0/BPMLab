import SwiftUI
import UIKit

struct TapView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let model = app.tap

        NavigationStack {
            VStack(spacing: 16) {
                BPMReadout(value: model.bpm, decimals: 1, size: 96,
                           color: model.bpm == nil ? .white.opacity(0.35) : .white)
                    .animation(.snappy, value: model.bpm)
                    .padding(.top, 8)

                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    Text(model.statusText(now: ProcessInfo.processInfo.systemUptime))
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(Theme.panel)
                        .overlay(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .stroke(Theme.led.opacity(0.35), lineWidth: 1.5)
                        )
                    VStack(spacing: 10) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 44, weight: .semibold))
                            .foregroundStyle(Theme.led)
                        Text("TAP IN TIME")
                            .font(.system(.headline, design: .rounded).weight(.heavy))
                            .tracking(2)
                        Text("multiple fingers work too")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .allowsHitTesting(false)

                    TapPad(flashColor: UIColor(Theme.led)) { time in
                        model.tap(at: time)
                    }
                }
                .frame(maxHeight: .infinity)

                HStack(spacing: 14) {
                    PillButton(title: "Reset", systemImage: "arrow.counterclockwise") {
                        model.reset()
                    }
                    PillButton(title: "Send to Pitch", systemImage: "slider.vertical.3", tint: Theme.amber) {
                        if let bpm = model.bpm { app.sendToPitch(bpm) }
                    }
                    .disabled(model.bpm == nil)
                    .opacity(model.bpm == nil ? 0.4 : 1)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle("Tap tempo")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
