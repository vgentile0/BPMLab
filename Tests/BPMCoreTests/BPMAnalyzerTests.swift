import XCTest
@testable import BPMCore

final class FFTTests: XCTestCase {
    func testMatchesNaiveDFT() {
        let n = 64
        var rng = SeededRandom(seed: 7)
        let input = (0..<n).map { _ in Float(rng.next()) }
        var re = input
        var im = [Float](repeating: 0, count: n)
        FFT(size: n).forward(real: &re, imag: &im)

        for k in 0..<n {
            var sr = 0.0, si = 0.0
            for t in 0..<n {
                let angle = -2 * Double.pi * Double(k * t) / Double(n)
                sr += Double(input[t]) * cos(angle)
                si += Double(input[t]) * sin(angle)
            }
            XCTAssertEqual(Double(re[k]), sr, accuracy: 1e-3)
            XCTAssertEqual(Double(im[k]), si, accuracy: 1e-3)
        }
    }
}

final class BPMAnalyzerTests: XCTestCase {
    func testHouseTempos() {
        for bpm in [118.0, 124.0, 126.5, 133.3] {
            let signal = TestSignals.fourOnTheFloor(bpm: bpm, seconds: 12)
            let reading = TestSignals.analyze(signal, sampleRate: 48_000, range: .standard)
            XCTAssertEqual(reading.bpm ?? 0, bpm, accuracy: 0.05, "expected \(bpm)")
            XCTAssertTrue(reading.isStable, "reading not stable for \(bpm)")
        }
    }

    func testWorksAt44100() {
        let signal = TestSignals.fourOnTheFloor(bpm: 128, seconds: 12, sampleRate: 44_100)
        let reading = TestSignals.analyze(signal, sampleRate: 44_100, range: .standard)
        XCTAssertEqual(reading.bpm ?? 0, 128, accuracy: 0.05)
    }

    func testKickOnly() {
        let signal = TestSignals.fourOnTheFloor(bpm: 122, seconds: 12, offbeatHats: false)
        let reading = TestSignals.analyze(signal, sampleRate: 48_000, range: .standard)
        XCTAssertEqual(reading.bpm ?? 0, 122, accuracy: 0.05)
    }

    func testRangeSelectsOctave() {
        let signal = TestSignals.breakbeat(bpm: 174, seconds: 12)
        let dnb = TestSignals.analyze(signal, sampleRate: 48_000, range: TempoRange(lower: 90))
        XCTAssertEqual(dnb.bpm ?? 0, 174, accuracy: 0.1)
        let halfTime = TestSignals.analyze(signal, sampleRate: 48_000, range: .standard)
        XCTAssertEqual(halfTime.bpm ?? 0, 87, accuracy: 0.1)
    }

    func testSilenceGivesNoTempo() {
        let silence = [Float](repeating: 0, count: 48_000 * 10)
        let reading = TestSignals.analyze(silence, sampleRate: 48_000, range: .standard)
        XCTAssertNil(reading.bpm)
        XCTAssertTrue(reading.isTooQuiet)
    }

    func testNoiseGivesNoTempo() {
        let noise = TestSignals.whiteNoise(seconds: 10)
        let reading = TestSignals.analyze(noise, sampleRate: 48_000, range: .standard)
        XCTAssertNil(reading.bpm)
        XCTAssertLessThan(reading.confidence, BPMAnalyzer.confidenceThreshold)
    }

    func testNeedsMinimumAudio() {
        let signal = TestSignals.fourOnTheFloor(bpm: 124, seconds: 2)
        let reading = TestSignals.analyze(signal, sampleRate: 48_000, range: .standard)
        XCTAssertNil(reading.bpm)
    }
}
