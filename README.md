# BPM Lab

iPhone app (SwiftUI, iOS 17+) for DJs, with three tools:

| Tab | What it does |
|---|---|
| **Listen** | Detects the BPM of the track playing through the microphone, with confidence and stability indicators |
| **Tap** | Calculates the BPM from taps on the pad (with haptics and uncertainty in ±BPM) |
| **Pitch** | Simulates a turntable pitch fader (±8 / ±10 / ±16 % range) and shows the resulting BPM in real time |

From Listen and Tap, a button sends the measured value to the pitch simulator as the "original BPM".

## Installing on iPhone

You need a Mac with Xcode and a free Apple Account: open `BPMLab.xcodeproj`, choose your Team under signing and press ▶ with the iPhone connected.

👉 **Full step-by-step guide: [INSTALL.md](INSTALL.md)**

## How microphone detection works

**In short:** the app looks for how often the "attacks" (kick, hi-hats) repeat in the music.

**In a bit more detail:**

1. **Onsets** – every ~5 ms it computes the spectrum (1024-sample FFT) and measures how much energy has increased since the previous instant (*log spectral flux*). The low band, where the kick lives, counts double.
2. **Autocorrelation** – over a sliding 8 s window it compares the onset curve with a time-shifted copy of itself: the shift that matches best is the beat period.
3. **Coarse estimate** – for each candidate BPM (0.1 steps) it sums the autocorrelation at ½, 1, 2, 3 and 4 periods and picks the best.
4. **Fine estimate** – it finds the peaks at 1…32 periods, interpolates them with a parabola and derives the period by least squares. It's like measuring 32 beats instead of one: the error is divided by 32.
5. **Stabilisation** – it shows the median of the last 5 reliable estimates; "Stable" appears when they agree within ±0.15 BPM.

On synthetic tests (house, techno, DnB, hip-hop, simulating microphone, reverb and crowd noise) the error is below 0.05 BPM after 4 seconds of listening and below 0.01 BPM with a full window (8 s). With real music in a club expect somewhat less precise values: that's what the stability indicator is for.

### BPM range

Half and double tempo (87 or 174?) are mathematically indistinguishable, so you pick an octave:

| Range | Typical genres |
|---|---|
| 70–140 | downtempo, slow hip-hop, reggaeton |
| **80–160** (default) | house, tech house, techno, hip-hop, dubstep |
| 90–180 | drum & bass, jungle, footwork |
| 100–200 | hardcore, fast hardstyle |

### Tips

- Hold the phone close to the speaker, away from crowd voices.
- When the track changes, press **Reset** to start again from scratch right away.
- The audio session doesn't interrupt other apps, so you can also try it with a track playing on the same iPhone.

## Pitch simulator

- **Resulting BPM** = original BPM × (1 + pitch / 100).
- The fader can be dragged from anywhere (it doesn't jump); near zero there is a detent with haptic feedback, and the indicator turns green like a quartz lock.
- Fine buttons ±0.01 and ±0.1 % (hold to repeat).
- **Target BPM**: type the BPM you want to reach and the fader moves there as you type, switching to a wider range if necessary. Changing the original BPM keeps you on target; touching the fader or the fine buttons leaves target mode.
- **Original BPM** updates the result live while you type, too.
- Also shows the key shift in semitones without key lock.
- The ⚙︎ icon reverses the fader direction (default: + at the bottom, as on Technics decks).

## Tests

The core (FFT, BPM detection, tap tempo, pitch maths) is pure Swift with no iOS dependencies:

```bash
swift test
```

## Structure

```
BPMLab/
├── App/            entry point, shared state, tab bar
├── Core/           algorithms (testable with swift test)
├── Audio/          microphone capture with AVAudioEngine
├── Features/
│   ├── Listen/     Listen tab
│   ├── Tap/        Tap tab
│   └── Pitch/      Pitch tab and fader
└── UI/             theme and shared components
Tests/BPMCoreTests/ tests with synthetic signals
```
