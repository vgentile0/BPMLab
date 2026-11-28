import Foundation

/// Generatore pseudo-casuale deterministico (LCG), così i test sono ripetibili.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }

    /// Valore uniforme in [-1, 1).
    mutating func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 11) / Double(UInt64(1) << 53) * 2 - 1
    }
}

/// Segnali sintetici: cassa in quattro, hi-hat in levare, breakbeat, rumore.
enum TestSignals {
    static func kick(sampleRate: Double) -> [Float] {
        let length = Int(0.3 * sampleRate)
        var out = [Float](repeating: 0, count: length)
        var phase = 0.0
        for i in 0..<length {
            let t = Double(i) / sampleRate
            let frequency = 45 + 110 * exp(-t / 0.03)
            phase += 2 * Double.pi * frequency / sampleRate
            out[i] = Float(sin(phase) * exp(-t / 0.12))
        }
        return out
    }

    /// Rumore "derivato" (spettro spostato sugli acuti) con decadimento esponenziale.
    static func noiseHit(sampleRate: Double, seconds: Double, decay: Double, rng: inout SeededRandom) -> [Float] {
        let length = Int(seconds * sampleRate)
        var out = [Float](repeating: 0, count: length)
        var previous = 0.0
        for i in 0..<length {
            let x = rng.next()
            out[i] = Float((x - previous) * exp(-Double(i) / (decay * sampleRate)))
            previous = x
        }
        return out
    }

    static func add(_ sound: [Float], at position: Int, gain: Float, into out: inout [Float]) {
        guard position >= 0, position < out.count else { return }
        let end = min(out.count, position + sound.count)
        for i in position..<end { out[i] += gain * sound[i - position] }
    }

    static func fourOnTheFloor(bpm: Double, seconds: Double, sampleRate: Double = 48_000,
                               offbeatHats: Bool = true, noise: Float = 0.02, seed: UInt64 = 1) -> [Float] {
        var rng = SeededRandom(seed: seed)
        var out = [Float](repeating: 0, count: Int(seconds * sampleRate))
        let kickSound = kick(sampleRate: sampleRate)
        let hat = noiseHit(sampleRate: sampleRate, seconds: 0.08, decay: 0.02, rng: &rng)
        let period = 60 / bpm
        var beat = 0
        while Double(beat) * period < seconds {
            let t = Double(beat) * period
            add(kickSound, at: Int(t * sampleRate), gain: 0.8, into: &out)
            if offbeatHats {
                add(hat, at: Int((t + period / 2) * sampleRate), gain: 0.3, into: &out)
            }
            beat += 1
        }
        for i in 0..<out.count { out[i] += noise * Float(rng.next()) }
        return out
    }

    /// Drum & bass: cassa su 1 e 3½, rullante su 2 e 4, hi-hat in ottavi.
    static func breakbeat(bpm: Double, seconds: Double, sampleRate: Double = 48_000, seed: UInt64 = 2) -> [Float] {
        var rng = SeededRandom(seed: seed)
        var out = [Float](repeating: 0, count: Int(seconds * sampleRate))
        let kickSound = kick(sampleRate: sampleRate)
        let snare = noiseHit(sampleRate: sampleRate, seconds: 0.2, decay: 0.05, rng: &rng)
        let hat = noiseHit(sampleRate: sampleRate, seconds: 0.05, decay: 0.01, rng: &rng)
        let period = 60 / bpm
        var bar = 0.0
        while bar < seconds {
            for beat in [0.0, 2.5] { add(kickSound, at: Int((bar + beat * period) * sampleRate), gain: 0.8, into: &out) }
            for beat in [1.0, 3.0] { add(snare, at: Int((bar + beat * period) * sampleRate), gain: 0.6, into: &out) }
            for eighth in 0..<8 { add(hat, at: Int((bar + Double(eighth) * period / 2) * sampleRate), gain: 0.2, into: &out) }
            bar += 4 * period
        }
        for i in 0..<out.count { out[i] += 0.02 * Float(rng.next()) }
        return out
    }

    static func whiteNoise(seconds: Double, sampleRate: Double = 48_000, amplitude: Float = 0.05, seed: UInt64 = 3) -> [Float] {
        var rng = SeededRandom(seed: seed)
        return (0..<Int(seconds * sampleRate)).map { _ in amplitude * Float(rng.next()) }
    }

    /// Passa il segnale all'analizzatore a blocchi, come farebbe il microfono.
    static func analyze(_ signal: [Float], sampleRate: Double, range: TempoRange, chunk: Int = 2048) -> BPMReading {
        let analyzer = BPMAnalyzer(sampleRate: sampleRate, range: range)
        var reading = BPMReading.empty
        var start = 0
        while start < signal.count {
            let end = min(signal.count, start + chunk)
            reading = analyzer.process(Array(signal[start..<end]))
            start = end
        }
        return reading
    }
}
