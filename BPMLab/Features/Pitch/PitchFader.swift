import SwiftUI

/// Pitch fader verticale stile giradischi.
///
/// Il trascinamento è relativo (si può partire da qualunque punto della corsa,
/// il cursore non salta). Vicino allo zero c'è un piccolo "scatto" con
/// vibrazione, come la tacca centrale dei fader analogici.
struct PitchFader: View {
    @Binding var pitch: Double
    let range: PitchRange
    let plusAtBottom: Bool

    @State private var dragOrigin: Double?

    private let capHeight: CGFloat = 44
    private let slotX: CGFloat = 70

    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height
            let travel = max(1, height - capHeight)

            ZStack(alignment: .topLeading) {
                FaderScale(range: range, plusAtBottom: plusAtBottom, capHeight: capHeight,
                           slotX: slotX, isAtZero: pitch == 0)

                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.black)
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.white.opacity(0.12)))
                    .frame(width: 8, height: travel)
                    .position(x: slotX, y: height / 2)

                FaderCap(isAtZero: pitch == 0)
                    .frame(width: 44, height: capHeight)
                    .position(x: slotX, y: capCenter(travel: travel))
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(travel: travel))
        }
        .frame(width: 96)
        .sensoryFeedback(trigger: pitch == 0) { _, atZero in
            atZero ? .impact(weight: .medium) : nil
        }
        .sensoryFeedback(trigger: abs(pitch) >= range.percent) { _, atLimit in
            atLimit ? .impact(weight: .heavy) : nil
        }
        .accessibilityElement()
        .accessibilityLabel("Pitch")
        .accessibilityValue("\(Format.signed(pitch, decimals: 2)) percento")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: pitch = PitchMath.clamp(pitch + 0.1, to: range)
            case .decrement: pitch = PitchMath.clamp(pitch - 0.1, to: range)
            @unknown default: break
            }
        }
    }

    /// Posizione verticale del centro del cursore (0 = in alto).
    private func capCenter(travel: CGFloat) -> CGFloat {
        let normalized = pitch / range.percent          // −1 … +1
        let t = plusAtBottom ? (normalized + 1) / 2 : (1 - normalized) / 2
        return capHeight / 2 + CGFloat(t) * travel
    }

    private func dragGesture(travel: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let origin = dragOrigin ?? pitch
                if dragOrigin == nil { dragOrigin = pitch }
                let direction: Double = plusAtBottom ? 1 : -1
                let delta = Double(value.translation.height / travel) * 2 * range.percent * direction
                var newPitch = PitchMath.clamp(origin + delta, to: range)
                if abs(newPitch) < range.percent * 0.012 { newPitch = 0 }   // tacca centrale
                pitch = (newPitch * 100).rounded() / 100
            }
            .onEnded { _ in dragOrigin = nil }
    }
}

/// Tacche ed etichette della scala.
private struct FaderScale: View {
    let range: PitchRange
    let plusAtBottom: Bool
    let capHeight: CGFloat
    let slotX: CGFloat
    let isAtZero: Bool

    var body: some View {
        Canvas { context, size in
            let travel = size.height - capHeight
            let limit = range.rawValue
            for value in stride(from: -limit, through: limit, by: 1) {
                let normalized = Double(value) / Double(limit)
                let t = plusAtBottom ? (normalized + 1) / 2 : (1 - normalized) / 2
                let y = capHeight / 2 + CGFloat(t) * travel
                let isLabeled = value % range.labelStep == 0
                let length: CGFloat = isLabeled ? 14 : 7

                var tick = Path()
                tick.move(to: CGPoint(x: slotX - 25 - length, y: y))
                tick.addLine(to: CGPoint(x: slotX - 25, y: y))
                let tickColor: Color = value == 0 ? (isAtZero ? Theme.lock : .white) : .white.opacity(isLabeled ? 0.6 : 0.3)
                context.stroke(tick, with: .color(tickColor), lineWidth: value == 0 ? 2 : 1)

                if isLabeled {
                    let label = value == 0 ? "0" : (value > 0 ? "+\(value)" : "\(value)")
                    let color: Color = value == 0 ? (isAtZero ? Theme.lock : .white) : .white.opacity(0.6)
                    let text = Text(label)
                        .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(color)
                    context.draw(text, at: CGPoint(x: slotX - 43, y: y), anchor: .trailing)
                }
            }
        }
    }
}

/// Cursore del fader, con la riga centrale come sui giradischi.
private struct FaderCap: View {
    let isAtZero: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(
                    LinearGradient(colors: [Color(white: 0.42), Color(white: 0.2)],
                                   startPoint: .top, endPoint: .bottom)
                )
                .shadow(color: .black.opacity(0.6), radius: 6, y: 3)
            VStack(spacing: 5) {
                ForEach(0..<3) { _ in
                    Rectangle().fill(Color.black.opacity(0.35)).frame(height: 1)
                }
            }
            .padding(.horizontal, 6)
            Rectangle()
                .fill(isAtZero ? Theme.lock : Theme.led)
                .frame(height: 2)
        }
    }
}
