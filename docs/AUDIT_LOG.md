# Audit Log

Every audit of the code and of the requirements, newest first. Each finding
has an ID (A-xx), what was wrong, why it was there, how it was fixed, and how
to avoid it (rule R2). Rule R7: update this file whenever an audit runs or a
finding is fixed.

---

## Privacy scan: 2026-12-05 (Session 51), the whole repository and its history

Owner: "check if the repo has my personal sensitive info anywhere, my name is fine to leave,
but my email, hardware, software ID of my devices, uuid, imei, serial, ecid, name of my mac,
network is unacceptable".

- **What was searched:** every file in every commit, branch (including `gh-pages`) and tag
  (354 files, images and videos included, byte by byte), plus every commit and tag message
  and author.
- **Searched for:** the owner's own values, read on this Mac and never written down: email;
  the Mac's name, host names, serial number, hardware UUID and provisioning UDID; IP, router
  and network hardware (MAC) addresses; each paired iPhone's and iPad's UDID, serial number,
  ECID, identifier, name and host names. Also patterns: any email address, IPv4 and MAC
  addresses, device UDIDs, 15-digit numbers with a valid IMEI check digit, UUIDs.
- **Found:** none of the owner's values. Every author and tagger is the GitHub noreply
  address. Generic model names only ("iPhone 17", "iPhone 17e", "iPhone Duo", "iPad Pro
  13-inch (M5)"), as in the code and the test log. UUID-shaped strings are file names: the
  11 app screenshots (named by iOS when shared) and two takes (the app names each take with
  a new random UUID); neither is tied to a device. The Apple Developer Team ID is in
  `Config/ExportOptions-AppStore.plist` and the project, as in every App Store app's
  signature. Email-like strings in five images and two videos were random bytes.
- **Not checked:** the Wi-Fi network's name, which macOS hides from command-line tools;
  the scan found no network-looking text at all.

## Audit 12: 2026-12-05 (Session 45), after How to Film and the gallery swipe

Owner: "Then do another code analysis checking all the things i told from previous sessions".
Same checklist as Audits 1, 6 and 11 (D-108), with readability, comments (D-156), Apple rules
and iOS 26.

### Requirements since Audit 11

| Request | Status |
|---|---|
| App Store screenshots, three sizes (D-158) | ✅ only these are uploaded (D-162) |
| Header, search image, app preview (D-158, D-159) | made; not uploaded (owner: too soft) |
| "?" button and How to Film with Pip and Toffee; intro on the same steps (D-160) | ✅ audited, four pages |
| Swipe down closes the past-takes viewer (D-161) | ✅ built; device check by the owner |
| Art, original videos, old intro videos and screenshots in the repo (D-162) | ✅ `Design/` |

### Checks

| Check | Result |
|---|---|
| Compiler warnings, Debug and Release | ✅ zero |
| Static analyzer | ✅ no issues |
| Thread Sanitizer (unit tests) | ✅ 103/103, no races |
| Secrets and personal data: tree, whole history, new media | ✅ none (only the iOS "Screenshot" XMP note and a VLC encoder tag) |
| Private or dynamic APIs, network code, DEBUG code in Release | ✅ none |
| iOS 26 | ✅ one `#available(iOS 27)` with an iOS 26 path; zoom transition is iOS 18 |
| Dead code | ✅ only system-called names |
| Readability | the DEBUG launch flags moved out of the camera screen's `body` into `DebugLaunchHooks` (114 → 101 lines, a flat list) |
| Comments (D-156) | one new "owner" mention removed |
| HIG on the new screens | ✅ 47 pt "?" with label and Large Content Viewer; How to Film scales with the text size, follows Reduce Motion, audit passes |
| Security review (a153261 → now) | ✅ no findings |
| Code review (high), whole app | 6 findings, all older than this session (below) |

### Findings

| ID | Severity | Finding | Outcome |
|---|---|---|---|
| AB-01 | Pre-existing | While a take was being prepared (permissions, One Lens lock), flip, gallery, Settings and "?" stayed on screen; flipping changed the camera under the take, the gallery stopped the session under the countdown | Fixed: the model publishes `isTakeInProgress`; the screen hides those controls while a take is prepared or running; `switchCamera` is blocked; the zoom dial resets then |
| AB-02 | Pre-existing | A manual shutter was re-applied after a format change without fitting the new format: a lower frame rate, or an exception the app cannot catch | Fixed: limited to the format's range and one frame; the model keeps the value applied |
| AB-03 | Pre-existing | A zoom could be stored into the other marker if Start/End changed during the zoom's await | Fixed: the marker is read before the await |
| AB-04 | Pre-existing | A tap, hold or sun drag on the picture during a take reset manual focus and exposure to auto mid-shot | Fixed: ignored during a take, like every other control (D-163) |
| AB-05 | Pre-existing | If a new camera could not be connected, the old one had already been removed: no camera at all | Fixed: the old input is put back and the camera carries on |
| AB-06 | Pre-existing | A take that failed to record or to save stayed in the temporary folder until the next launch | Fixed: its file is removed |

---

## Audit 11: 2026-12-04 (Session 43), third full analysis before pushing

Owner: "do the code analysis again just like prevous2 times, check for everything i said also
check if it has spagetti code, make sure code is readable, untangled, have simple, short,
cohesive comments etc. Make sure it is complying all the apple guidelines and rules." Then:
"make sure code sdk, libraries are using, utilizing ios26+ apis and libraries since i
increased the minimum os to 26 … otherwise app will crash on ios26 but will say supports
ios26". Same checklist as Audits 1 and 6 (D-108), plus readability, comments, Apple rules and
iOS 26.

### Requirements since Audit 6 (Sessions 24–42)

| Request | Status |
|---|---|
| Website, privacy link in the app (D-122, D-126) | ✅ (live page still names the removed language setting: republish waits for the owner) |
| Zoom and bars start at once; take stops on time (D-127, D-136) | ✅ measured on the 17e |
| English only (D-128) | ✅ `en.lproj` only |
| Default zooms, lens choice, Lens Switching, multi-lens only (D-129) | ✅ (multi-lens not tried: the 17e has one lens) |
| Duration slider, whole seconds; countdown 3/5/10; flash hidden while capturing (D-131, D-132, D-135) | ✅ |
| Zoom range follows the lens; Camera Control slider (D-133) | ✅ (Camera Control not on the 17e) |
| Even zoom speed (D-137); stop shown at once (D-138, D-144) | ✅ |
| iOS 26 minimum (D-140) | ✅ see "iOS 26" below |
| Guides: thirds/golden ratio, outline only without stabilization; strongest stabilization (D-145–D-147) | ✅ |
| Camera app look measured (D-148, D-149); sun slider (D-150) | ✅ |
| Haptics after a take (D-151, D-153); panel opens at its tiles (D-152) | ✅ confirmed by the owner |
| Answers kept: ruler ticks, words for options, stop wait (D-154, D-155) | ✅ |

### Checks

| Check | Result |
|---|---|
| Compiler warnings, Debug and Release | ✅ zero |
| Static analyzer | ✅ no issues |
| Thread Sanitizer (unit tests) | ✅ 103/103, no data races |
| Secrets and personal data: tree, whole git history, media metadata | ✅ none; the three intro MP4s (first push) carry no metadata |
| Privacy manifest vs. APIs; Info.plist; purpose strings; no tracking | ✅ UserDefaults (CA92.1) is the only required-reason API |
| Network code; private or dynamic APIs (App Review 2.5.1) | ✅ none |
| DEBUG code absent from Release | ✅ (strings check on the build 3 binary; security review) |
| Dead code; leftovers from changed decisions | ✅ only system-called names; stale comments fixed (whole-second duration, iOS 18 note, magenta, language step) |
| iOS 26: minimum 26.0 for every target; every API available there | ✅ one `#available(iOS 27)` with an iOS 26 path; no deprecated or older APIs (zero warnings at a 26.0 minimum). Not run on an iOS 26 Simulator: the owner chose compiler checks only |
| HIG: tap targets, Large Content Viewer, Reduce Motion | fixed AA-07, AA-08 (below) |
| Readability: long functions, nesting, scattered state | fixed AA-09 to AA-12 (below) |
| Comments | rewritten to D-156 (below) |
| Security review (all changes since d0d1e8a) | ✅ no findings |
| Code review (high) over the whole app | 6 findings (below) |

### Findings

| ID | Severity | Finding | Outcome |
|---|---|---|---|
| AA-01 | Important | A take cancelled during the countdown released the One Lens lock from the cancelled task, where every 50 ms wait between retries returned at once; a briefly busy camera could stay on one lens | Fixed: the waits run detached, so the retries really wait |
| AA-02 | Important | While a take was being prepared (One Lens wait, phase still idle), pinch, presets, format, focus, exposure, white balance and stabilization could still change the shot | Fixed: all use `canEditShot` (idle and no take being prepared) |
| AA-03 | Important | A 1 s take with stabilization might stop before the recorder starts, if its start callback came after 1 s | Not changed: on the 17e the callback comes 0.05–0.12 s after the request with the strongest stabilization, and an early stop at 1.3 s gave a 1.317 s file (take log) |
| AA-04 | Nit | With a saved lens that failed to connect, tapping Auto did not save Auto | Fixed: the choice is saved before the early return |
| AA-05 | Nit | String Catalog notes still named the language step and a "3.5 s" duration | Fixed in code and catalog |
| AA-06 | Nit | CLAUDE.md said new files go only in the app and unit-test folders; the UI-test folder is synchronized too | Fixed: the rule names all three |
| AA-07 | HIG | Card options were only as large as their text (about 25 × 20 pt for "Off") | Fixed: at least 44 × 44 pt to tap, text in the same place (renders compared pixel for pixel) |
| AA-08 | HIG | Fixed-size card options, panel tiles, card ‹/× and zoom buttons had no Large Content Viewer | Fixed (D-114 now covers every fixed-size control) |
| AA-09 | Readability | `runTake` was 134 lines, nested six deep, with four copies of the clean-up | Split into access, One Lens, countdown, record, follow progress and save; one clean-up for every ending |
| AA-10 | Readability | `bottomControls` 134 lines and `topBar` 76 lines (misindented); one visibility rule spelled out six times | Split into named rows and parts; `showsShotControls`; `LastTakeButton` view |
| AA-11 | Readability | `CaptureService` state declared in three places; a five-value tuple read as `.0`–`.4` | Fields grouped (camera, take, DEBUG timings); `TakeTimings` struct |
| AA-12 | Readability | `CameraStyle.swift` held 21 unrelated declarations (671 lines) | Split by topic: CameraStyle, CameraCard, CardControls, CardLayouts, ExposureRuler (largest 216 lines) |

Kept as they are, with reasons: `CameraModel` (about 820 lines) and `CaptureService`
(about 750) are each one type with one job in marked sections; splitting them would mean
opening their private state to other files. The longest remaining bodies are flat lists
(the camera screen's modifiers, the session observers, the Settings form), not tangled logic.

**Comments (D-156):** 988 comment lines before, 832 after. Removed from code: 66 owner
quotes, 19 session numbers, 37 "AUDIT_LOG" prefixes, the history of earlier versions, and
one profanity quoted from the owner. A script compared every file with comments stripped
before and after the comment pass: identical code.

**Verdict: green.** Zero warnings in Debug and Release; static analyzer clean; Thread
Sanitizer 103/103 with no races; security review with no findings; code-review findings
fixed or answered (AA-03, with device evidence); 108/108 tests (unit + UI, accessibility
audits passing); card renders identical before and after the tap-area change. Not covered:
an iOS 26 run (owner: compiler checks only) and multi-lens hardware.

---

## Note: 2026-12-04 (Session 41), one flake of the intro screens' audit

In one full run (after D-151), `testFirstLaunchScreensPassTheAudit` reported "Dynamic Type
font sizes are partially unsupported" for the intro's title, text, Next and Skip. Nothing on
those screens had changed. They use text styles (`.title`, `.body`, `.title3`), which follow
the text size. The test passed in the two full runs before, and in three separate re-runs
straight after. Treated as a flake of Apple's audit, like the timeout in Session 27; no
exception added. If it comes back, measure the intro text at the largest size, as
`testLowerSettingsRowsGrowWithTheTextSize` does for Settings, before accepting it.

## Audit 10: 2026-12-04 (Session 37), guides and the strongest stabilization

`/code-review high` on the nine files changed for D-145 and D-146.

| ID | Severity | Finding | Outcome |
|---|---|---|---|
| S-01 | High | After an early stop the camera's own zoom glide kept going toward the end zoom, so the frames written after the tap (about 1.2 s with stabilization) kept zooming | Fixed: the glide is cancelled at the stop |
| S-02 | Medium | The strongest stabilization was chosen before a saved format was applied, and never again after a format change, so the mode could be one the format does not support | Fixed: chosen after the format is final and after every format change |
| S-03 | Medium | A slow first frame could hold the start up to 2.5 s after the go cue | Fixed: wait at most 1 s (frames arrive in about 0.03 s without stabilization) |
| S-04 | Low | A stop tap landing just after the recorder's start callback but before `isRecording` turned true could be lost | Fixed: a started recorder is always stopped |
| S-05 | Medium | Stabilization went back to the strongest on every camera flip or lens change, silently removing the Outline guide the person had turned stabilization off for | Fixed: the person's stabilization choice is remembered (`AppSettings.stabilizationChoice`) |
| S-06 | Low | People who used build 1.0 (1) would see the intro again (new `introCompleted` key) | Not changed: build 1 was never released to users |
| S-07 | Low | The DEBUG save time read the clock twice | Fixed |
| S-08 | Low | `record()`'s comment still described the stop on the recorder's clock | Fixed |

---

## Audit 9: 2026-12-03 (Session 29), the zoom range follows the lens (D-133)

`/code-review high` on CameraControls, CaptureService, CameraCatalog, ZoomCap, Lenses and
CameraModel.

| ID | Severity | Finding | Outcome |
|---|---|---|---|
| P-01 | High | Right after a lens was connected, the format refresh rebuilt the camera details without the lens's labels: a telephoto read 1× again and lost the Camera app cap | Fixed: the refresh keeps the lens multiplier |
| P-02 | Medium | A stop tap before the recorder had started (1–2 s with stabilization, while the bars already run, D-127) was ignored and the take ran its full length | Fixed: the tap is kept and applied when the recorder starts |
| P-03 | Medium | The zoom follows the time since the request; if the file's first frame is captured later, the file starts partway through the zoom | Answered with M-01 (Session 32, D-136): the file starts at the request |
| P-04 | Medium | One Lens could lock a wider lens before the switch to the target lens happened | Fixed: the exact lens is awaited for 0.5 s, a wider one accepted after that |
| P-05 | Low | Write-backs to the app's own Camera Control zoom slider could make it jump while dragged | Fixed: no write-back for 0.5 s after the slider moves |
| P-06 | Low | If a chosen lens could not be connected, the app still acted as if it were | Fixed: the screen shows the lens actually connected |
| P-07 | Low | A failed release of the One Lens lock could leave the camera stuck on one lens | Fixed: retried, and cleared on every reconnect |

**Found while fixing the owner's slider request (Session 30):**

| ID | Severity | Finding | Outcome |
|---|---|---|---|
| Q-01 | Medium (pre-existing) | Apple allows a Camera Control slider's value and the picker's index to be changed only on their action queue; the app's answered on the main queue but were updated from the capture queue (AVCaptureSlider.h, AVCaptureIndexPicker.h) | Fixed: their actions run on the capture queue and hop to the main actor, so every update happens on the right queue |

---

## Audit 8: 2026-12-03 (Session 28), lens choice, default zooms, duration, countdown, flash

`/code-review high` on the eleven files changed for D-129 to D-132.

| ID | Severity | Finding | Outcome |
|---|---|---|---|
| N-01 | High | One Lens locked whatever lens was active after 1.5 s, possibly one narrower than the wider zoom; the take then asked for a zoom below that lens's minimum (range exception) | Fixed: locks only once a lens that covers the wider zoom is active, else the take switches normally; zoom range re-read after locking |
| N-02 | Medium | A lens used alone took its zoom cap from the multi-lens camera's unrelated active format | Fixed: the cap comes from the back camera's formats matching the lens's format (the B-03 rule, now shared with the selfie camera) |
| N-03 | Medium | The lens could be changed between the record tap and the countdown | Fixed: blocked once a take starts (`canEditShot`) |
| N-04 | Low (pre-existing) | With a saved format, the "changed" ring compared against the session's starting format, not the 1080p 60 default (D-124) | Fixed |
| N-05 | Medium (from D-127) | After an early stop the zoom and bars kept moving until the file closed | Fixed: the stop cancels the timeline |
| N-06 | Low | New texts missing from the String Catalog; the old half-second note left in it | Fixed with a script comparing code and catalog (also an outdated "Continue" comment from the language screen) |
| N-07 | Low | − / + comments still said half a second | Fixed |
| N-08 | Low | With one lens alone, the Camera Control's system zoom slider may label zoom from 1× while the screen shows 5× | Fixed in Session 29 (D-133): with one lens alone the Camera Control uses the app's own slider, labelled in shown zoom; still to see on a multi-lens iPhone |
| N-09 | Low | The controls ring and the Lens Switching tile used different "changed" rules | Fixed: one rule (`lensSwitchingChanged`) |
| N-10 | Low | `ShotDuration(seconds:)` stored values a hair off a tenth | Fixed; test added |

---

## Audit 7: 2026-12-03 (Session 26), the take timeline (D-127)

`/code-review high` on CaptureService, TakeTimeline, ZoomRampControl and CameraModel
after the fix for the zoom and bars held at the start of a take.

| ID | Severity | Finding | Outcome |
|---|---|---|---|
| M-01 | Medium | The zoom now follows the time since the request; if the recorder needs start-up time before its first frame, the zoom would run slightly ahead of the file | **Answered (Session 32, D-136):** the file starts at the request; the take log showed the end needed fixing instead. Was: the DEBUG take log now records the "started" callback and the first written frame, both timed from the request; decide from one take |
| M-02 | Medium | The bars reach zero while the file is still being written (stabilization delay); a stop tap then cut the end off the take | Fixed: stop taps are ignored in that short finishing window |
| M-03 | Low (pre-existing) | A take's clean-up ran as a separate task and could cancel the next take's timer if record was tapped again quickly | Fixed: each take is numbered; clean-up runs before the result is returned and only for its own take |
| M-04 | Medium (pre-existing) | The in-take zoom ramp target was not clamped to the camera's range; past it AVFoundation raises an exception | Fixed: clamped |
| M-05 | Low (pre-existing) | If the recorder's clock stalled without an error, the take never ended | Fixed: time-based safety stop 5 s after the planned duration |
| M-06 | Low | Comments still described the old timing | Fixed |

**Session 27 follow-up (English only, D-128):** the accessibility audit test gained
"Source Code on GitHub" as a measured text-size exception (52 → 217 pt), and a single
retry when Apple's audit itself times out (code -56). DEVELOPMENT_LOG, Session 27.

---

## Audit 6: 2026-12-03 (Session 23), second full analysis before the first App Store archive

Owner: "before archiving, do code analysis again. Check for everything i asked you to
do in the first code quality analysis again and fix the issues. only after code
analysis goes green then archive". Same checklist as Audit 1 (D-108).

### Requirements since Audit 1

| Request | Status |
|---|---|
| Cap the zoom like the stock app (D-105); selfie camera the same (D-109) | ✅ 1–6× on the 17e, read from the device |
| Walking guide (D-106) | ✅ |
| Gallery of past takes (D-110) | ✅ (device check pending) |
| Stage 6: buttons, Camera Control, tips, haptics, accessibility (D-111–D-114) | ✅ (17e has no Camera Control) |
| Warnings above the zoom buttons (D-115); brief quality note above the dial (D-116) | ✅ |
| No "select more photos" alert every launch (D-117) | ✅ |
| Icon from the owner's design, symbol smaller (D-118) | ✅ |
| First App Store build 1.0 (1) (D-119) | ✅ archive after this audit |
| Onboarding: intro, language, permissions; automatic stabilization (D-120, D-121); the owner's three videos | ✅ |
| Lock Screen launch (Q-43), smart assist (Q-44) | ⏳ owner's answer |
| Mongolian texts (D-048) | ⏳ owner's pass: 4 of 127 app texts, 0 of 3 permission texts; needed before review, not for the archive |

### Checks

| Check | Result |
|---|---|
| Compiler warnings, Debug and Release | ✅ zero |
| Static analyzer | ✅ no issues |
| Thread Sanitizer (unit tests) | ✅ 85/85, no data races |
| Secrets and personal data: tree, whole git history, media metadata | ✅ none (C2PA "AI-generated" label only, in the design picture, not shipped) |
| Privacy manifest vs. APIs; Info.plist; encryption; debug code absent from Release | ✅ (Photos `creationDate` is not a required-reason API) |
| Network code | ✅ none |
| Dead code / leftovers from changed decisions / dangling decision numbers | ✅ only system-called names and the kept `DistanceFormatting` (A-06) |
| Loops, locks, continuations, main-actor assumptions, switches (manual) | ✅ no loops; one lock never held while calling out; both continuations resume once; every `assumeIsolated` runs on a queue Apple documents as main (rotation coordinator: "delivers key-value updates on the main queue") or that the app sets to main; `default` branches are safe fallbacks |
| Security review (everything since 9c42073) | ✅ no findings |
| Code review over the whole app | 5 findings (below) |

### Findings

| ID | Finding | Outcome |
|---|---|---|
| I-01 | First-launch UI tests depended on the Simulator never having answered a permission prompt | Fixed: the tests reset camera, microphone and Photos permissions before launching |
| I-02 | Automatic stabilization records with "a reduced field of view" (Apple's header) while the preview is not stabilized, so a take may be framed slightly tighter than the preview | **Open device check (Q-45).** Apple does not document whether its preview stabilization matches that crop, so no guess was coded (R1) |
| I-03 | The intro video could pause the person's music: under iOS's default audio setting even a silent video can take over audio | Fixed: the intro mixes with other audio and restores the default when it ends; the camera sets its own audio later |
| I-04 | New onboarding texts have no Mongolian | Not changed: owner's translation pass (D-048) |
| I-05 | GIF decoding on the main thread could stutter | Fixed by removing GIF support: all three pictures are MP4, so the GIF code was unused; future GIFs are converted to MP4 |
| I-07 | Docs: question numbers Q-39, Q-40 and Q-41 had been **reused** since Session 16 (they already belonged to Session 13's answered questions) | Fixed: the newer ones renumbered to Q-42 (selfie zoom cap), Q-43 (Lock Screen launch), Q-44 (smart assist); the new stabilization question is Q-45. *Avoid:* take the next number from the highest existing ID, not from the last one in view |
| I-06 | Readability: `CameraScreen.swift` had grown to 803 lines | Six helper types moved to `CameraScreenParts.swift` (no logic changed); `CameraModel` (646) and `CaptureService` (521) are long but each holds one job, left as they are |

**Second pass (code review of the files changed by the fixes):** seven more items,
all checked against the code.

| ID | Finding | Outcome |
|---|---|---|
| J-01 | Switching the audio back to iOS's default when the intro ended could pause the person's music at that moment | Fixed: the intro does not switch back; the camera applies its own audio setting when it starts |
| J-02 | If an intro video failed to load, its slot stayed blank | Fixed: the built-in stand-in animation shows instead |
| J-03 | The video-only copy was cut by the file's length, not the picture's own | Fixed: the video track's own time range |
| J-04 | The audit test could audit an intro page mid-swipe | Fixed: waits until that page's title is fully on screen |
| J-05 | The intro test did not prove the page changed (paging keeps neighbours loaded) | Fixed: checks each title is fully on screen |
| J-06 | Mongolian for the intro texts | Not changed: owner's pass (D-048) |
| J-07 | The language screen could flash dark during the cross-fade from the dark intro | Fixed: the language screen is dark too; all of onboarding has one look |

**Third pass (review of the second-pass fixes):** nine items.

| ID | Finding | Outcome |
|---|---|---|
| K-01 | Skip's tap area was only the word (~22 pt tall), under Apple's 44 pt | Fixed: at least 44 × 44 |
| K-02 | A video that loads but cannot be decoded left a blank slot | Fixed: the looper's failure shows the stand-in |
| K-03 | A page's player would not rebuild if its picture name changed | Fixed: the view is rebuilt per picture |
| K-04 | After a first-launch intro with the microphone refused, audio stayed in "mix" mode for that run | Fixed: the camera screen restores iOS's default once the intro is gone (session released first, so other audio is not paused) |
| K-05 | Turning on Reduce Motion mid-video froze a random frame | Fixed: shows the first frame |
| K-06 | Stand-in animations kept running on pages not shown | Fixed: only the page on screen animates |
| K-07 | The language screen's contrast exception was measured in light mode; the screen is dark now | Fixed: that screen is now audited without exceptions |
| K-08 | Mongolian for the intro texts | Not changed: owner's pass (D-048) |
| K-09 | The audit might measure contrast over a video frame | Accepted: the videos never sit behind text or controls |

**Verdict: green.** After three review passes (I, J, K): zero warnings in Debug
and Release; static analyzer clean; Thread Sanitizer 85/85 with no races;
security review with no findings; 91/91 tests (unit + UI), with the accessibility
audits passing (camera, intro and permissions screens and now the dark language
screen with no exceptions; Settings with its two documented exceptions).
Open, not blocking the archive: Q-45 (stabilization framing, device check),
Mongolian texts (owner's pass, before review), Q-43/Q-44 (owner's decisions).
Archived 1.0 (1) afterwards; the export check could not run because the Mac was
offline (re-signing needs the network); the Organizer re-signs when uploading.



---

## Audit 5: 2026-12-03 (Session 22), first-launch onboarding

`/code-review high` on the onboarding files (L-15). Ten findings: seven fixed, two
answered, one about docs written at the same time.

| ID | Severity | Finding | Outcome |
|---|---|---|---|
| H-01 | — | New intro and permissions texts have no Mongolian | Not changed: by owner decision D-048 the owner translates all Mongolian at the end (Gemini); agents add English with translator comments only |
| H-02 | Medium | Intro pages did not scroll: at the largest text sizes the text could be cut off behind the dots and the button; the Skip row had a fixed height | Fixed: each page scrolls; the Skip row grows |
| H-03 | Medium | In light mode the status bar (clock, battery) was dark on the black intro and permissions screens | Fixed: those screens prefer the dark appearance, which also lightens the status bar |
| H-04 | Medium | An intro video froze after the app came back to the front; all three pages' videos played at once | Fixed: resumes on returning; only the page on screen plays |
| H-05 | Medium | A video with a sound track (Gemini videos usually have one) could stop the person's music, even muted | Fixed: only the video track is played (a video-only copy); the files will also be shipped without sound |
| H-06 | Medium | GIFs whose frames say "0 s" would race about five times too fast | Fixed: delays of 0.01 s or less count as 0.1 s, as browsers do |
| H-07 | Medium | A long GIF decoded every frame at full size for every page (hundreds of MB) | Fixed: frames decoded at most 720 px, only while that page is on screen, released after |
| H-08 | Low | Camera model kept its own copies of the permission requests | Fixed: one helper, `PermissionRequests` |
| H-09 | Low | The translator note on the shared "Continue" key described only the language screen | Fixed: one note for both uses |
| H-10 | — | D-120/D-121 not yet in DECISIONS.md | Written in the same step (the review read the files first) |

---

## Audit 4: 2026-12-03 (Session 18), Stage 6 code review

`/code-review high` on the Stage 6 files (L-15). Six findings, all confirmed and
fixed; 87/87 tests afterwards, zero warnings.

| ID | Severity | Finding | Fix |
|---|---|---|---|
| G-01 | Medium | The Camera Control stayed live during the countdown and while saving: picking End or moving its zoom then made the framing jump just before recording. | Controls on only while idle, switched by the model's phase (requests numbered so a late one cannot win); picker, duration and zoom ignored while a take prepares |
| G-02 | Medium | The Camera Control zoom could take the selfie camera past its 6× cap (Apple's slider uses the camera's own range). | Clamped to the app's range; the zoom is moved back past the cap |
| G-03 | Medium | With the Camera Control overlay full screen, an open card, its tap layer and the AE/AF Lock badge stayed visible. | Hidden; an open card closes when the overlay appears |
| G-04 | Low | Starting a take while End was selected played a selection haptic (the take switches to Start) right before recording, and closed the Start/End tip. | Haptic and tip only for taps on the pill |
| G-05 | Low | A language change while the camera was paused left the Camera Control titles in the old language. | Titles reinstall whatever the camera's state |
| G-06 | Low | Volume buttons still acted as the shutter under the "Photos Access Needed" alert. | Off while that alert shows |

---

## Audit 3: 2026-12-03 (Session 18), accessibility (Stage 6.4)

Apple's automated accessibility audit (`XCUIApplication.performAccessibilityAudit`)
now runs as a UI test on every screen the Simulator can show: the first-launch
language screen, the camera screen (in its "no camera" state), and Settings
(top and scrolled). It checks contrast, labels, hit areas, Dynamic Type and
clipped text.

| ID | Finding | Fix |
|---|---|---|
| C-01 | "Continue" (white on blue) just under the contrast target | Larger, semibold text: passes as large text |
| C-02 | Slider values ("3 px", "90%") in grey | Shown in the normal text colour |
| C-03 | Frame Guidance value "Object Outline" may be cut off at large text sizes (menu) | The choice opens a list (`navigationLink` picker) |
| C-04 | Version read aloud as just "0.1.0" | Row read as one phrase: "Version, 0.1.0" |
| C-05 | GitHub footer was the raw address: not readable aloud | A sentence; the link itself opens the address |
| C-06 | Line Width slider with only five possible values | A stepper (− / +), clearer and scales with the text size |
| C-07 | Line Color swatch shown **grey** in the menu (seen in the audit screenshot, not flagged by the audit) | Swatch drawn as a coloured image |

**Accepted, with evidence (in the test, with comments):**
- Grey section headers, footers and picker values in the two standard forms
  (language screen, Settings): Apple's secondary-label colour measures just
  under 4.5:1 in light mode ("nearly passed"), exactly as in Apple's Settings
  app, and darkens with Increase Contrast. A solid background was tried and did
  not change the result, so it was undone. The camera screen gets no exceptions.
- "Text size not supported" on Settings rows in the lower half: a second test
  launches at the largest accessibility size and measures the same rows growing
  2–6× (Line Width 32 → 187 pt). The audit loses rows that larger text pushes
  off screen.

Tooling notes: the audit's log gave no element names, so the test prints each
issue's element; elements without a name were identified from the audit's own
screenshots (`xcresulttool export attachments`). One run failed with the known
Simulator start-up flake (L-11) and passed when repeated.

---

## Audit 2: 2026-12-03 (Session 17), gallery and selfie zoom cap

`/code-review high` on the new and changed files (TakeGalleryView, TakeGallery,
CameraCatalog, CameraScreen, ZoomCap), run before calling the work done (L-15).
Six findings, all confirmed against the code and fixed. 82/82 tests (unit + UI)
afterwards, zero warnings; installed on the 17e.

| ID | Severity | Finding | Fix |
|---|---|---|---|
| B-01 | Medium | One failed thumbnail load (for example an iCloud-only take while offline) hid the gallery button until the next take: the request was never repeated, and the button needed a picture. A deleted newest take could also keep showing. | Retried on every reload until an image arrives; cleared when the newest take changes; the button shows whenever there are takes, with an icon until the picture loads |
| B-02 | Medium | Returning to the app while the gallery was open reloaded its list under it, so a take deleted in Photos left the gallery pointing at nothing (title gone, no page selected). | The gallery gets a snapshot when it opens; no reload while it is open; reload when it closes |
| B-03 | Medium | The selfie cap took the lowest recommendation of **all** same-size back formats, including high-frame-rate and binned ones, which can recommend much less. | Matches size, then top frame rate, then unbinned, before taking the lowest |
| B-04 | Medium | Opening the gallery stops the camera, which turns the torch off, but the flash button still showed "on"; the next tap did nothing visible. | `stop()` switches the torch off first, so the button is right |
| B-05 | Low | The zoom range for the selfie camera was worked out again (a device search plus a scan of every back format) on every pinch step. | Cached per camera and format in CaptureService |
| B-06 | Low | Past takes could not be opened while the camera was paused, failed, or blocked, although they were in Photos. | The thumbnail shows whenever there are takes and no take is running |

Device check: capability report after the fix (S-47): back camera 1080p
1.0–6.0 (Apple's recommendation); both selfie cameras 1.0–6.0 (no
recommendation of their own; capped per D-109). Before: 128.875.

---

## Audit 1: 2026-12-03 (Session 16)

Owner request: "go through all the previous prompts. Did my request all
implemented? then do code audit … Whats the best practice of auditing this type
of project? is there trustworthy skills for it on the market? get it and run
through the code again. does the app render on every screen … how is it on
iPads?"

### 1. Method (D-108)

For a native iOS app with no server, the established practice combines:

| Check | Tool | Why |
|---|---|---|
| Compiler warnings, Swift 6 strict concurrency | `xcodebuild build` (zero warnings is rule E2) | Catches data races and unsafe sharing at compile time |
| Static analysis | Xcode static analyzer (`xcodebuild analyze`) | Logic errors, leaks, unreachable paths in Objective-C/C-level code paths |
| Data races and threading | Thread Sanitizer on the test suite (`-enableThreadSanitizer YES`) | Races at run time |
| Secrets and personal data | Pattern scan of the working tree **and the whole git history** | A secret removed later is still in history |
| Privacy | Privacy manifest vs. "required reason" APIs actually used; purpose strings | App Store requirement (R3) |
| Dead code | Declarations never referenced (script; Periphery is the usual third-party tool) | Leftovers from changed decisions |
| Screen sizes | `CameraLayoutAllScreensTests`: 38 iPhone/iPad screens, portrait and landscape | No overlap, nothing off screen |
| Security review | Anthropic's built-in `/security-review` skill | Injection, secrets, data exposure, auth |
| Code review | Anthropic's built-in `/code-review` skill (high), over the whole app folder | Correctness bugs |
| Manual read | Concurrency, recording, continuations, timers, loops | What tools miss |
| Requirements | Every owner request against the code (§2) | "Did my request all get implemented?" |
| Industry standard (reference) | OWASP MASVS / MASTG (mobile security), Apple App Review Guidelines, HIG | Checklists for a release audit (Stage 8) |

**Community audit skills:** several exist (for example jazzychad/ios-code-audit
[S-44], ivan-magda/swift-security-skill, rshankras/claude-code-apple-skills).
They are written by individuals, have few users (tens of stars), and are not
reviewed by anyone. A skill is a set of instructions that would run with full
access to the project and the shell, so installing one is itself a supply-chain
risk. None was installed. The most relevant one (ios-code-audit) was **read,
not run**, and its checklist (concurrency, API modernity, dead code, bugs,
security, performance, SwiftUI) was folded into this audit. The owner can still
choose to install one.

### 2. Requirements review: every owner request so far

✅ built and tested · 🔶 built, not yet verified on the device · ⏳ planned,
later stage · ⛔ blocked (needs hardware the owner does not have)

| Request (owner's words, short) | Status | Where |
|---|---|---|
| Free, every feature available, no ads, no tracking | ✅ | D-002, D-003; no network code |
| New directory and app "Dolly Vertigoff" | ✅ | repo |
| Research dolly zoom, film-crew practice, Dolly Zoom CAM | ✅ | RESEARCH, SOURCES |
| Staged plan; memory, architecture, plan, rules docs | ✅ | docs/ |
| Rule 1 (don't assume, ask, save sources); rule 2 (log everything) | ✅ | R1, R2 |
| Apple guidelines; native libraries and UI | ✅ | R3, R4; SwiftUI + AVFoundation only |
| English + Mongolian, chosen on first launch | ✅ (Mongolian text is the owner's pass at the end, D-048) | LanguageSelectionView |
| Choose resolution, format, duration | ✅ | FORMAT card; Duration card |
| Standard resolutions only; only the frame rates the resolution offers | ✅ | FormatCatalog |
| "What is Motion JPEG?" → hidden | ✅ | FormatCatalog |
| Choose start point: zoomed in → step forward, zoomed out → step back | ✅ | Start/End markers (D-066) |
| Walking-speed calculation removed | ✅ | D-050; no speed code anywhere |
| Flash (not for the selfie camera) | ✅ | D-049 |
| Reverse (flip) camera | ✅ | flip button |
| Bottom-sheet preview after capture, view-only; Settings toggle | 🔶 | TakePreviewView (D-072) |
| Seamless lens change; lens-boundary question and control | ⛔ | Stage 3.5: needs a multi-lens iPhone (17e has one lens) |
| Automatic zoom over the duration, smooth (not robotic) | 🔶 | D-074 ramp; owner said "smooth now" |
| Duration 1–20 s, 0.5 s steps, default 3 s | ✅ | ShotDuration, DurationCard |
| LiDAR distance above the shutter, region units | ⛔ | Stage 2.7: needs a LiDAR iPhone; DistanceFormatting is ready |
| Record audio; without the microphone, record silently with a bottom warning | ✅ | D-025, D-071 |
| iPhone + iPad, iOS 18+ | 🔶 | builds for both; iOS 18 Simulator check pending (owner: "no iOS 18 simulator for now") |
| Language changeable in Settings | ✅ | D-028 |
| Auto-save every take to Photos | ✅ | D-029, D-056 |
| Portrait-fixed controls, rotating icons, video follows the device | ✅ | D-031 |
| Countdown Off/3/5/10, default 3; sound cues; cues-during-recording toggle | ✅ | D-038, D-039 |
| Draining bars on both sides; clear of the rounded corners | 🔶 | D-036, D-098 |
| Pro controls in a panel behind a six-dots button | ✅ | ControlsPanel |
| In-app gallery of past takes; last-take thumbnail | ⏳ | Stage 5.4; the thumbnail slot is reserved |
| Smart assist (subject tracking) | ⏳ | Stage 6, optional |
| Privacy/support pages on GitHub Pages | ⏳ | Stage 8 |
| Install on the iPhone 17e over Wi-Fi | ✅ | done each session |
| Press-and-drag zoom; Start/End both ends | ✅ | D-065, D-066 |
| Top buttons each with their own card; same size | ✅ | D-078, D-096 |
| Tap to focus, hold for AE/AF lock, exposure slider | 🔶 | D-081 |
| Six-dots button next to the zoom/flip; hidden while the zoom dial is open | ✅ | D-083, D-088 |
| First-frame guide: none / transparent / outline; outline fuller and thinner | 🔶 | D-080, D-100 |
| Outline colour, width (owner: max "10px or something" → 3–11 px, the widths that can really be drawn), opacity in Settings | ✅ | D-100, A-09 |
| Cards look like the iOS 27 Camera app; selection in yellow | ✅ | D-086, D-096 |
| Zoom buttons centred; swipe left/right opens the dial; swipe up opens the panel; swipe down closes | ✅ | D-087, D-089, D-094 |
| Ring on the six-dots button when a panel setting changed; icon stays white | ✅ | D-091, D-101 |
| Options never scroll; card grows instead | ✅ | D-093, D-103 |
| Dial starts from the current zoom | 🔶 | L-12, L-13; the owner should confirm on the device |
| Public GitHub repo, non-commercial licence | ✅ | PolyForm Noncommercial 1.0.0 (Session 15) |
| No-sound warning at the bottom | ✅ | D-071, D-096 |
| One-to-one copy of the stock Camera screenshots; every card at the bottom in one place | 🔶 | D-096, D-102 |
| Circular zoom dial, cut off at the video's bottom; pill below the video | 🔶 | D-097, D-102 |
| GitHub link at the bottom of Settings | ✅ | D-099 |
| Smaller six-dots and flip buttons | ✅ | D-101, D-102 |
| Bottom controls hidden while a card is open | ✅ | D-104 |
| Same font size in every card; labels and options aligned | ✅ | D-103 (snapshots checked) |
| Cap the maximum zoom like the stock app | 🔶 | D-105 (Apple's recommended range; 6× for 17e video per Apple's spec) |
| Step toward / step back guide text | ✅ | D-106 |
| Rules: update every doc; keep a to-do list | ✅ | R7, R8, docs/TODO.md |

Nothing the owner asked for was silently dropped. The ⛔ items wait for
hardware; the ⏳ items are later stages in PLAN.md.

### 3. Findings

| ID | Severity | Area | Finding | Status |
|---|---|---|---|---|
| A-01 | High (hang) | FrameGuide.swift | A second frame request replaced the first without answering it, so the first caller waited forever (a leaked continuation). Possible when a take is stopped and restarted within a second. | Fixed |
| A-02 | High (wrong behaviour) | CameraModel.swift | With the countdown Off, the screen stays "idle" while a take prepares (permissions, start zoom, first frame). A second tap started **a second take in parallel**. A tap during the last countdown second was also ignored after the countdown loop. | Fixed |
| A-03 | Low (dead code) | FormatCatalog.swift | `aspectLabel` was unused, left from an aspect-ratio display that was never shown. | Removed |
| A-04 | Low (readability) | Camera feature | Names from superseded decisions: `ShotIsland`, `openIsland`, file `ShotBar.swift` (the pop-up "islands" and the "shot bar" were replaced by bottom cards, D-096). | Renamed: `CameraCardKind`, `openCard`, `TopBarAndCards.swift` |
| A-05 | Low | CameraLayout.swift | `bandHeight` was declared but only used by tests. | Now sizes the Start/End pill |
| A-06 | Info | Domain/DistanceFormatting.swift | Used only by tests. | Kept on purpose: the LiDAR readout (D-023) is blocked on hardware, not abandoned |
| A-07 | Medium (introduced this session) | CameraScreen.swift | The walking guide, "No sound", "last take failed" and the quality hint were each positioned on their own and drew **on top of each other** (a multi-view `@ViewBuilder` given one `.frame/.position`). | Fixed: one `VStack` |
| A-08 | Medium (introduced this session) | CameraScreen.swift | The zoom dial could **stay on screen during a take** or an interruption: the zoom control vanished mid-drag, so its drag never ended and `isZoomDialing` stayed true (also hiding the six-dots button afterwards). | Fixed: dial needs live + idle; reset on phase and camera changes |
| A-09 | Medium | FrameGuide.swift, Settings | **Half the Line Width values did nothing**: the edge is already 3 px wide and widening adds whole pixels on both sides, so 1 and 2 px both drew 3 px, and each even width matched the odd one below (measured). | Fixed: only drawable widths are offered, 3–11 px in steps of 2, labelled with the real width; stored values snap; test checks each width is drawn exactly |
| A-10 | Medium (introduced by the A-02 fix) | CameraModel.swift | A record tap right after a take could be **lost**: the phase became idle before a final `await`, while the take task still existed, so the tap cancelled the finishing task. | Fixed: idle is the last step, with no await after it |
| A-11 | Low | CaptureService.swift | When a frame request was replaced, the older caller switched the frame output off while the newer one still waited, so the newer one always timed out. | Fixed: the output stays on while any request waits |
| A-12 | Low | CameraScreen.swift | The invisible tap-to-close layer stayed when a card was hidden because the camera stopped, so the first tap on "Open Settings" was swallowed. | Fixed: layer only while the card is visible; card closed when the camera stops |
| A-13 | Low (rule R5) | ControlsPanel, TopBarAndCards | "HD", "4K", "720p", "EV", "ISO" bypassed the string catalog (`Text(verbatim:)`), so the translation pass would never see them. | Fixed: through the catalog with translator comments |
| A-14 | Low | SettingsView.swift | The Line Opacity percentage used the phone's locale instead of the app's language. | Fixed: formatted with the app's locale |

**A-01: frame-guide request could wait forever.**
- *What:* `FrameGrabber.nextImage` stored its continuation in a single slot.
  A newer call overwrote the slot; the older continuation was never resumed.
  The one-second timeout of the older call then answered the **newer** one early.
- *Why it was there:* written for one take at a time; the case of a quick
  stop-and-restart was not considered.
- *Fix:* each request has an ID. A newer request first answers the older one
  with "no frame". A timeout only ends its own request. Resuming happens outside
  the lock.
- *Avoid:* every `withCheckedContinuation` needs a proof that **every** path
  resumes exactly once, including replacement and cancellation (lesson L-14).

**A-02: second take started in parallel.**
- *What:* `recordButtonTapped` started a take whenever the phase was `.idle`,
  but the phase stays `.idle` until the countdown begins.
- *Why it was there:* the phase enum describes what the screen shows, not
  whether a take task exists.
- *Fix:* a take starts only when no take task exists; a tap while one is
  preparing cancels it. `runTake` checks for cancellation after setting the
  start zoom and after taking the first frame. The task clears itself when done.
- *Avoid:* guard actions on the **work in progress** (the task), not only on UI
  state (lesson L-14).

### 4. Checks that passed

- **Compiler:** zero warnings, Swift 6 strict concurrency.
- **Static analyzer:** no issues (`build/Audit/analyze.txt`, local).
- **Thread Sanitizer:** 75/75 unit tests pass, no races reported. Limit: the
  camera itself cannot run in the Simulator, so capture-queue code is covered
  only by the compiler's concurrency checks and the manual read.
- **Secrets / personal data:** no API keys, tokens, passwords, private keys,
  certificates, provisioning profiles, `xcuserdata`, device IDs, email
  addresses, or local paths in the working tree or anywhere in git history.
- **Network:** none. The only URL is the GitHub link in Settings, opened by the
  system. `ITSAppUsesNonExemptEncryption = NO` stays correct.
- **Logging:** no `print`, `NSLog` or `Logger` calls in the app. DEBUG-only
  diagnostics (`CapabilityReport`, `TakeLog`) are compiled out of Release.
- **Privacy manifest:** the only required-reason API used is UserDefaults,
  declared with `CA92.1`. No tracking, no collected data. Camera, microphone
  and Photos purpose strings present.
- **Force unwraps / `try!` / `fatalError`:** no `try!`. Two force unwraps and
  one `fatalError`, each with a proven invariant: the preview layer cast
  (`layerClass` guarantees the type), a constant URL literal, and
  `init(coder:)` (never used: no storyboards).
- **Loops, timers, switches:** no `while`/`repeat` loops. The countdown loop is
  bounded (`stride`). The zoom timeline timer is cancelled on every finish path
  and stops itself at the planned duration; the recorder has a safety limit
  (duration + 2 s). Switches over the app's own enums are exhaustive with no
  `default`, so a new case cannot be missed. The ten `default:` branches all
  cover system enums or option IDs, and each falls back to the safe choice:
  permission "denied/restricted" → no access; gesture "ended/cancelled" → reset;
  unknown interruption → "will resume shortly"; unknown option ID → Auto;
  unknown size or codec → its raw name.
- **Deadlocks:** no semaphores, no `DispatchQueue.sync`, no nested locks. The
  single lock (`OSAllocatedUnfairLock` in FrameGrabber) is never held while
  calling out. Actor calls are `async`; no actor waits on itself.
- **`nonisolated(unsafe)`:** one: `CaptureService.session`, which AVFoundation
  documents as safe to hand to the preview layer; all configuration happens on
  the actor's queue.
- **Security review skill:** no findings (all candidates examined and
  dismissed: fixed GitHub URL, clamped settings values, Core Image only, DEBUG-only
  diagnostics, test-only file writes).
- **Screen sizes:** layout holds on all 38 screens tested (§5).

### 5. Screen sizes: iPhone and iPad

`CameraLayoutAllScreensTests` checks every iPhone and iPad size iOS 18 runs on
(SE, mini, standard, Plus, Pro, Pro Max, Air; iPad mini, iPad, Air 11 and 13,
Pro 11 and 13, Home-button iPad), with the status bar shown and hidden, and
iPads in landscape. On each: the video keeps its 9:16 (or 16:9) shape and stays
on screen; the Start/End band is at least 16 pt below the video and clear of the
screen edge; the shutter and dial sit inside the video; the side buttons are on
screen; the top controls clear the warnings.

- **iPhone:** full-width video on every model with a Home indicator. On the
  iPhone SE (Home button) the video shrinks a little to leave room for the band.
- **iPad portrait:** the 9:16 video is narrower than the screen, centred, with
  black on both sides; controls sit at the bottom as on iPhone; cards are
  limited to 560 pt wide.
- **iPad landscape:** full-width 16:9 video, controls below it.
- **Not yet checked:** how this looks on a real iPad (no camera in the
  Simulator, and the owner has no iPad session planned); Split View shows the
  "camera isn't available" message, as the system requires.

### 6. Code review skill

`/code-review high DollyVertigoff/` (Anthropic's built-in skill) reported 8
findings: 4 important (A-07, A-08, A-09, A-10) and 4 minor (A-11, A-12, A-13,
A-14). Every one was checked against the code (A-09 also by measurement) and
fixed. Three came from this session's own changes (A-07, A-08, A-10), which is
why the review runs after every large change, not only once.

It also checked and dismissed: Mongolian translations missing for the new
strings (allowed: the owner translates at the end, D-048), and the zoom cap's
units (`systemRecommendedVideoZoomRange` uses the same units as
`videoZoomFactor`; worth one look on a multi-lens iPhone).

After the fixes: 76/76 unit tests and 1/1 UI test pass on the iPhone 17
Simulator, zero warnings.

**Lesson (L-15):** a big UI rewrite needs a review pass before it is called
done; three of the eight findings were introduced the same day. Run the
code-review skill after each large change, then fix and re-test.
