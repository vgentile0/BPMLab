# BPM Lab

App iPhone (SwiftUI, iOS 17+) per DJ, con tre strumenti:

| Scheda | Cosa fa |
|---|---|
| **Ascolta** | Rileva i BPM della traccia in riproduzione dal microfono, con indicatore di affidabilità e di stabilità |
| **Tap** | Calcola i BPM dai tocchi sul pad (con vibrazione e incertezza in ±BPM) |
| **Pitch** | Simula il pitch fader di un giradischi (scala ±8 / ±10 / ±16 %) e calcola in tempo reale i BPM risultanti |

Da Ascolta e Tap un tasto manda il valore misurato al simulatore di pitch come "BPM originali".

## Installazione su iPhone

Serve un Mac con **Xcode 16 o successivo**.

1. Apri `BPMLab.xcodeproj`.
2. Seleziona il target **BPMLab** › *Signing & Capabilities* › scegli il tuo **Team** (va bene anche un Apple ID gratuito).
3. Se Xcode segnala che il Bundle Identifier è già in uso, cambia `it.vincenzo.bpmlab` con uno tuo.
4. Collega l'iPhone, attiva *Impostazioni › Privacy e sicurezza › Modalità sviluppatore*, selezionalo come destinazione e premi **Run** (⌘R).
5. Al primo avvio di Ascolta concedi l'accesso al microfono.

Con un Apple ID gratuito l'app installata dura 7 giorni: poi basta rilanciarla da Xcode.

In alternativa al progetto incluso: `brew install xcodegen && xcodegen generate` (usa `project.yml`).

## Come funziona il rilevamento dal microfono

**In breve:** l'app cerca ogni quanto si ripetono gli "attacchi" (cassa, hi-hat) nella musica.

**Un po' più nel dettaglio:**

1. **Onset** – ogni ~5 ms calcola lo spettro (FFT da 1024 campioni) e misura quanto è aumentata l'energia rispetto all'istante prima (*log spectral flux*). La banda bassa, dove sta la cassa, pesa il doppio.
2. **Autocorrelazione** – su una finestra mobile di 8 s confronta la curva degli onset con sé stessa spostata nel tempo: lo spostamento che la fa combaciare meglio è il periodo del beat.
3. **Stima grossolana** – per ogni BPM candidato (passo 0,1) somma l'autocorrelazione a ½, 1, 2, 3 e 4 periodi e sceglie il migliore.
4. **Stima fine** – cerca i picchi a 1…32 periodi, li interpola con una parabola e ricava il periodo con i minimi quadrati. È come misurare 32 battute invece di una: l'errore si divide per 32.
5. **Stabilizzazione** – mostra la mediana delle ultime 5 stime affidabili; "Stabile" quando coincidono entro ±0,15 BPM.

Sui test sintetici (house, techno, DnB, hip-hop, simulando microfono, riverbero e rumore di folla) l'errore è sotto 0,05 BPM dopo 4 secondi di ascolto e sotto 0,01 BPM a finestra piena (8 s). Con musica reale in un locale aspettati valori un po' meno precisi: per questo c'è l'indicatore di stabilità.

### Intervallo BPM

Metà e doppio tempo (87 o 174?) sono matematicamente indistinguibili, quindi si sceglie un'ottava:

| Intervallo | Generi tipici |
|---|---|
| 70–140 | downtempo, hip-hop lento, reggaeton |
| **80–160** (predefinito) | house, tech house, techno, hip-hop, dubstep |
| 90–180 | drum & bass, jungle, footwork |
| 100–200 | hardcore, hardstyle veloce |

### Consigli

- Avvicina il telefono alla cassa, lontano dalle voci del pubblico.
- Quando cambia traccia premi **Reset** per ripartire subito da zero.
- La sessione audio non interrompe le altre app, quindi puoi provare anche con una traccia che suona dallo stesso iPhone.

## Simulatore di pitch

- **BPM risultanti** = BPM originali × (1 + pitch / 100).
- Il fader si trascina da qualunque punto (non salta); vicino allo zero c'è una tacca con vibrazione, la spia diventa verde come il quartz lock.
- Tasti fini ±0,01 e ±0,1 % (tenendoli premuti si ripetono).
- **BPM obiettivo**: inserisci i BPM a cui vuoi arrivare e l'app calcola il pitch necessario, passando a una scala più ampia se serve.
- Mostra anche lo spostamento di tonalità in semitoni senza key lock.
- Dall'icona ⚙︎ si inverte la direzione del fader (predefinito: + in basso, come sui Technics).

## Test

Il core (FFT, rilevamento BPM, tap tempo, calcoli di pitch) è Swift puro, senza dipendenze da iOS:

```bash
swift test
```

## Struttura

```
BPMLab/
├── App/            avvio, stato condiviso, tab bar
├── Core/           algoritmi (testabili con swift test)
├── Audio/          cattura microfono con AVAudioEngine
├── Features/
│   ├── Listen/     scheda Ascolta
│   ├── Tap/        scheda Tap
│   └── Pitch/      scheda Pitch e fader
└── UI/             tema e componenti comuni
Tests/BPMCoreTests/ test con segnali sintetici
```
