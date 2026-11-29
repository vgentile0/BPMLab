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
                Picker("Range", selection: $model.range) {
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
                        Toggle("Plus (+) at the bottom, Technics style", isOn: $model.plusAtBottom)
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focus = nil }
                }
            }
        }
        .onAppear {
            originalText = Format.compact(app.pitch.originalBPM)
            targetText = app.pitch.target.map(Format.compact) ?? ""
        }
        .onChange(of: app.pitch.originalBPM) { _, newValue in
            if focus != .original { originalText = Format.compact(newValue) }
        }
        .onChange(of: originalText) { _, text in
            // Update the results while typing.
            guard focus == .original, let value = Self.parse(text), value >= 1, value <= 400 else { return }
            app.pitch.originalBPM = value
        }
        .onChange(of: targetText) { _, text in
            // The fader follows the target while typing: no button to press.
            guard focus == .target else { return }
            app.pitch.target = Self.parse(text)
        }
        .onChange(of: app.pitch.target) { _, newTarget in
            // Touching the fader or the fine buttons ends target mode.
            if newTarget == nil && focus != .target { targetText = "" }
        }
        .onChange(of: focus) { _, newFocus in
            if newFocus != .original { originalText = Format.compact(app.pitch.originalBPM) }
            if newFocus != .target && app.pitch.target == nil { targetText = "" }
        }
    }

    // MARK: - Panels

    private func resultPanel(_ model: PitchModel) -> some View {
        Panel {
            VStack(alignment: .leading, spacing: 2) {
                caption("RESULTING BPM")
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
                Text("Key \(Format.signed(model.semitones, decimals: 2)) semitones without key lock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func originalPanel(_ model: PitchModel) -> some View {
        Panel {
            VStack(alignment: .leading, spacing: 8) {
                caption("ORIGINAL BPM")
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
                caption("TARGET BPM")
                HStack(spacing: 8) {
                    TextField("e.g. 126", text: $targetText)
                        .keyboardType(.decimalPad)
                        .focused($focus, equals: .target)
                        .font(Theme.readoutFont(22))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
                    if !targetText.isEmpty {
                        Button {
                            targetText = ""
                            model.target = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear target")
                    }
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
            .accessibilityLabel("Reset pitch")
            nudgeButton("+0.01", delta: 0.01, model: model)
            nudgeButton("+0.1", delta: 0.1, model: model)
        }
    }

    // MARK: - Elements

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
    }

    private func targetInfo(_ model: PitchModel) -> TargetInfo? {
        guard let needed = model.pitchNeededForTarget else { return nil }
        let neededText = "\(Format.signed(needed, decimals: 2)) %"
        guard let fitting = PitchMath.smallestRange(containing: needed) else {
            return TargetInfo(text: "Needs \(neededText): beyond ±16%, out of reach", color: Theme.led)
        }
        if fitting.percent > model.range.percent {
            return TargetInfo(text: "Needs \(neededText): switch to \(fitting.label)", color: Theme.amber)
        }
        return TargetInfo(text: "On target · pitch \(neededText)", color: Theme.lock)
    }

    /// Accepts both comma and dot as the decimal separator.
    static func parse(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(cleaned), value.isFinite else { return nil }
        return value
    }
}
