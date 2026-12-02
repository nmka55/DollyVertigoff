# Dolly Vertigoff: agent instructions

A native iPhone and iPad app (SwiftUI + AVFoundation) that records short dolly-zoom
("vertigo effect") videos. Free, every feature unlocked, no accounts, no ads,
no tracking. English and Mongolian.

## Read before doing anything, in this order

1. `docs/MEMORY.md`: current state, key facts, lessons, next step
2. `docs/DEVELOPMENT_RULES.md`: binding rules (R1–R6 come from the owner)
3. The newest entry in `docs/DEVELOPMENT_LOG.md`, including its "Open items"
4. `docs/OPEN_QUESTIONS.md`: do not build anything that depends on an open question
5. `docs/PLAN.md`: the stage you are working in
6. As needed: `docs/ARCHITECTURE.md`, `docs/DECISIONS.md`, `docs/RESEARCH.md`, `docs/SOURCES.md`

## The rules in brief (the full text in DEVELOPMENT_RULES.md wins)

- **R1:** do not assume facts or requirements. If something is unclear, ask
  the owner and record the question. Save every research source in
  `docs/SOURCES.md`.
- **R2:** after every decision or change, update `DEVELOPMENT_LOG.md` (what,
  why it was there, how it was fixed, why this fix, how to avoid it) and
  `DECISIONS.md`. Never silently override a past decision.
- **R3:** follow Apple's HIG, App Review Guidelines, and privacy rules (keep
  the privacy manifest accurate).
- **R4:** Apple frameworks and standard UI only. No third-party dependencies
  without owner approval.
- **R5:** every user-facing string in English and Mongolian. Language chosen
  on first launch.
- **R6:** work only inside this directory. Leave sibling projects alone.

## Build and test

```sh
xcodebuild test -project DollyVertigoff.xcodeproj -scheme DollyVertigoff \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

- New files go under `DollyVertigoff/` or `DollyVertigoffTests/`. These are
  synchronized folders, so do not edit `project.pbxproj` to add files.
- Camera features need a **physical iPhone**. The Simulator has no camera.
- Zero compiler warnings. Do not call anything done without build or test
  evidence (E3).
