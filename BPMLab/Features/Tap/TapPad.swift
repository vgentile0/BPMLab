import SwiftUI
import UIKit

/// UIKit tap surface: uses the real touch event timestamp (more precise than
/// the moment SwiftUI runs the gesture) and does the flash and haptic without
/// going through SwiftUI's update cycle.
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
        accessibilityLabel = "Tap tempo pad"
        accessibilityTraits = .allowsDirectInteraction
        haptic.prepare()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        flashView.frame = bounds
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // Several fingers in the same event count as a single tap.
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
