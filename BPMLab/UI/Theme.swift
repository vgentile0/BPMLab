import SwiftUI

enum Theme {
    static let background = Color(red: 0.04, green: 0.04, blue: 0.05)
    static let panel = Color.white.opacity(0.06)
    static let panelStroke = Color.white.opacity(0.08)
    /// Rosso "LED" dei giradischi.
    static let led = Color(red: 1.0, green: 0.27, blue: 0.2)
    /// Verde della spia quartz lock.
    static let lock = Color(red: 0.25, green: 0.9, blue: 0.45)
    static let amber = Color(red: 1.0, green: 0.72, blue: 0.25)

    static func readoutFont(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded).monospacedDigit()
    }
}

enum Format {
    /// Numeri con il punto decimale, come sui display delle console.
    static func number(_ value: Double, decimals: Int) -> String {
        String(format: "%.\(decimals)f", value)
    }

    /// Fino a due decimali, senza zeri finali: 124, 126.5, 123.75.
    static func compact(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    static func signed(_ value: Double, decimals: Int) -> String {
        let rounded = (value * pow(10, Double(decimals))).rounded() / pow(10, Double(decimals))
        if rounded == 0 { return number(0, decimals: decimals) }
        return String(format: "%+.\(decimals)f", rounded)
    }
}
