# Dolly Vertigoff: agent instructions

A native iPhone and iPad app (SwiftUI + AVFoundation) that records short dolly-zoom
("vertigo effect") videos. Free, every feature unlocked, no accounts, no ads,
no tracking. English only (D-128).

## Read before doing anything, in this order

1. `docs/TODO.md`: unfinished tasks. Continue from the first one not done (R8)
2. `docs/MEMORY.md`: current state, key facts, lessons, next step
3. `docs/DEVELOPMENT_RULES.md`: binding rules (R1–R9 come from the owner)
4. The newest entry in `docs/DEVELOPMENT_LOG.md`, including its "Open items"
5. `docs/OPEN_QUESTIONS.md`: do not build anything that depends on an open question
6. `docs/PLAN.md`: the stage you are working in
7. As needed: `docs/ARCHITECTURE.md`, `docs/DECISIONS.md`, `docs/AUDIT_LOG.md`,
   `docs/RESEARCH.md`, `docs/SOURCES.md`, `docs/APP_STORE.md` (listing text, review notes)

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
- **R5:** English only (D-128; Mongolian was dropped by the owner on
  2026-12-03). Every user-facing string in the String Catalog with a comment.
- **R6:** work only inside this directory. Leave sibling projects alone.
- **R7:** after every change, update every relevant doc (log, decisions,
  architecture, memory, open questions, plan, audit log, to-do), not only the log.
- **R8:** after planning, write the tasks to `docs/TODO.md`; mark each one done
  as soon as it is finished, so the next session resumes where this one stopped.
- **R9:** the owner's name may appear in the repository; never their email, phone
  number, device or Mac IDs, the Mac's name or network details (D-169).

## Build and test

```sh
xcodebuild test -project DollyVertigoff.xcodeproj -scheme DollyVertigoff \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

App Store build (D-119): raise `CURRENT_PROJECT_VERSION` for each upload, then

```sh
xcodebuild archive -project DollyVertigoff.xcodeproj -scheme DollyVertigoff -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "build/Archives/DollyVertigoff.xcarchive" -allowProvisioningUpdates
xcodebuild -exportArchive -archivePath "build/Archives/DollyVertigoff.xcarchive" \
  -exportOptionsPlist Config/ExportOptions-AppStore.plist -exportPath build/Export -allowProvisioningUpdates
```

- New files go under `DollyVertigoff/`, `DollyVertigoffTests/` or
  `DollyVertigoffUITests/`. These are synchronized folders, so do not edit
  `project.pbxproj` to add files.
- Camera features need a **physical iPhone**. The Simulator has no camera.
- Zero compiler warnings. Do not call anything done without build or test
  evidence (E3).
