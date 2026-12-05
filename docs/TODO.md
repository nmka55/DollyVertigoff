# To-do

Rule R8: write the tasks here after planning, mark `[~]` while working on one
and `[x]` as soon as it is done and verified. A new session continues from the
first task that is not done.

## Open now (2026-12-05)

Version 1.0 is live on the App Store (https://apps.apple.com/app/id6842334896). Everything below "Done" is
closed. Still open, all of it optional or waiting:

- [ ] Owner: revoke the App Store Connect API key when it is no longer needed
- [ ] Owner's questions for a later version: Q-43 (open from the Lock Screen and the Action button), Q-44 (smart assist), Q-45 (field of view with automatic stabilization)
- [ ] Needs an iPhone with more than one back camera: check the Lens card, Lens Switching and N-08 (Camera Control zoom labels)
- [ ] When users or App Review write: answer them (paste the message in a new session)

## Done

### Session 52, docs brought up to date, old branch deleted (2026-12-05)

Owner: "make sure the repo memory, logs are up to date, reflected every decision, change,
recent events", then "1. delete branch. 2. yes".

- [x] Branch `sessions-16-18` deleted on GitHub and locally (merged in Session 19, nothing of its own); `gh-pages` kept (D-170)
- [x] To-do list: every stale box closed with its reason; leftovers in "Open now"; finished sessions under "Done", newest first (D-170)
- [x] Decisions D-168 (App Store listing through the API), D-169 and rule R9 (personal information), D-170
- [x] Memory, plan, architecture, rules, CLAUDE.md, log
- [x] Scan, commit, push

### Session 51, live, README, privacy scan (2026-12-05)

- [x] App Store link in the README; mascot removed from the top; looping GIF under "How to film one" (D-166)
- [x] Privacy scan of the whole repository and history: clean (`docs/AUDIT_LOG.md`)
- [x] License explained to the owner (D-095)
- [x] Apple's App Store badge at the top of the README, trademark credit at the bottom (D-167)
- [x] Docs, push

### Session 50, submitted and sealed (2026-12-05)

- [x] Final App Store Connect check: Waiting for Review, build 4, listing matches the docs
- [x] Docs, push, tag `v1.0-submitted`
- [x] Owner: revoke the App Store Connect API key when it is no longer needed (moved to "Open now")
- [x] If App Review writes: answer it (paste the message in the next session) (closed: approved, no message reached this project)
- [x] After approval: live on the App Store (checked 2026-12-05, Session 51)

### Session 48, sealed for App Store review (2026-12-05)

- [x] Metadata check of every image and video; the owner keeps everything (D-165)
- [x] Build 4 matches the code (no app change since the archive)
- [x] `docs/APP_STORE.md`: listing text and review notes for build 4
- [x] Commit, push, tag `v1.0-build4`
- [x] Listing read through the API (Session 49); checklist in `docs/APP_STORE.md`
- [x] App Store Connect: build 4 attached (owner), description and review notes replaced (API), copyright full name
- [x] Submitted for review: Waiting for Review (2026-12-04 16:02 UTC), checked through the API
- [x] Owner: revoke the API key when it is no longer needed (moved to "Open now")

### Session 47, folder layout (2026-12-05)

- [x] Answer: good practice, code vs media, prefixes, Config
- [x] `Design/` → `assets/`, `Marketing/` → `tools/` (D-164), references updated
- [x] Tools compile, app builds, links resolve
- [x] `tools/README.md` explains each tool
- [x] Pushed (Session 48)

### Session 46, README and push (2026-12-05)

- [x] README: graphics, plain English, dolly zoom links, internal doc links
- [x] Docs checked and updated (architecture, sources, open questions, plan, memory, log)
- [x] Push to `main`
- [x] Q-49 answered: everything stays (D-165)

### Session 45b, Audit 12 (2026-12-05)

Owner: "Then do another code analysis checking all the things i told from previous sessions".

- [x] Requirements since Audit 11 (Sessions 44–45) against the code
- [x] Warnings (Debug, Release), static analyzer, Thread Sanitizer
- [x] Secrets and personal data: tree, whole git history, media
- [x] Privacy manifest, Info.plist, private APIs, network code, DEBUG code absent from Release
- [x] iOS 26: every API available (compiler), no deprecated calls
- [x] Dead code and leftovers
- [x] Readability: long functions, nesting, file sizes
- [x] Comments follow D-156 (new code too)
- [x] Apple rules: HIG (tap targets, Large Content Viewer, Reduce Motion, VoiceOver) for the new screens
- [x] Manual read: concurrency in the new code
- [x] Security review; code review (high) over the whole app
- [x] Fix findings AB-01 to AB-06; full tests 109/109, Release build, installed; docs; commit and push

### Session 45, How to Film, gallery swipe, design files, Audit 12 (2026-12-04)

- [x] ChatGPT prompts for the mascot and four videos
- [x] "?" button and How to Film page; intro uses the same steps (D-160)
- [x] The owner's four videos re-encoded into `Resources/HowTo/`
- [x] Fix: swipes on the video turn the page (intro too)
- [x] Swipe down closes the past-takes viewer (D-161)
- [x] Design files in `Design/` with a README (D-162)
- [x] Full tests 109/109, Release build, installed on the 17e
- [x] Commit and push
- [x] Audit 12 (same checklist as Audits 1, 6, 11) and its fixes (done in Session 45b)

### Session 44, App Store screenshots and preview (2026-12-04)

- [x] Check Apple's screenshot and preview rules (S-54); raise the price-word and trademark risks
- [x] Eight screenshots × iPhone 6.9", iPhone 6.3", iPad 13" (D-158)
- [x] App preview, iPhone, 25.4 s, from the owner's screen recording
- [x] Product page header (3840 × 1646) and search result image (3840 × 2560), D-159
- [x] Owner: upload the screenshots (only those, D-162) in App Store Connect (done: 8 iPhone, 8 iPad, checked through the API in Session 50)
- [x] Build 1.0 (4) archived and in the Organizer; privacy page republished (owner: "yes build4, and yes republish")
- [x] Owner: upload build 4 (Distribute App → App Store Connect) and add it to the TestFlight group (uploaded, approved and live; the TestFlight group was not checked and is no longer needed)

### Session 43, Audit 11 before pushing (2026-12-04)

Owner: "push the code to github update the readme and all the docs", then "do the code
analysis again just like prevous2 times, check for everything i said also check if it has
spagetti code, make sure code is readable, untangled, have simple, short, cohesive comments
etc. Make sure it is complying all the apple guidelines and rules."

- [x] README and ARCHITECTURE brought up to date (Sessions 26–42)
- [x] Requirements since Audit 6 (Sessions 24–42) against the code
- [x] Warnings (Debug, Release), static analyzer, Thread Sanitizer
- [x] Secrets and personal data: tree, git history, media
- [x] Privacy manifest vs. APIs, Info.plist, purpose strings, no network code, DEBUG code absent from Release
- [x] Dead code and leftovers from changed decisions
- [x] Readability: long files and functions, nesting, tangled flow
- [x] Comments: short, simple, one idea each; history and owner quotes out of the code (they live in the docs)
- [x] Apple rules: App Review Guidelines, HIG (tap targets, Dynamic Type, VoiceOver, Reduce Motion), privacy
- [x] Manual read: concurrency, continuations, notifications, timers
- [x] Security review; code review (high) over the whole app
- [x] Fix findings; full tests, Release build, install
- [x] Docs: AUDIT_LOG Audit 11, log, decisions, memory, README, PLAN
- [x] iOS 26: compiler checks (owner chose no iOS 26 Simulator download)
- [x] Commit and push to main (after the audit is green)

### Session 42, panel, haptics, stop wait (2026-12-04)

- [x] Controls panel opens at its tiles every time (D-152)
- [x] Haptics re-allowed at more moments; take log names what turned them off (D-153)
- [x] Debug take log after the preview opens
- [x] Record the owner's answers: ruler ticks and option words kept (D-154)
- [x] Installed on the 17e
- [x] Full tests 107/108 + accessibility UI tests 3/3 on re-run (Simulator failures only); Release build clean
- [x] Build 3 archived, exported, opened in the Organizer
- [x] Owner: upload build 3 (Distribute App → App Store Connect), fill in TestFlight test information (uploaded: valid in App Store Connect, seen in Session 49; the TestFlight details were not checked)
- [x] Republished the `gh-pages` privacy page (Session 45)
- [x] Owner chose to keep the wait after stopping as it is (Q-48, D-155)

### Session 41, haptics after a take (2026-12-04)

- [x] Find why: the allow flag was set before the configuration commit (D-151)
- [x] Set it after every setup commit and after each take; never during a take
- [x] Take log shows the flag at the end of each take
- [x] Installed on the 17e
- [x] Full tests: 107 of 108 passed; the intro screens' accessibility audit failed once, then passed 3 of 3 re-runs (flake, AUDIT_LOG note). Release build passed
- [x] Owner confirmed haptics work after a take; take log: flag still on at the end (recording does not reset it)

### Session 40, the sun slider (2026-12-04)

- [x] Only the sun moves; the track stays (D-150)
- [x] Track shows only while dragging (stock screenshot at rest has none)
- [x] Square and sun at measured sizes (within 1 px)
- [x] Drag limited to ±2 stops like the ruler
- [x] Docs (D-150, log, memory)
- [x] Tests (108 passed), Release build, install on the 17e

### Session 39, content area and labels (2026-12-04)

- [x] ‹ circle always (measured 25 on 31)
- [x] Content inside the ‹ circle's edge and its mirror (60.3 pt inset); measured 210–961 px of 205–965
- [x] Focus / Exposure / White Balance without labels; sliders with their reading only
- [x] FORMAT keeps stock labels; re-measured within 1 px
- [x] Bottom padding 32 pt (home bar); lowest control 47–58 pt above the edge
- [x] Docs (D-149, log, memory)
- [x] Tests (107 passed), Release build, install on the 17e

### Session 38, match the Camera app exactly (2026-12-04)

Owner: white lines like the Camera app's grid; golden ratio as a spiral; "Dont assume the width and color. Take official docs or screenshots and make it exactly the same"; eleven Camera screenshots: card text and options bigger than stock; grid width/colour; exposure ruler; option icon size; title and hint size/colour; back chevron size.

- [x] Screenshots extracted from the transcript (3 px per pt); `measure.swift` reads pixels; candidate fonts rendered at 3× and measured the same way
- [x] Grid: white 40%, 1 pt (fit over 500+ rows, three PNGs) — applied to grid and spiral
- [x] Golden spiral (D-147) fixed: quarter circles turn inward; tests
- [x] Card: title 13 pt +0.7, value 28, options 16, row options 14 medium, row labels 9.5, hint 11 secondary, captions 15, ‹ / × 17 pt in a 35 pt circle (cross always, chevron when pressed), accent (255,213,0), background 31, rim, geometry (title 28.5, button 43.3, value 74.7, options 115, hint 144.5, options in 225 pt slots, rows at 83.5 / 50 / 149 / 60.8)
- [x] Exposure ruler (ticks 20 pt apart, 2×13 pt grey, centre 2×26 pt yellow, fading ends; −2…+2 EV; 1/3 EV per tick not measurable)
- [x] DEBUG `-debugOpenCard` / `-debugPanelTile` to capture my cards; Countdown card matches stock within 1–3 px
- [x] Owner: rows misaligned (slider rows further left) → one inset for every labelled row; FORMAT rows now within 1 px of stock (rendered at 390 pt, 3×)
- [x] Capture the Exposure card and the controls panel on the device when the owner allows (closed: matched from the owner's own screenshots in Sessions 39–40, D-149, D-150)
- [x] Option icons (22 pt) — the app's options are text; decide with the owner whether to use icons (decided: words kept, D-154)
- [x] Docs (D-147, D-148, L-29)
- [x] Tests 107/107 (unit + UI), clean Release build, installed on the 17e

### Session 37, guides: grid by default, outline only without stabilization (2026-12-04)

Owner: "change of plans. clean up the code where matching the outlines on stabilized frames. the current 2 methods will work only when stabilization is off. The default method is display rule of thirds grid or golden ratio. add that to grid button settings, when stabilizaiton is off menu contianing grid and golden ration will also display the outline and transparent frame options. remove the option from settings. all the outline line width, color etc will be defualted to magenta, some px and 1,opacity 0.90. by default the highest stabilization will be on"

- [x] Remove the stabilized-frame matching: missing-zoom correction, DEBUG probe, guide/take frame saving, guide diagnostics
- [x] Guides: Rule of Thirds (default), Golden Ratio; Outline and Transparent Frame only while stabilization is Off (a saved Outline shows as Thirds while stabilized)
- [x] GUIDE tile + card in the controls panel; grid drawn on the preview (also while recording)
- [x] Settings: Frame Guidance and outline color/width/opacity rows removed; style fixed: magenta, thin, 90%
- [x] Default stabilization: the strongest mode the format supports
- [x] Docs; code review S-01 to S-08 (AUDIT_LOG Audit 10), all fixed but S-06 (build 1 never released)
- [x] All tests 102/102 (unit + UI) + clean Release build
- [x] Installed on the 17e; app launched and running
- [x] Owner: check the grid, the Guide card (Outline only with stabilization Off), the camera starts (done: the owner checked them on the phone and asked for the Session 38 changes)
- [x] Owner: confirm "some px and 1" (read as 3 px outline, 1 pt grid lines) (closed without an answer: shipped as read, a 3 px outline; the grid lines were later measured from the Camera app, D-147, D-148)
- [x] Still open from Session 36: stop-delay timings from one normal and one early-stopped take (done: measured in Session 42, kept as it is, D-155)

### Session 35, measure the outline gap (2026-12-03)

- [x] D-141 withdrawn (3.8× enlargement in 4K)
- [x] DEBUG probe: feed vs video vs screen copy at 1–4×; screen copy black; stabilization off: feed = video
- [x] Fix D-142 tried: the feed gets the video's stabilization → **camera did not start**; reverted
- [x] Reverted build installed; camera starts (probe ran)
- [x] Probe with stabilization on: feed stops at 2× (native crop); rule D-143; tests 100/100; installed
- [x] Owner: "kinda correct" but the outline sits a little right and above → measured on Mac (align.swift): stabilized feed at ≥2× is stuck at 2.000× and its centre is at 55.8% across; no stabilization: feed = video at 2× (offset < 2%)
- [x] Owner asked again for a screenshot of the screen: confirmed black (iOS blocks reading the camera layer); only ReplayKit (prompt + red indicator) could
- [x] Probe v3: Off = exact; Standard and Automatic stuck at native crops (Automatic also shifted 7%)
- [x] Stop delay: round button + spinner at once (D-144); timings logged
- [x] Probe v4 (preview-sized feed; Low Latency): waiting for the phone to be unlocked (closed: D-145 ended the probes)
- [x] Owner decides the stabilization default if only Off (or Low Latency) gives an exact outline (reverses D-121) (decided: strongest stabilization by default, D-146; the outline only with stabilization Off, D-145)
- [x] Owner: one zoom-out take to confirm on screen (closed: D-145)
- [x] Remove DEBUG probe and image saving; full tests; Release build (done in Session 37)

### Session 34, outline wrong on zoom-out takes (2026-12-03)

Owner: "edge detection not working from correct image when start zoom level is greater than end zoom level"

- [x] Evidence: the picture area is the whole buffer (2160×3840), so D-139 was not the cause; the left strip is inside the picture
- [x] Hypothesis: the frame feed the outline uses is not zoomed (would explain "zoom-in works, zoom-out does not"), against Apple's header ("a centered crop for all image outputs")
- [x] DEBUG: the video's first and last frames saved as take-start.jpg / take-end.jpg to compare with guide-source.jpg; installed
- [x] Owner's zoom-out take pulled: outline frame about 2×, video 3.92× → feed stops at the full-detail limit (2×)
- [x] Fix D-141: app adds the missing zoom; frame taken 0.5 s before the take (owner); tests 99/99; installed
- [x] Owner: one more zoom-out take to confirm the outline lines up (closed: Session 35 measured instead, then D-145)
- [x] Remove the DEBUG image saving once fixed (done in Session 37)

### Session 33, outline, stop delay, zoom speed, iOS 26 (2026-12-03)

- [x] Evidence pulled: guide frame at 3.98× but with an old 1× strip at the left edge
- [x] Outline traced from the picture area only (D-139); DEBUG saves the whole buffer too
- [x] Screen leaves "recording" at the stop tap / time up (D-138)
- [x] Even zoom speed (D-137), tests updated
- [x] Minimum iOS 26 (D-140); iOS 26 checks removed; zero warnings
- [x] Unit tests 96/96; installed on the 17e
- [x] UI tests 5/5 + clean Release build (iOS 26 minimum)
- [x] Owner: one take from the End tab; pull take log, guide-source.jpg, guide-whole-buffer.jpg to confirm the outline (done in Session 34)
- [x] Remove the DEBUG guide image saving once confirmed (done in Session 37)

### Session 32, outline still from 1× (2026-12-03)

- [x] Pulled the take log: takes were 1.15 s too long (frozen end) → stop on time (D-136); M-01/P-03 answered
- [x] DEBUG diagnostics: guide source frame saved, grab zoom/timing logged
- [x] Unit tests 95/95; installed on the 17e
- [x] Owner: one take from the End tab (Start ≈ 3.9×, End 1×) (done in Session 33)
- [x] Pull `Documents/take-log.txt` and `Documents/guide-source.jpg`; find the cause; fix (closed: Sessions 33–36, then D-145)
- [x] UI tests + Release build before calling it done (done in Session 33 and every session since)

### Session 31, duration slider only (2026-12-03)

- [x] − / + removed; whole seconds everywhere (D-135); tests updated; catalog cleaned
- [x] Unit tests 97/97; Release build clean; installed on the 17e
- [x] UI tests 5/5 (first launch, accessibility audits, text-size growth)
- [x] Docs (D-135, log, plan, architecture, memory)

### Session 30, outline at the wrong zoom; duration slider (2026-12-03)

- [x] Outline from the start zoom only (D-134): zoom set exactly, frames captured before it skipped
- [x] Grey line under the duration slider removed (iOS 26 step ticks)
- [x] Slider in whole seconds; − / + in tenths (owner, mid-task)
- [x] Camera Control slider and picker updated on their own queue (AUDIT_LOG Q-01)
- [x] Docs (D-134, log, audit, memory, plan)
- [x] All tests 102/102 + clean Release build
- [x] Installed on the 17e and launched
- [x] Owner: one take from the End tab (start 3.9×, end 1×) to confirm the outline shows the 3.9× picture (closed: measured in Sessions 32–36, then replaced by D-145, the outline only without stabilization)

### Session 29, zoom range follows the lens; Camera Control matches (2026-12-03)

Owner: "if specific lens is chosen the zoom range should only reflect that lens' capability, e.g if telephoto is chosen then min value is 3 or 4 or 5x whatever that lens's min value and up to whatever apple's stock camera app allows to zoom. if auto is chosen back then min value is 0.5 or 1x max is whatveer maxmimum of 2 or 3 lenses have"

- [x] One lens alone: top of the range = its own recommended limit, never above the Camera app's (min of both)
- [x] Camera Control with one lens: the app's own zoom slider from the lens's zoom to that limit, in shown zoom (5×…), marks at the lens buttons; kept in step with the screen; rebuilt after a format change
- [x] Auto and the selfie camera keep Apple's slider (already 0.5×/1× to the Camera app's maximum)
- [x] Service tells the zoom and duration sliders apart
- [x] Debug build, zero warnings; unit tests added; catalog synced (script fixed, L-24)
- [x] Docs (D-133, AUDIT_LOG N-08, log, memory, architecture)
- [x] Code review: P-01 to P-07 (AUDIT_LOG Audit 9); all fixed except P-03 (= M-01, one device take)
- [x] All tests + Release build (100/100 before Session 30's changes)
- [x] Install: carried by Session 30's install

### Session 28, default zooms and lens choice (2026-12-03)

Owner: "the defualt initial settings should be start: maximum optical zoom and end should be 1x. Also add lens switching or stick to one lens option to grid button menu, also add lens selection to top menu - when specific lens is selected the lens switching auto is disabled, add that text to black bar options. the lens selection should be only available for multi camera models"

- [x] Default markers: start on the highest lens button (optical or optical-quality, like the Camera app's buttons), end on 1× (D-129)
- [x] Lens list from the multi-lens camera (ultra wide / wide / telephoto with their 0.5× / 1× / 5× labels); none on single-lens phones or the selfie camera
- [x] Top bar: Lens button and LENS card (Auto + each lens); a chosen lens uses that lens alone; footnote says it turns lens switching off
- [x] Controls panel: LENS SWITCHING tile (Auto / One Lens); disabled with a note while a lens is chosen; One Lens locks the take to the lens that covers both zooms
- [x] Settings persist; controls ring counts One Lens
- [x] Owner (mid-task): "duration should be fine slider too": DURATION card gets a fine slider (0.1 s steps) beside − and +
- [x] Owner (mid-task): "countdown will only have 3,5,10 seconds. rmeove off option": Off removed; a saved Off becomes 3 s
- [x] Owner (mid-task): "when capturing remove the flash button": hidden during countdown, take and saving (the light itself stays as set)
- [x] Unit tests (defaults, lens list, lens covering a zoom); card renders checked by eye
- [x] Debug build, zero warnings; unit tests 91/91
- [x] Code review: N-01 to N-10 (AUDIT_LOG Audit 8); all fixed except N-08 (needs a multi-lens iPhone)
- [x] All tests 97/97 + clean Release build
- [x] Installed on the 17e (second try; the first lost the connection). Opening it was refused because the phone was locked: the owner opens it
- [x] Owner: check on the phone — default 2× → 1×, duration slider, countdown 3/5/10, flash hidden while capturing (closed: in use on the phone since; the owner's duration changes in Sessions 30–31 came from it; shipped in 1.0)
- [x] Lens card, Lens Switching and N-08 need a multi-lens iPhone (not available) (moved to "Open now")
- [x] Docs (R7)

### Session 27, remove Mongolian everywhere (2026-12-03)

Owner: "remove the mongolian language support from every place. I changed my mind."

- [x] Code: delete the language screen, AppLanguage, the interface-locale modifier, the Settings language picker; first launch becomes intro → permissions → camera
- [x] Code: AppSettings without `language`; Camera Control titles and previews without a chosen locale
- [x] Strings: Mongolian entries out of the catalog; project regions without `mn`; clean build ships `en.lproj` only
- [x] Tests: drop language-only tests; update intro flow and audit UI tests
- [x] Debug build, zero warnings
- [x] Clean Release build: no warnings, `en.lproj` only
- [x] Audit test: GitHub row measured and listed; one retry on audit time-out
- [x] Full tests (unit + UI), final run: 87 passed, 0 failed
- [x] Fresh install on the 17e (uninstalled first) to show the first launch
- [x] Owner: one take to confirm the zoom starts at once (M-01 timing in the take log) (done in Session 32)
- [x] Owner: build 3? republish the website? commit and push? (done: build 3 in Session 42, website in Session 45, pushed)
- [x] Installed on the 17e and launched (also carries the D-127 timing fix); clean device build ships `en.lproj` only
- [x] Website: privacy page no longer mentions a language setting (local `site/`)
- [x] Republished the `gh-pages` branch (Session 45)
- [x] Docs (R7): rule R5, CLAUDE.md, README, DECISIONS D-128, PLAN, ARCHITECTURE, MEMORY, OPEN_QUESTIONS, log, L-22
- [x] App Store texts: replacement lines given to the owner (description, review notes)

### Session 26, zoom held at the start of a take (2026-12-03)

- [x] Cause found (recorder clock delayed by stabilization) and fixed (D-127, `TakeTimeline`)
- [x] Code review of the change: M-01 to M-06 (AUDIT_LOG Audit 7); fixes M-02 to M-06, M-01 needs one device take
- [x] Unit tests 90/90 + Release build clean
- [x] Install on the iPhone; owner records one take; pull `Documents/take-log.txt` and read startedCallbackAfter / firstFrameWrittenAfter (M-01) (done in Session 32: take log pulled, M-01 answered)
- [x] Build 3 for the Organizer (Session 42)

### Session 24, App Store listing (2026-12-03)

- [x] App Review notes, promotional text, keywords, description, copyright (in the replies)
- [x] Privacy policy and support pages live on GitHub Pages (D-122), checked: all three pages answer 200
- [x] Owner: tips sized to their text, scroll only at the largest text sizes (D-123); installed with tips reset
- [x] Owner: default format 1080p at 60 fps (D-124), built; NOT yet tested or installed
- [x] Haptic on pressing the six-dots button, the panel's tiles, back/close buttons and every option (plan: a press-haptic ButtonStyle on RoundIconButton, CircleTile, CameraCard's ‹/× and CardOption; drop the selection-change haptics on option rows so there is one pulse per tap)
- [x] D-124 to D-126 recorded
- [x] Full tests (unit 85/85, UI 6/6) + Release build; installed on the 17e
- [x] Privacy Policy link in Settings (D-126)
- [x] Version 1.0 build 2: archived, App Store export checked, in the Organizer
- [x] Owner: preview sheet plays sound but no picture → player kept in @State, made once; built; NOT yet tested on the device
- [x] Owner: preview sheet full height (`.large` only); built
- [x] "Privacy Policy" link inside the app's Settings (App Review 5.1.1(i)), then build 2 and archive (done: D-126 and build 2, the lines above)
- [x] Commit `site/` and the doc updates to `main` when the owner asks (done: `site/` is on `main`, the pages are served from `gh-pages`)

### Session 23, second full code analysis before archiving (2026-12-03)

Owner: "when installing is done, before archiving, do code analysis again. Check for
everything i asked you to do in the first code quality analysis again and fix the
issues. only after code analysis goes green then archive for app store pushout".
The first audit's checklist (AUDIT_LOG Audit 1, D-108):

- [x] Requirements review: every request since Audit 1 against the code
- [x] Compiler warnings (Debug and Release), static analyzer: clean
- [x] Thread Sanitizer 85/85; manual concurrency read clean
- [x] Secrets and personal data: none (tree, history, media)
- [x] Privacy manifest, purpose strings, Info.plist, export compliance: correct
- [x] Dead code and leftovers: none (unused GIF code removed, I-05)
- [x] Apple guidelines: placeholders none, debug code absent from Release, permissions page compliant, audits pass
- [x] Screen sizes and full suite: 91/91
- [x] Security review: no findings; code review: 3 rounds (I, J, K)
- [x] Fixed every finding except owner items (Mongolian, Q-45); green
- [x] AUDIT_LOG Audit 6; docs updated (R7); question IDs renumbered (L-20)
- [x] Archived 1.0 (1) and replaced the Organizer copy; export check needs the network (Mac offline)

### Session 22, first-launch onboarding (2026-12-03)

Request: before uploading, add first-launch pages: 3 intro pages (moving
picture in the centre, title, 1–2 sentence subtitle: what the vertigo effect is,
what the app gives, how to capture) → language → permissions (camera, Photos,
microphone, if Apple's rules allow) → viewfinder. Automatic stabilization by
default. Then a Gemini prompt for the moving pictures (Tesla-visualization style).

- [x] Intro pages: 3 pages, looping animation slot (MP4/MOV or GIF from the bundle; still frame with Reduce Motion), title, subtitle, Next / Get Started, Skip
- [x] Permissions page per App Review 5.1.1 / HIG: explain, one "Continue" button, then the system prompts; never blocks
- [x] Flow: intro → language → permissions → camera; remembered; existing users see the intro once
- [x] Automatic stabilization as the default (D-121)
- [x] Strings; tests 91/91 (intro flow, audit of the new pages); Release build (E3)
- [x] Code review skill (L-15): 10 findings, 7 fixed, H-01 left to the owner (D-048); 91/91 tests, Release build
- [x] Docs (R7); installed on the iPhone (launch refused while locked); archive rebuilt and the Organizer copy replaced
- [x] Gemini prompts for the three moving pictures (in the reply)
- [x] Page 3 picture added (`intro-3.mp4`); rounded picture slot
- [x] Pages 1–2 pictures added (`intro-1.mp4`, `intro-2.mp4`), checked frame by frame
- [x] Full tests 91/91 with the three videos
- [x] Install on the iPhone (launched)

### Session 21, first App Store build (done 2026-12-03; upload waits for onboarding)

Request: "push to github main. Prepare for first app store build. build it i will
upload to appstore connect"

- [x] Release checklist: all fine except Mongolian (4/110 + 0/3 permission texts; owner's pass)
- [x] Version 1.0, build 1 (D-119); fixed the Release build (previews in `#if DEBUG`, L-19)
- [x] Archived and exported: `build/Export/DollyVertigoff.ipa`, App Store signing checked
- [x] Docs (R7): DECISIONS, PLAN Stage 8, LOG, MEMORY, rule E3, CLAUDE.md build commands
- [x] Commit and push to `main` (privacy scan clean; the design PNG carries only Google's C2PA AI-content label)
- [x] Report: where the files are, how to upload, what App Store Connect still needs

### Session 20 (done 2026-12-03)

Request: the Photos "limited access" alert appears on every launch; fix it.

- [x] Find the cause (iOS alert on first library read per launch; gallery reads at launch since D-110)
- [x] Add `PHPhotoLibraryPreventAutomaticLimitedAccessAlert` via `Config/DollyVertigoff-Info.plist` (D-117); build; key checked in the built app
- [x] Docs: DECISIONS, SOURCES, ARCHITECTURE, LOG, MEMORY
- [x] App icon from the owner's Gemini design: layers cut, `AppIcon.icon` written, rendered with ictool, set as the app icon (D-118); build checked
- [x] Docs: DECISIONS, ARCHITECTURE, PLAN, LOG, MEMORY (incl. L-18)
- [x] Install on the iPhone: Photos fix (D-117) and icon (D-118): installed and launched over USB
- [x] Owner: symbol smaller (scale 0.85, wider margins); rendered, installed

### Session 19 (2026-12-03)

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

### Session 18, Stage 6 (done 2026-12-03, except the install)

Request: "do next stage" → Stage 6 (PLAN). 6.2 (Lock Screen / Control Center
launch, an extra app-extension target) needs the owner first, as the plan says;
6.5 (smart assist) was agreed as optional and "only after the core works", and
the core is not yet checked on the device. Both asked as Q-43 and Q-44; the
rest is built now.

Tasks:
- [x] Asked Q-43 (Lock Screen launch extension) and Q-44 (smart assist now?) in OPEN_QUESTIONS
- [x] 6.1 Volume buttons and Camera Control press start and stop a take (onCameraCaptureEvent; no system click in the take)
- [x] 6.1 Camera Control controls where the phone has it: zoom slider (edits the marker being set), Start/End picker, duration slider; off during a take
- [x] 6.3 First-use tips (TipKit, in order): zoom dial, Start/End, more controls
- [x] 6.4 Haptics on idle-only events (countdown ticks, take saved, marker and option changes); never during a take
- [x] 6.4 Accessibility: Large Content Viewer on fixed-size controls; Reduce Motion; VoiceOver check; accessibility audit UI test
- [x] 6.4 Landscape: confirm the iPad landscape layout (CameraLayout tests)
- [x] Strings, build, all tests (87/87); code-review skill (L-15); fixed G-01 to G-06
- [x] Docs (R7): DECISIONS, PLAN, ARCHITECTURE, LOG, MEMORY, OPEN_QUESTIONS, AUDIT_LOG, SOURCES
- [x] Install on the iPhone; capability report: does the 17e support Camera Control? (done in Session 19: the 17e has no Camera Control [S-49])
- [x] Report to the owner

### Session 17 (done 2026-12-03)

Request: "do it", the owner's go-ahead for the suggestions in the last reply.
Read as: (h) Q-42 answered with the recommendation: cap the selfie camera at the
back camera's 6×; (i) start Stage 5 (gallery of past takes). Not pushing to
GitHub without an explicit yes (E4).

Tasks:
- [x] (h) Record the Q-42 answer (D-109); cap the selfie camera at the back camera's recommended maximum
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
- [x] (e) Update DECISIONS, ARCHITECTURE, MEMORY, PLAN, DEVELOPMENT_LOG, SOURCES, OPEN_QUESTIONS (Q-42)
- [x] Install on the owner's iPhone and launch; capability report pulled (back camera 1–6×)
- [x] Report to the owner
