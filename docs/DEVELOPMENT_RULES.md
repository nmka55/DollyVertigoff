# Development Rules

These rules bind every contributor, human or AI. R1–R6 come directly from the
owner (2026-12-02); R7 and R8 were added by the owner on 2026-12-03. The rest are engineering rules that put them into
practice. If a rule conflicts with an owner instruction, ask. Do not pick one
yourself.

---

## R1. Do not assume facts or requirements. Ask. Save sources.

*(Owner rule 1)*

- If a requirement is unclear, incomplete, or open to more than one reading,
  **ask the owner** before building on it. Add the question to
  `docs/OPEN_QUESTIONS.md` with context, the options, and your
  recommendation.
- Do not fill gaps from memory. This applies to API behaviour, device
  capabilities (lens multipliers, formats, torch), guideline wording, dates,
  prices, and translations.
- Label every claim in the docs:
  - `[S-xx]`: verified against a source in `docs/SOURCES.md`
  - **Derived**: computed from cited facts; show the derivation
  - **Inference**: reasoning not yet verified; say what would verify it
  - **Unverified**: seen only in a summary or partial read
  - **Owner**: stated by the owner; record it in `DECISIONS.md`
- Every piece of research is saved: add the source to `docs/SOURCES.md`, put
  the findings in `docs/RESEARCH.md`, and record failed fetches as well.
- Prefer primary sources: Apple documentation, the installed SDK headers, and
  Apple's guidelines. Read Apple's JS-rendered pages through the DocC JSON
  route described in `SOURCES.md`.
- An unanswered question **blocks only the work that depends on it**. Keep
  working on everything else, and do not build the blocked part on a guess.

## R2. Log every decision and change so it is never undone or repeated

*(Owner rule 2)*

After **every** decision and **every** change:

1. Append an entry to `docs/DEVELOPMENT_LOG.md` using the template at the top
   of that file.
2. If something was decided, add or update a row in `docs/DECISIONS.md` in
   the **same change**.
3. When fixing a mistake or bug, the log entry **must** say:
   - **What** was wrong, and how it showed up
   - **Why it was there in the first place** (root cause, not symptom)
   - **How** it was fixed (files and approach)
   - **Why this fix**, and which alternatives were rejected
   - **How to avoid repeating it**. Add it to "Lessons" in `docs/MEMORY.md`
     if it applies beyond this one fix.
4. **Before changing behaviour**, search `DECISIONS.md` and the log for that
   area. A decision can only be reversed by a new decision that names the one
   it supersedes and says why. Never silently override an earlier decision.
5. Before starting a multi-part request, write every part into the log or
   `OPEN_QUESTIONS.md` first, so a session that ends early leaves nothing
   only in the conversation.
6. Keep `docs/MEMORY.md` current: state, next step, lessons.

## R3. Follow Apple's official development and distribution guidelines

*(Owner rule 4)*

- **Human Interface Guidelines** for every screen. The rules most relevant to
  this app are in RESEARCH §7: privacy prompts, onboarding, launch screen,
  sheets, Camera Control.
- **App Review Guidelines** before each release (RESEARCH §7.5). Re-read the
  sections marked "summary only" word for word before Stage 8.
- **Privacy:**
  - Ask for camera, microphone, and Photos access only when needed, using
    purpose strings in the HIG style.
  - Keep `PrivacyInfo.xcprivacy` accurate. Add a required-reason entry in
    the same change that first uses that API (UserDefaults → `CA92.1`, disk
    space → `E174.1`, file metadata → `C617.1`).
  - No tracking, no analytics, no third-party SDKs (D-002, D-003).
  - Photos access is **add-only** unless a feature truly needs to read the
    library.
- **Public APIs only** (2.5.1). No private APIs or undocumented
  `UserDefaults` keys (for example `AppleLanguages`) without an owner
  decision.
- A submitted build has **no placeholder text** (2.1). The Stage 0
  placeholder screen must be gone before any TestFlight or App Store build.
- `ITSAppUsesNonExemptEncryption = NO` stays correct only while the app has
  no networking or custom encryption. Re-check it if either is added.

## R4. Use Apple's native frameworks and UI elements

*(Owner rule 5)*

- **Frameworks:** SwiftUI, AVFoundation, AVKit, Photos/PhotosUI, CoreMedia,
  Observation, TipKit, os (`Logger`), Swift Testing / XCTest. UIKit only
  where SwiftUI has no equivalent. The known case is hosting
  `AVCaptureVideoPreviewLayer` [S-11].
- **UI:** standard controls (`Button`, `Picker`, `Toggle`, `Slider`,
  `Stepper`, `Menu`, `Form`, `.sheet` with `presentationDetents`,
  `ShareLink`, `VideoPlayer`, `ContentUnavailableView`), SF Symbols, system
  fonts and colours, Dynamic Type, and the system Liquid Glass styling that
  standard components get automatically. Do not rebuild a system control by
  hand.
- **No third-party dependencies** (Swift packages, CocoaPods, binaries)
  without owner approval recorded in `DECISIONS.md`.
- **Accessibility:** every control has a VoiceOver label in both languages.
  Layouts work at large Dynamic Type sizes. Respect Reduce Motion where the
  UI animates (the recorded effect itself is the user's content).

## R5. English and Mongolian, chosen on first launch

*(Owner rule 6)*

- Every user-facing string lives in `Localizable.xcstrings`, or
  `InfoPlist.xcstrings` for purpose strings and the display name. Each one
  has a **translator comment** explaining where it appears and what it
  means, because the owner's translation pass depends on that context
  (D-048).
- No hard-coded user-facing text. The only exception is the brand name,
  written with `Text(verbatim:)` (D-007).
- On first launch the user picks English or Монгол before anything else
  (D-004). The choice can be changed later in the app's own Settings
  (D-028). How the switch works is settled by the Stage 1 spike
  (RESEARCH §8).
- **Translation workflow (D-048):** agents write English only. The owner
  translates all Mongolian at the end with Google Gemini. Agents do not add
  Mongolian, except the few strings needed to test language switching,
  which stay `needs_review`. Never mark agent text as `translated`.
- **Applying the language (D-057):** apply `.interfaceLocale()` at the root of
  **every** `.sheet` and `.fullScreenCover`, because an open sheet keeps its old
  locale otherwise (L-7). Strings built outside views use
  `LocalizedStringResource(…, locale: settings.interfaceLocale)`, not plain
  `String(localized:)`, which has no input for the in-app choice.
- Test every screen in both languages. Mongolian text is often longer, so
  check truncation.

## R6. Leave other projects alone

*(Owner instruction, 2026-12-02)*

- Work only inside `PERSONAL_PROJECTS/DollyVertigoff/`. Do not read, modify,
  or copy from sibling projects (the owner's other apps) unless the owner asks.

## R7. Keep every relevant document current, after every change

*(Owner instruction, 2026-12-03: "make it dev rule. to make sure update the log
and other relevant docs .md files")*

After each change or decision, before moving on, update **every** document it
touches, not only the log:

| Document | Update when |
|---|---|
| `DEVELOPMENT_LOG.md` | always (R2) |
| `DECISIONS.md` | anything was decided, changed, or superseded |
| `ARCHITECTURE.md` | a file, type, data flow, or layout rule was added, removed, or renamed |
| `MEMORY.md` | the current state, next step, or a lesson changed |
| `OPEN_QUESTIONS.md` | a question was raised or answered |
| `PLAN.md` | a stage's scope or status changed |
| `SOURCES.md` / `RESEARCH.md` | anything was looked up |
| `AUDIT_LOG.md` | an audit ran, or an audit finding was fixed |
| `TODO.md` | a task started or finished (R8) |

A change is not done until its documents are. If a session ends early, the
documents must already describe what happened.

## R8. Plan, then keep a to-do list on disk and tick it off as you go

*(Owner instruction, 2026-12-03: "after planning, make a todo list, after
completing each task mark it as done, so if the model token limit has reached
on the next 5hour refresh it would pick up where it left off")*

- After planning a request, write its tasks to `docs/TODO.md` **before**
  starting work: one line per task, in order, with the request it comes from.
- Mark a task done (`[x]`) **as soon as** it is finished and verified, in the
  same step. Mark the task being worked on with `[~]`.
- A new session reads `docs/TODO.md` first and continues from the first task
  that is not done. It does not start over and does not redo finished tasks.
- When every task of a request is done, move that request's list to the
  "Done" section with its date, so the file stays short.

---

## Engineering rules

### E1. Camera code

- Query the device. **Never hard-code** lens multipliers, switch-over
  factors, formats, frame rates, codecs, or torch availability (D-015).
- All capture work runs in the `CaptureService` actor, never on the main
  thread (D-013, [S-11]).
- Call `lockForConfiguration()` before changing device settings. Check
  `isXSupported` or `isXAvailable` before setting anything. Handle failures
  as user-visible states.
- Handle session interruptions (calls, Split View, other apps using the
  camera), runtime errors, and system pressure (thermal).
- Camera behaviour can **only** be verified on a physical iPhone. The
  Simulator has no camera [S-11]. Log each device test with the device model,
  iOS version, settings, and result.

### E2. Code quality

- Swift 6 language mode with strict concurrency. Build settings (D-011):
  MainActor default isolation and approachable concurrency.
- **Zero compiler warnings** in our code.
- Pure domain logic (zoom profile, distance formatting) is plain Swift
  with no AVFoundation dependency, and has unit tests.
- No force unwraps or `try!` in production paths unless there is a proven
  invariant with a comment explaining it.
- Use `os.Logger` for diagnostics. Never log user content.

### E3. Verification before "done"

- Never call a task complete without evidence: a successful build, passing
  tests, or a device result. State what was verified **and what was not**.
- Before any release build, and whenever previews or `#if DEBUG` code change,
  also build the **Release** configuration (L-19: it had never been built, and
  the first archive failed):
  ```
  xcodebuild build -project DollyVertigoff.xcodeproj -scheme DollyVertigoff \
    -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
  ```
- Before handing over: build for the iOS Simulator and run the unit tests:
  ```
  xcodebuild test -project DollyVertigoff.xcodeproj -scheme DollyVertigoff \
    -destination 'platform=iOS Simulator,name=iPhone 17'
  ```

### E4. Version control

- Keep changes small and self-contained.
- Commit and push only when the owner asks.
- Never commit secrets, signing certificates, or `xcuserdata`.
