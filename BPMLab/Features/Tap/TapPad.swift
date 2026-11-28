import SwiftUI
import UIKit

/// Superficie di tap in UIKit: usa il timestamp reale dell'evento touch
/// (più preciso dell'istante in cui SwiftUI esegue il gesto) e fa il flash
/// e la vibrazione senza passare dal ciclo di aggiornamento di SwiftUI.
struct TapPad: UIViewRepresentable {
    var flashColor: UIColor
    var onTap: (TimeInterval) -> Void

    func makeUIView(context: Context) -> TapPadView {
        let view = TapPadView()
        view.onTap = onTap
        view.flashColor = flashColor
        return view
    }

    func updateUIView(_ view: TapPadView, context: Context) {
        view.onTap = onTap
        view.flashColor = flashColor
    }
}

final class TapPadView: UIView {
    var onTap: ((TimeInterval) -> Void)?
    var flashColor: UIColor = .systemRed {
        didSet { flashView.backgroundColor = flashColor }
    }

    private let flashView = UIView()
    private let haptic = UIImpactFeedbackGenerator(style: .rigid)

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        layer.cornerRadius = 28
        layer.cornerCurve = .continuous
        clipsToBounds = true
        flashView.backgroundColor = flashColor
        flashView.alpha = 0
        flashView.isUserInteractionEnabled = false
        addSubview(flashView)
        isAccessibilityElement = true
        accessibilityLabel = "Pad tap tempo"
        accessibilityTraits = .allowsDirectInteraction
        haptic.prepare()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) non supportato")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        flashView.frame = bounds
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // Più dita nello stesso evento contano come un solo tocco.
        guard let time = touches.map(\.timestamp).min() else { return }
        onTap?(time)
        haptic.impactOccurred()
        haptic.prepare()
        flashView.layer.removeAllAnimations()
        flashView.alpha = 0.45
        UIView.animate(withDuration: 0.28, delay: 0,
                       options: [.curveEaseOut, .allowUserInteraction, .beginFromCurrentState]) {
            self.flashView.alpha = 0
        }
    }
}
