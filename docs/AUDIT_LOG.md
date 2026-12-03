# Audit Log

Every audit of the code and of the requirements, newest first. Each finding
has an ID (A-xx), what was wrong, why it was there, how it was fixed, and how
to avoid it (rule R2). Rule R7: update this file whenever an audit runs or a
finding is fixed.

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
