# Dolly Vertigoff

A free iPhone and iPad app for recording short **dolly-zoom** ("vertigo effect") videos. You pick a lens, a zoom range, a direction, and a duration. On capture, the app zooms automatically over the chosen duration while you walk toward or away from your subject, paced by progress bars on both sides of the screen. Every feature is free. English and Mongolian.

**Status:** Stage 0 (project setup). See [`docs/PLAN.md`](docs/PLAN.md).

## Requirements

- Xcode 27.2 (iOS 27.2 SDK)
- A physical iPhone for anything camera-related. The Simulator has no camera.

## Build and test

```sh
xcodebuild test -project DollyVertigoff.xcodeproj -scheme DollyVertigoff \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Documentation

| | |
|---|---|
| [`CLAUDE.md`](CLAUDE.md) | Start here (for AI agents and humans) |
| [`docs/MEMORY.md`](docs/MEMORY.md) | Current state and key facts |
| [`docs/DEVELOPMENT_RULES.md`](docs/DEVELOPMENT_RULES.md) | Binding rules |
| [`docs/PLAN.md`](docs/PLAN.md) | Staged plan |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Code structure |
| [`docs/RESEARCH.md`](docs/RESEARCH.md) | Dolly zoom, competitor, iOS camera APIs, Apple guidelines |
| [`docs/SOURCES.md`](docs/SOURCES.md) | Source registry |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Decision log |
| [`docs/DEVELOPMENT_LOG.md`](docs/DEVELOPMENT_LOG.md) | Change history, fixes, open items |
| [`docs/OPEN_QUESTIONS.md`](docs/OPEN_QUESTIONS.md) | Questions for the owner |

## License

[PolyForm Noncommercial License 1.0.0](LICENSE.md). You may use, copy, change and share this code for **non-commercial** purposes, such as personal use, study, research, hobby projects, and charities, schools or public bodies. **Commercial use is not allowed.** This is a source-available license, not an OSI "open source" license.

Required Notice: Copyright 2026 nmka55 (https://github.com/nmka55)
