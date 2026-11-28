import XCTest
@testable import BPMCore

final class TapTempoTests: XCTestCase {
    func testSteadyTaps() {
        var tempo = TapTempo()
        for i in 0..<8 { tempo.tap(at: 100 + Double(i) * 0.5) }
        XCTAssertEqual(tempo.bpm ?? 0, 120, accuracy: 1e-6)
        XCTAssertEqual(tempo.uncertainty ?? 1, 0, accuracy: 1e-6)
    }

    func testJitterAveragesOut() {
        var tempo = TapTempo()
        let period = 60.0 / 126
        let jitter = [0.012, -0.018, 0.005, 0.02, -0.01, -0.004, 0.015, -0.02, 0.008, -0.006, 0.0, 0.011, -0.013, 0.004, -0.009, 0.017]
        for (i, j) in jitter.enumerated() { tempo.tap(at: 50 + Double(i) * period + j) }
        XCTAssertEqual(tempo.bpm ?? 0, 126, accuracy: 0.5)
        XCTAssertNotNil(tempo.uncertainty)
    }

    func testPauseStartsNewMeasure() {
        var tempo = TapTempo()
        for i in 0..<4 { tempo.tap(at: Double(i) * 0.5) }
        let restarted = tempo.tap(at: 10)
        XCTAssertTrue(restarted)
        XCTAssertEqual(tempo.count, 1)
        XCTAssertNil(tempo.bpm)
        tempo.tap(at: 10.4)
        XCTAssertEqual(tempo.bpm ?? 0, 150, accuracy: 1e-6)
    }

    func testTempoChangeRestarts() {
        var tempo = TapTempo()
        for i in 0..<4 { tempo.tap(at: Double(i) * 0.5) }   // 120
        tempo.tap(at: 1.5 + 0.3)                           // intervallo molto più corto
        XCTAssertEqual(tempo.count, 2)
        XCTAssertEqual(tempo.bpm ?? 0, 200, accuracy: 1e-6)
    }

    func testIgnoresDoubleTouch() {
        var tempo = TapTempo()
        tempo.tap(at: 1.0)
        tempo.tap(at: 1.02)
        XCTAssertEqual(tempo.count, 1)
    }
}

final class PitchMathTests: XCTestCase {
    func testResultingBPM() {
        XCTAssertEqual(PitchMath.resultingBPM(original: 124, pitchPercent: 2), 126.48, accuracy: 1e-9)
        XCTAssertEqual(PitchMath.resultingBPM(original: 128, pitchPercent: -8), 117.76, accuracy: 1e-9)
        XCTAssertEqual(PitchMath.resultingBPM(original: 120, pitchPercent: 0), 120, accuracy: 1e-9)
    }

    func testPitchNeeded() {
        XCTAssertEqual(PitchMath.pitchPercent(from: 124, to: 126), 1.6129, accuracy: 1e-4)
        XCTAssertEqual(PitchMath.pitchPercent(from: 0, to: 126), 0)
    }

    func testSemitones() {
        XCTAssertEqual(PitchMath.semitones(forPitchPercent: 5.9463), 1, accuracy: 1e-3)
        XCTAssertEqual(PitchMath.semitones(forPitchPercent: 0), 0, accuracy: 1e-12)
    }

    func testClampAndRanges() {
        XCTAssertEqual(PitchMath.clamp(12, to: .eight), 8)
        XCTAssertEqual(PitchMath.clamp(-20, to: .sixteen), -16)
        XCTAssertEqual(PitchMath.smallestRange(containing: 7.9), .eight)
        XCTAssertEqual(PitchMath.smallestRange(containing: -9.5), .ten)
        XCTAssertEqual(PitchMath.smallestRange(containing: 12), .sixteen)
        XCTAssertNil(PitchMath.smallestRange(containing: 20))
    }
}
