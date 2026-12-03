# To-do

Rule R8: write the tasks here after planning, mark `[~]` while working on one
and `[x]` as soon as it is done and verified. A new session continues from the
first task that is not done.

## Now: Session 19 (2026-12-03)

Request: "update the logs and push the code current state".

Tasks:
- [x] Update the logs (DEVELOPMENT_LOG Session 19, TODO, MEMORY)
- [x] Privacy scan of every changed and new file (nothing found)
- [x] Commit with the repo's noreply identity; push to branch `sessions-16-18` (commit 9c42073)
- [x] Report to the owner; offer to merge into `main`
- [x] Merge into `main` (owner: "merge to main"): fast-forward, pushed

- [x] Install the latest build on the iPhone (over USB; launch refused while locked)
- [x] Capability report pulled: the 17e has no Camera Control [S-49]
- [x] Owner: move the warnings just above the zoom buttons (D-115); tests; installed over USB
- [x] Owner: quality note only for 5 s after a zoom change, on the open dial (D-116); tests
- [x] Install that build over USB (installed; launch refused while the phone was locked)
- [x] Owner: quality note above the open dial, not under the finger (D-116); 84/84 tests
- [x] Install that build: installed and launched over USB
- [x] Push to `main` (owner: "push the code to main for now")

## Now: Session 21, first App Store build (2026-12-03)

Request: "push to github main. Prepare for first app store build. build it i will
upload to appstore connect"

- [x] Release checklist: all fine except Mongolian (4/110 + 0/3 permission texts; owner's pass)
- [x] Version 1.0, build 1 (D-119); fixed the Release build (previews in `#if DEBUG`, L-19)
- [x] Archived and exported: `build/Export/DollyVertigoff.ipa`, App Store signing checked
- [x] Docs (R7): DECISIONS, PLAN Stage 8, LOG, MEMORY, rule E3, CLAUDE.md build commands
- [x] Commit and push to `main` (privacy scan clean; the design PNG carries only Google's C2PA AI-content label)
- [x] Report: where the files are, how to upload, what App Store Connect still needs

## Done

### Session 20 (done 2026-12-03)

Request: the Photos "limited access" alert appears on every launch; fix it.

- [x] Find the cause (iOS alert on first library read per launch; gallery reads at launch since D-110)
- [x] Add `PHPhotoLibraryPreventAutomaticLimitedAccessAlert` via `Config/DollyVertigoff-Info.plist` (D-117); build; key checked in the built app
- [x] Docs: DECISIONS, SOURCES, ARCHITECTURE, LOG, MEMORY
- [x] App icon from the owner's Gemini design: layers cut, `AppIcon.icon` written, rendered with ictool, set as the app icon (D-118); build checked
- [x] Docs: DECISIONS, ARCHITECTURE, PLAN, LOG, MEMORY (incl. L-18)
- [x] Install on the iPhone: Photos fix (D-117) and icon (D-118): installed and launched over USB
- [x] Owner: symbol smaller (scale 0.85, wider margins); rendered, installed

### Session 18, Stage 6 (done 2026-12-03, except the install)

Request: "do next stage" → Stage 6 (PLAN). 6.2 (Lock Screen / Control Center
launch, an extra app-extension target) needs the owner first, as the plan says;
6.5 (smart assist) was agreed as optional and "only after the core works", and
the core is not yet checked on the device. Both asked as Q-40 and Q-41; the
rest is built now.

Tasks:
- [x] Asked Q-40 (Lock Screen launch extension) and Q-41 (smart assist now?) in OPEN_QUESTIONS
- [x] 6.1 Volume buttons and Camera Control press start and stop a take (onCameraCaptureEvent; no system click in the take)
- [x] 6.1 Camera Control controls where the phone has it: zoom slider (edits the marker being set), Start/End picker, duration slider; off during a take
- [x] 6.3 First-use tips (TipKit, in order): zoom dial, Start/End, more controls
- [x] 6.4 Haptics on idle-only events (countdown ticks, take saved, marker and option changes); never during a take
- [x] 6.4 Accessibility: Large Content Viewer on fixed-size controls; Reduce Motion; VoiceOver check; accessibility audit UI test
- [x] 6.4 Landscape: confirm the iPad landscape layout (CameraLayout tests)
- [x] Strings, build, all tests (87/87); code-review skill (L-15); fixed G-01 to G-06
- [x] Docs (R7): DECISIONS, PLAN, ARCHITECTURE, LOG, MEMORY, OPEN_QUESTIONS, AUDIT_LOG, SOURCES
- [ ] Install on the iPhone; capability report: does the 17e support Camera Control? (BLOCKED: phone unavailable; run the install commands in CLAUDE.md/LOG when it is reachable)
- [x] Report to the owner

### Session 17 (done 2026-12-03)

Request: "do it", the owner's go-ahead for the suggestions in the last reply.
Read as: (h) Q-39 answered with the recommendation: cap the selfie camera at the
back camera's 6×; (i) start Stage 5 (gallery of past takes). Not pushing to
GitHub without an explicit yes (E4).

Tasks:
- [x] (h) Record the Q-39 answer (D-109); cap the selfie camera at the back camera's recommended maximum
- [x] (i) TakeGallery store: the app's takes that still exist in Photos, newest first, plus a thumbnail
- [x] (i) Last-take thumbnail in the bottom band's left slot (47 pt circle, like the screenshot)
- [x] (i) Gallery viewer: full screen, swipe between takes, looping playback, view-only (D-055)
- [x] (i) Strings, tests (ordering, zoom cap math), build, full test run
- [x] Code-review skill on the changes (L-15); fix findings (B-01 to B-06)
- [x] Docs: DECISIONS, PLAN, ARCHITECTURE, LOG, MEMORY, OPEN_QUESTIONS, AUDIT_LOG, SOURCES
- [x] Install on the iPhone; capability report: selfie cameras 1–6×
- [x] Report to the owner

### Session 16 requests (done 2026-12-03)

Requests, in the order the owner sent them:
- (a) Zoom dial cut off; it should end at the video's bottom. The Start/End pill
  overlaps the video; it should sit well below it with padding. Copy the stock
  Camera app's bottom (two screenshots).
- (b) While a card is open, hide the other bottom controls (shutter, warnings).
- (c) Same font size in every card; labels and options correctly aligned.
- (d) Check every earlier request was implemented; code audit (dead code, unused
  code from abandoned decisions, secrets, security holes, Apple guidelines,
  readability, loops, conditions, deadlocks, switches); best-practice audit
  method and trustworthy skills; run them; every iPhone and iPad screen size.
- (e) Audit log; update decisions, architecture, memory for everything so far;
  rules R7 (update all docs) and R8 (this to-do list).
- (f) Cap the maximum zoom; where does the stock Camera app stop zooming? No
  100× digital zoom on the iPhone 17e.
- (g) Short guide text from the start and end zoom: step toward or away from
  the subject.

Tasks:
- [x] (e) Add rules R7 and R8 to DEVELOPMENT_RULES.md and CLAUDE.md; create this file
- [x] (a) Bottom-anchored layout model `CameraLayout` measured from the screenshot, with tests
- [x] (a) Camera screen placed from the layout; status bar hidden like the reference
- [x] (b) Bottom controls hidden while a card is open
- [x] (c) One font set for all cards; options snap to columns; dot no longer shifts text
- [x] (a, c) Fix from snapshots: dial tick number under the "1×" value; hyphenated long labels
- [x] (d) Layout check on every iPhone and iPad size (layout tests: 38 screens)
- [x] (f) Find the stock Camera app's zoom limit (SDK + Apple specs) and cap the zoom
- [x] (g) Step toward / step away guide text
- [x] (d) Requirements review: every earlier request against the app (results go in AUDIT_LOG)
- [x] (d) Audit, automated: warnings, static analyzer, Thread Sanitizer, secret scan, privacy manifest, dead-code scan (fixed A-01 frame-grab hang, A-02 double take, removed aspectLabel, renamed island leftovers)
- [x] (d) Audit, built-in review skills: security review (no findings), code review (8 findings), manual read of the risky code
- [x] (d) Fix the audit findings A-01 to A-14; 76/76 unit tests, 1/1 UI test
- [x] (e) Write docs/AUDIT_LOG.md
- [x] (e) Update DECISIONS, ARCHITECTURE, MEMORY, PLAN, DEVELOPMENT_LOG, SOURCES, OPEN_QUESTIONS (Q-39)
- [x] Install on the owner's iPhone and launch; capability report pulled (back camera 1–6×)
- [x] Report to the owner
