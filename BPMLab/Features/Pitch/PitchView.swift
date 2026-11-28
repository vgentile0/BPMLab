import SwiftUI

struct PitchView: View {
    @Environment(AppModel.self) private var app

    private enum Field: Hashable { case original, target }
    @FocusState private var focus: Field?
    @State private var originalText = ""
    @State private var targetText = ""

    var body: some View {
        @Bindable var model = app.pitch

        NavigationStack {
            VStack(spacing: 14) {
                Picker("Scala", selection: $model.range) {
                    ForEach(PitchRange.allCases) { range in
                        Text(range.label).tag(range)
                    }
                }
                .pickerStyle(.segmented)

                HStack(alignment: .top, spacing: 10) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            resultPanel(model)
                            pitchPanel(model)
                            originalPanel(model)
                            targetPanel(model)
                        }
                        .padding(.bottom, 8)
                    }
                    .scrollIndicators(.hidden)
                    .scrollDismissesKeyboard(.interactively)

                    PitchFader(pitch: $model.pitch, range: model.range, plusAtBottom: model.plusAtBottom)
                        .frame(maxHeight: .infinity)
                        .padding(.vertical, 4)
                }

                fineControls(model)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle("Pitch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Toggle("Più (+) in basso, stile Technics", isOn: $model.plusAtBottom)
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Fine") { focus = nil }
                }
            }
        }
        .onAppear { originalText = Format.compact(app.pitch.originalBPM) }
        .onChange(of: app.pitch.originalBPM) { _, newValue in
            if focus != .original { originalText = Format.compact(newValue) }
        }
        .onChange(of: originalText) { _, text in
            // Aggiorna i risultati mentre si scrive.
            guard focus == .original, let value = Self.parse(text), value >= 1, value <= 400 else { return }
            app.pitch.originalBPM = value
        }
        .onChange(of: focus) { _, newFocus in
            if newFocus != .original { originalText = Format.compact(app.pitch.originalBPM) }
        }
    }

    // MARK: - Pannelli

    private func resultPanel(_ model: PitchModel) -> some View {
        Panel {
            VStack(alignment: .leading, spacing: 2) {
                caption("BPM RISULTANTI")
                Text(Format.number(model.resultingBPM, decimals: 2))
                    .font(Theme.readoutFont(50))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Text("Δ \(Format.signed(model.deltaBPM, decimals: 2)) BPM")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func pitchPanel(_ model: PitchModel) -> some View {
        Panel {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    caption("PITCH")
                    Spacer()
                    if model.pitch == 0 {
                        Text("● 0")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Theme.lock)
                    }
                }
                Text("\(Format.signed(model.pitch, decimals: 2)) %")
                    .font(Theme.readoutFont(32))
                    .foregroundStyle(model.pitch == 0 ? Theme.lock : Theme.led)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("Tonalità \(Format.signed(model.semitones, decimals: 2)) semitoni senza key lock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func originalPanel(_ model: PitchModel) -> some View {
        Panel {
            VStack(alignment: .leading, spacing: 8) {
                caption("BPM ORIGINALI")
                TextField("124", text: $originalText)
                    .keyboardType(.decimalPad)
                    .focused($focus, equals: .original)
                    .font(Theme.readoutFont(28))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))

                let detected = app.listen.lastBPM
                let tapped = app.tap.bpm
                if detected != nil || tapped != nil {
                    HStack(spacing: 8) {
                        if let detected {
                            importButton(value: detected, systemImage: "mic.fill")
                        }
                        if let tapped {
                            importButton(value: tapped, systemImage: "hand.tap.fill")
                        }
                    }
                }
            }
        }
    }

    private func targetPanel(_ model: PitchModel) -> some View {
        Panel {
            VStack(alignment: .leading, spacing: 8) {
                caption("BPM OBIETTIVO")
                HStack(spacing: 8) {
                    TextField("es. 126", text: $targetText)
                        .keyboardType(.decimalPad)
                        .focused($focus, equals: .target)
                        .font(Theme.readoutFont(22))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
                    Button("Imposta") {
                        if let target = Self.parse(targetText) {
                            model.match(target: target)
                            focus = nil
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.led)
                    .disabled(targetInfo(model) == nil || targetInfo(model)?.fits == false)
                }
                if let info = targetInfo(model) {
                    Text(info.text)
                        .font(.caption)
                        .foregroundStyle(info.color)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func fineControls(_ model: PitchModel) -> some View {
        HStack(spacing: 8) {
            nudgeButton("−0.1", delta: -0.1, model: model)
            nudgeButton("−0.01", delta: -0.01, model: model)
            Button {
                model.resetPitch()
            } label: {
                Text("0")
                    .font(.headline.monospacedDigit())
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background((model.pitch == 0 ? Theme.lock : Theme.led).opacity(0.25), in: Capsule())
                    .foregroundStyle(model.pitch == 0 ? Theme.lock : .white)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Azzera pitch")
            nudgeButton("+0.01", delta: 0.01, model: model)
            nudgeButton("+0.1", delta: 0.1, model: model)
        }
    }

    // MARK: - Elementi

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .tracking(1)
            .foregroundStyle(.secondary)
    }

    private func importButton(value: Double, systemImage: String) -> some View {
        Button {
            app.pitch.originalBPM = (value * 100).rounded() / 100
            focus = nil
        } label: {
            Label(Format.number(value, decimals: 1), systemImage: systemImage)
                .font(.caption.weight(.semibold).monospacedDigit())
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Theme.amber.opacity(0.18), in: Capsule())
                .foregroundStyle(Theme.amber)
        }
        .buttonStyle(.plain)
    }

    private func nudgeButton(_ title: String, delta: Double, model: PitchModel) -> some View {
        Button {
            model.nudge(by: delta)
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Theme.panel, in: Capsule())
                .overlay(Capsule().stroke(Theme.panelStroke))
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
    }

    private struct TargetInfo {
        let text: String
        let color: Color
        let fits: Bool
    }

    private func targetInfo(_ model: PitchModel) -> TargetInfo? {
        guard let target = Self.parse(targetText), target > 0 else { return nil }
        let needed = PitchMath.pitchPercent(from: model.originalBPM, to: target)
        let neededText = "Serve \(Format.signed(needed, decimals: 2)) %"
        guard let fitting = PitchMath.smallestRange(containing: needed) else {
            return TargetInfo(text: "\(neededText): oltre ±16%, non raggiungibile", color: Theme.led, fits: false)
        }
        if fitting.percent > model.range.percent {
            return TargetInfo(text: "\(neededText): passa a \(fitting.label)", color: Theme.amber, fits: true)
        }
        return TargetInfo(text: neededText, color: .secondary, fits: true)
    }

    /// Accetta sia la virgola sia il punto come separatore decimale.
    static func parse(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(cleaned), value.isFinite else { return nil }
        return value
    }
}
