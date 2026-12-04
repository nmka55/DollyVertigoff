# Dolly Vertigoff

A free iPhone and iPad app that records **dolly-zoom** ("vertigo effect") videos automatically. Set where the zoom starts and ends, tap record and walk toward or away from your subject: the app zooms smoothly over the take, so the subject keeps its size while the background stretches or shrinks behind it. Every feature is free, with no ads, no account and no data collection. English.

**Status:** build 1.0 (3) for TestFlight public testing. See [`docs/PLAN.md`](docs/PLAN.md).

## Features

- Start and End zoom, a 1–20 s duration, and a 3, 5 or 10 s countdown with beeps
- An even zoom speed from the first frame to the last, with draining bars to pace the walk
- Rule of Thirds and Golden Ratio guides; with stabilization off, an outline or a see-through copy of the first frame
- Pro controls: format (resolution, frame rate, color, codec), focus, exposure, white balance, stabilization (strongest by default)
- Lens choice and lens switching on iPhones with more than one back camera
- Camera Control (iPhone 16 and later) and the volume buttons as the shutter
- Every take saved to Photos, a preview after recording, and a gallery of past takes
- A camera screen measured to match Apple's Camera app

## Requirements

- iPhone or iPad with iOS / iPadOS 26 or later
- Xcode 27.2 (iOS 27.2 SDK) to build
- A physical iPhone for anything camera-related. The Simulator has no camera.

## Build and test

```sh
xcodebuild test -project DollyVertigoff.xcodeproj -scheme DollyVertigoff \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

The App Store archive steps are in [`CLAUDE.md`](CLAUDE.md).

## Privacy

No network code, no accounts, no analytics. Settings stay on the device; takes go to the Photos library. [Privacy policy](https://nmka55.github.io/DollyVertigoff/privacy.html).

## Documentation

| | |
|---|---|
| [`CLAUDE.md`](CLAUDE.md) | Start here (for AI agents and humans) |
| [`docs/TODO.md`](docs/TODO.md) | Unfinished tasks |
| [`docs/MEMORY.md`](docs/MEMORY.md) | Current state and key facts |
| [`docs/DEVELOPMENT_RULES.md`](docs/DEVELOPMENT_RULES.md) | Binding rules |
| [`docs/PLAN.md`](docs/PLAN.md) | Staged plan |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Code structure |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Decision log |
| [`docs/AUDIT_LOG.md`](docs/AUDIT_LOG.md) | Code audits and their findings |
| [`docs/DEVELOPMENT_LOG.md`](docs/DEVELOPMENT_LOG.md) | Change history, fixes, open items |
| [`docs/OPEN_QUESTIONS.md`](docs/OPEN_QUESTIONS.md) | Questions for the owner |
| [`docs/RESEARCH.md`](docs/RESEARCH.md) | Dolly zoom, iOS camera APIs, Apple guidelines |
| [`docs/SOURCES.md`](docs/SOURCES.md) | Source registry |

## License

[PolyForm Noncommercial License 1.0.0](LICENSE.md). You may use, copy, change and share this code for **non-commercial** purposes, such as personal use, study, research, hobby projects, and charities, schools or public bodies. **Commercial use is not allowed.** This is a source-available license, not an OSI "open source" license.

Required Notice: Copyright 2026 nmka55 (https://github.com/nmka55)
