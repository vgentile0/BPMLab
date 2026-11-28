import SwiftUI

/// Grande display dei BPM.
struct BPMReadout: View {
    let value: Double?
    var decimals = 1
    var size: CGFloat = 96
    var color: Color = .white

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(value.map { Format.number($0, decimals: decimals) } ?? "—")
                .font(Theme.readoutFont(size))
                .foregroundStyle(color)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text("BPM")
                .font(.system(size: max(13, size * 0.2), weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Barra orizzontale 0...1 (affidabilità, livello).
struct MeterBar: View {
    let value: Double
    var tint: Color = Theme.led
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(tint)
                    .frame(width: geo.size.width * CGFloat(min(1, max(0, value))))
                    .animation(.easeOut(duration: 0.15), value: value)
            }
        }
        .frame(height: height)
    }
}

/// Pannello con sfondo leggermente rialzato.
struct Panel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.panelStroke))
    }
}

/// Pulsante secondario a capsula.
struct PillButton: View {
    let title: String
    let systemImage: String
    var tint: Color = .white
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(Theme.panel, in: Capsule())
                .overlay(Capsule().stroke(Theme.panelStroke))
        }
        .buttonStyle(.plain)
        .foregroundStyle(tint)
    }
}

/// Piccola etichetta di stato con pallino colorato.
struct StatusChip: View {
    let text: String
    var color: Color = .secondary

    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Theme.panel, in: Capsule())
    }
}
