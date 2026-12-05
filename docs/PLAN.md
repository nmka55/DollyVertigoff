# Staged Plan

Each stage ends with something that builds and can be checked. A stage starts
only when the open questions that block it (listed per stage) are answered.
Record the answers in `DECISIONS.md` first. Mark progress here and in
`MEMORY.md`.

Legend: ✅ done · 🔄 in progress · ⏳ not started · ⛔ blocked by an open question

---

## Owner's feature list (2026-12-02, recorded word for word as requirements)

| # | Requirement | Stage |
|---|---|---|
| F1 | Free app, all features available | all (D-002) |
| F2 | Choose resolution freely | 4 |
| F3 | Choose format freely (meaning to be confirmed, Q-01) | 4 |
| F4 | Choose video duration (range to be confirmed, Q-02) | 3–4 |
| F5 | Choose starting point: start zoomed in and zoom out while the person steps forward, **or** start zoomed out and zoom in while the person steps back | 3 |
| F6 | ~~Calculate the walking speed for the capture~~ **Removed by the owner (D-050)** | — |
| F7 | Flash | 2 |
| F8 | Reverse (switch front/back) camera | 2 |
| F9 | After capture, a bottom sheet pops up to preview the result | 5 |
| F10 | User sets zoom level and camera lens | 2–3 |
| F11 | If the zoom range needs a lens change during capture, make the transition seamless | 3 |
| F12 | Pressing capture automatically zooms in or out over the chosen duration | 3 |
| F13 | ~~English and Mongolian, chosen on first launch~~ **Withdrawn: English only** (owner, 2026-12-03, D-128) | 1 |
| F14 | Follow Apple's guidelines; use native libraries and UI | all |

Added from the owner's answers (Session 2, 2026-12-02):

| # | Requirement | Stage | Decision |
|---|---|---|---|
| F15 | Every format setting available: resolution, codec, fps, HDR, aspect ratio, container | 4 | D-021 |
| F16 | Duration 1–20 s | 3–4 | D-022 |
| F17 | LiDAR distance (only on devices with LiDAR) shown at the bottom, above the capture button, in the phone's region units. No manual input | 2–3 | D-023 |
| F18 | Lens-boundary question (switch with a hiccup vs. stay with lower quality) + a camera-screen control "switch automatically / stay on lens" | 3 | D-024 |
| F19 | Record audio | 2 | D-025 |
| F20 | iPhone + iPad, iOS 26+ (was 18+) | all | D-026, D-140 |
| F21 | ~~Language changeable in the app's Settings~~ **Withdrawn** (D-128) | 1 | D-028 |
| F22 | Auto-save every take to Photos | 5 | D-029 |
| F23 | Settings toggle: open the preview after capture automatically | 5 | D-030 |
| F24 | Controls fixed in portrait; icons rotate with the device; video follows the device orientation | 2 | D-031 |
| F25 | Countdown timer, default 3 s | 3 | D-032 |
| F26 | Pacing cues, sound and visual | 3 | D-033 |

Added from the owner's answers (Session 3, 2026-12-02):

| # | Requirement | Stage | Decision |
|---|---|---|---|
| F27 | Format lists = exactly what the system offers; container MOV | 4 | D-034 |
| F28 | Duration slider only, whole seconds, default 3 s | 3–4 | D-035, D-130, D-135 |
| F29 | While recording: semi-transparent progress bars on both sides that drain over the take; no other guidance; distance measured only before the take | 3 | D-036 |
| F30 | Lens-boundary answer remembered; default "switch automatically" | 3 | D-037 |
| F31 | Sound cues only in the countdown; Settings toggle "sound cues during recording" (off) | 3 | D-038 |
| F32 | Countdown 3 s (default) / 5 s / 10 s; no Off (D-131) | 3 | D-039, D-131 |
| F33 | Pro manual controls in a retractable panel opened by a six-grid button | 4 | D-042 |
| F34 | Preview is view-only | 5 | D-043 |
| F35 | In-app gallery of past takes | 5 | D-044 |
| F36 | Smart assist (optional, later) | 6 | D-046 |
| F37 | Privacy and support pages on GitHub Pages (or a similar free host) | 8 | D-047 |

Added from the owner's answers (Session 4, 2026-12-02):

| # | Requirement | Stage | Decision |
|---|---|---|---|
| F38 | No flashlight with the selfie camera (the flash button is hidden) | 2 | D-049 |
| F39 | No walking-speed calculation anywhere (F6 removed) | 1, 3 | D-050 |
| F40 | Gallery reads past takes from Photos (Photos access; Limited is enough) | 5 | D-051 |
| F41 | Six-grid button uses SF Symbol `square.grid.3x2` | 4 | D-052 |
| F42 | Gallery opens like in Apple's Camera app (last-take thumbnail) | 5 | D-053 |
| F43 | ~~Language buttons in their own script~~ **Withdrawn** (D-128) | 1 | D-054 |
| F44 | Default zooms: start on the highest lens button, end on 1× | 3 | D-129 |
| F45 | Lens choice in the top bar (Auto or one lens), multi-lens phones only; turns lens switching off | 4 | D-129 |
| F46 | Lens switching in the controls panel: Auto or One Lens | 4 | D-129 |
| F47 | Flash button hidden while capturing | 3 | D-132 |
| F48 | Guides in the controls panel: Rule of Thirds (default), Golden Ratio, Off; Outline and Transparent Frame only with stabilization Off; magenta, thin, 90% | 4 | D-145 |
| F49 | Default stabilization: the strongest the format supports | 4 | D-146 |

---

## Stage 0: Foundation ✅ (2026-12-02)

- New directory `PERSONAL_PROJECTS/DollyVertigoff`. Xcode project with app
  and unit-test targets, a shared scheme, and synchronized folders.
- String Catalog with en + mn. Empty privacy manifest. Asset catalog.
- Research, rules, architecture, plan, decisions, log, and memory docs.
- **Verified:** Simulator build with no compiler warnings;
  `LocalizationTests` passed; the built app contains `mn.lproj` and
  `PrivacyInfo.xcprivacy`.

## Stage 1: App shell, language, settings, maths ✅ (the iOS 18 check fell away with D-140)

> **Session 27 (D-128):** the language parts of this stage (1.1 spike, 1.2 language
> screen, language in 1.4 Settings) were removed at the owner's request. The app is
> English only. The text below is kept as history.

**Unblocked.** English is preselected (D-045). The buttons read "English"
and "Монгол", each in its own script and never translated (D-054). **Strings:** English only, each with a
translator comment. The owner translates Mongolian at the end (D-048).

1.1 **Spike (RI-1):** test runtime language switching. Try SwiftUI `\.locale`
    at the root. Check `Text`, `String(localized:)`, alerts, `ShareLink`,
    `VideoPlayer` controls, and system permission alerts. Log what follows the
    in-app language and what stays in the system language. Then pick the
    approach and record it as a decision.
1.2 First-launch language screen (English / Монгол). Standard controls.
    Shown once (HIG onboarding: fast, no extra steps). The language can be
    changed later in Settings (D-028).
1.3 `AppSettings` (@Observable + UserDefaults). Add `CA92.1` to the
    privacy manifest in the same change.
1.4 Settings screen (`Form`): language (D-028), "Open preview after
    capture" toggle (D-030, default on per D-040), "Sound cues during
    recording" toggle (D-038, default off), plus about and privacy-policy
    links (the URL comes in Stage 8).
1.5 `Domain/` maths: `ShotPlan`, `DollyZoomMath` (linear z(t) only;
    duration limited to 1–20 s, D-022). **No speed or walking-distance
    calculation** (D-050). Full unit tests for the zoom profile and
    clamping. Distance
    formatting in the phone's region units (D-023), with tests for metric,
    US, and UK locales (RI-12).
1.6 `InfoPlist.xcstrings` for the display name and, later, purpose strings.

**Exit:** language choice works and is logged; maths tests pass; zero
warnings; both languages reviewed for truncation.

**Status (Session 6, 2026-12-03):**
- 1.1 ✅ Spike done; result is D-057 (RESEARCH §8.1).
- 1.2 ✅ `LanguageSelectionView`: English preselected, endonym rows, Continue.
  The screen switches language live (D-060, provisional).
- 1.3 ✅ `AppSettings`; `CA92.1` declared in `PrivacyInfo.xcprivacy`.
- 1.4 ✅ `SettingsView`: language, preview toggle (on), sound-cue toggle
  (off), version. The privacy-policy link waits for Stage 8.
- 1.5 ✅ `ShotDuration`, `ShotPlan`, `DollyZoomMath`, `DistanceFormatting`,
  with unit tests.
- 1.6 ⏸ Deferred to Stage 2. There are no Info.plist strings to localize
  yet: the display name is a brand (D-007), and the purpose strings arrive
  with the permissions.
- Exit: language ✅, maths tests ✅, zero warnings ✅. Truncation review ⏸
  until the owner's Mongolian pass (D-048). **iOS 18 run ⏳**: needs an iOS
  18 Simulator runtime (a large download; asking the owner) or a device.

## Stage 2: Camera basics 🔄 (done on iPhone 17e; multi-lens and LiDAR checks need another device)

Unblocked (Q-13 answered: D-049). iPad windows per
D-041 (rearrange if possible). Distance before the take only (D-036).

2.1 Camera **and microphone** permission (D-025) at first entry to the
    camera screen, with HIG-style purpose strings (English with translator
    comments; Mongolian in the owner's pass, D-048). A clear denied state with a button that
    opens Settings.
2.2 `CaptureService` actor (AVCam pattern [S-11]), session lifecycle,
    interruption handling, system pressure.
2.3 `CameraCatalog`: discover back virtual cameras and their lenses, and
    front cameras. Lens labels use `displayVideoZoomFactorMultiplier`. Never
    hard-coded (D-015).
2.4 Preview (`PreviewView`). Orientation per D-031: the iPhone interface is
    locked to portrait, controls never move, icons rotate using
    `AVCaptureDeviceRotationCoordinator`, and recordings follow how the
    device is held. iPad windows: rearrange if possible (D-041).
2.5 Lens picker and zoom control (F10). Front/back switch (F8).
2.6 Torch (F7): only when `hasTorch`; light level if supported. **Hidden
    while the selfie camera is active** (D-049).
2.7 **LiDAR spike (RI-9)** on a device with LiDAR: can it run alongside
    the multi-lens camera, how long does switching inputs take, and is the
    depth reliable at shooting distances? Then the distance readout above
    the capture button (D-023), **measured only before the take and stopped
    while capturing** (D-036). Hidden on devices without LiDAR.
2.8 Log the device test results (RI-5, RI-6, RI-9).

**Exit:** on at least one multi-lens iPhone, every lens can be previewed and
zoomed; torch and front/back switching work; interruptions recover.

**Status (Session 8, 2026-12-03):**
- 2.1 ✅ Camera permission when the camera screen first appears, with a
  purpose string (D-063) and a denied state with an Open Settings button.
  Microphone moves to the first Record tap (D-062, proposed).
- 2.2 ✅ `CaptureService` actor; interruption and runtime-error handling.
  Interruptions are **not yet exercised on a device**.
- 2.3 ✅ `CameraCatalog`, verified by the device report (RESEARCH §10.1).
- 2.4 ✅ Aspect-fit preview with a rotation coordinator; icons rotate from
  the back camera's horizon-level angle (D-031).
- 2.5 ✅ Zoom presets from device values (17e: 1× and 2×), pinch zoom,
  front/back switch.
- 2.6 ✅ Torch, hidden for the selfie camera (D-049); the 17e back camera has
  one.
- 2.7 ⛔ **LiDAR spike blocked:** the 17e has no LiDAR. Needs a LiDAR iPhone
  or iPad.
- 2.8 ✅ Device facts logged (RESEARCH §10.1).
- Exit: single-lens path verified on the 17e (the owner confirmed the camera
  runs). The **multi-lens part of the exit criterion is open** until a
  multi-lens iPhone is available. Layout D-061 is still provisional.

## Stage 3: Dolly-zoom engine ✅ (in use on the iPhone 17e; shipped in 1.0)

Unblocked (Q-18 to Q-22 and Q-28 answered).

3.1 **Spike (RI-2):** per-frame `videoZoomFactor` updates while recording.
    Compare a CADisplayLink-paced driver with a timer on the capture actor.
    Measure smoothness in the recorded file.
3.2 `RecordingController`: `AVCaptureMovieFileOutput`, start the timeline on
    the recording-started callback, stop at T, `maxRecordedDuration` as a
    safety limit. **Test that the output duration ≥ T** (competitor bug,
    RESEARCH §5).
3.3 `ZoomDriver` with the linear profile (D-014). Both directions (F5, F12).
3.4 Guidance:
    - **Before the take**, LiDAR devices only: distance above the capture
      button (D-023). **No speed** (D-050).
    - **Countdown:** Off / 3 / 5 / 10 s, default 3 s (D-039), with sound and
      visual cues (D-038).
    - **During the take**, all devices: semi-transparent progress bars on
      both sides that drain over the duration (D-036), plus haptics if
      testing shows they are not audible (RI-11). No sound unless the
      Settings toggle is on (D-038, off by default).
3.5 **Lens switching (F11, F18, RI-3):** the D-024 question and the
    camera-screen control "switch automatically / stay on lens". The answer
    is remembered; the default is "switch automatically" (D-037). Use
    `…LockedWithDevice` on iOS 27+, with the iOS 18–26 fallback (RESEARCH
    §6.11). Device
    matrix: each lens pair, zoom in and out, bright and dim light, with and
    without exposure/WB lock, each stabilization mode. Log the size and
    timing of each visible jump. Pick defaults from the data, then record the
    decision.

**Exit:** on a test device, a 2×→1× and a 1×→2× take each keep the subject's
size stable to the eye when the walker paces the move over the duration,
using the progress bars. Output duration is
correct. Lens-switch findings are logged.

**Status (Session 9, 2026-12-03):**
- Added by the owner: the **press-and-drag zoom dial** (D-065); **Start/End
  markers** (D-066); the **shot bar** on the camera screen (D-067).
- 3.1 🔄 Zoom timeline on the capture queue at ~120 updates/s, driven by
  `recordedDuration` (D-068). Smoothness to be judged on the 17e.
- 3.2 ✅ `CaptureService.record`: movie output plus microphone, rotation
  angle, stop at the planned duration, safety limit. DEBUG `TakeLog`
  records planned vs. recorder vs. file duration for the device check.
- 3.3 ✅ Linear profile in both directions (Start/End).
- 3.4 ✅ Countdown Off/3/5/10 with beeps (D-069 provisional); draining bars
  on both sides; no speed (D-050); optional sound cues during the take
  (Settings, off). Haptics during the take: not added (RI-11 untested).
- 3.5 ⛔ Lens switching: no multi-lens test device yet.
- Also built: Photos access first (D-056), then the microphone (D-071
  provisional); auto-save to Photos (D-029); take identifiers stored for the
  gallery (D-051); view-only preview sheet (D-072); leftover temporary files
  cleared at launch.
- Not done yet: lens-switch device matrix (3.5); exit check on the device
  (owner to record takes).

## Stage 4: Capture settings ✅ (in use on the iPhone 17e; shipped in 1.0; multi-lens parts under Stage 2)

Unblocked (Q-30 answered: D-052).

4.1 Read the formats each device supports (resolution, frame rate, HDR,
    codecs from `availableVideoCodecTypes`) [S-08, S-09]. List **exactly
    what the system offers** for the current camera (D-034): resolution,
    aspect ratio (from the formats), codec, fps, HDR. Container is MOV. The
    system's default is preselected where one exists. No cropping, no
    re-encoding.
4.2 Duration Stepper: 1–20 s, 0.5 s steps, default 3 s (D-035).
4.3 Save settings. Restore the last setup on launch (HIG launching).
4.4 Quality hint when the zoom range needs upscaling
    (`videoZoomFactorUpscaleThreshold`).
4.5 If disk space is checked before recording, add `E174.1` to the privacy
    manifest (R3).
4.6 **Pro manual controls panel** (D-042): focus, exposure (ISO and
    shutter), white balance, stabilization. Only what the device supports
    (D-015). A retractable panel opened by a six-grid button using SF Symbol
    `square.grid.3x2` (D-052), like the iOS 27 Camera app (RESEARCH §6.14).

**Status (Session 11, 2026-12-03):**
- 4.1 ✅ Formats read from the device: resolution + aspect, frame rate, color
  (SDR/P3/HDR/Apple Log), codec; applied with `activeFormat`, frame
  duration, `activeColorSpace`, movie-output codec (D-076). Remembered per
  camera.
- 4.2 ✅ Duration (D-035, now a top-bar island, D-075).
- 4.3 🔄 Remembered: duration, countdown, formats. Not yet remembered: lens
  and zoom markers (they reset to the defaults per camera).
- 4.4 ✅ Quality note when a marker zooms past the format's upscale
  threshold.
- 4.5 ⏸ Disk-space check not added. No need found yet; `E174.1` only if one
  is added.
- 4.6 ✅ Controls panel behind the six-squares button: focus, exposure (EV,
  ISO, shutter), white balance (K), stabilization (D-077).
- Owner request during the stage: same-size top buttons (D-078) ✅.
- **Not verified on the device yet:** format switching (especially HDR/Log
  and 4K), pro controls, the stabilization effect, the quality note.
- **Session 12 (owner requests):** standard sizes only and frame rates per
  size and color (D-079); tap to focus, AE/AF Lock, sun slider (D-081);
  controls button beside the lens buttons, hidden while dialling (D-082,
  D-083); frame guidance (D-080). Device checks pending (RI-14).
- **Sessions 13–16 (owner requests, UI):** iOS 27 Camera look, one-to-one with
  the owner's screenshots (D-086, D-096); cards at the bottom (D-096, D-104);
  measured bottom-anchored layout (D-102); circular dial (D-097); one font set
  and aligned columns (D-103); outline colour/width/opacity (D-100); zoom cap at
  Apple's recommended range (D-105, Q-42 for the selfie camera); walking guide
  (D-106). First audit done (AUDIT_LOG, D-108). Device checks pending.

## Stage 5: Review sheet and export ✅ (gallery in use on the iPhone 17e; shipped in 1.0)

**Unblocked** (Q-32 and Q-33 answered: D-055, D-056).

5.1 Bottom sheet (F9): `.sheet` with medium/large detents and a grabber, an
    AVKit `VideoPlayer` that loops, swipe to dismiss (HIG sheets [S-19]).
    Opens automatically after capture when the Settings toggle is on
    (D-030; default **on**, D-040). **View-only** (D-043).
5.2 **Every take is saved to Photos automatically** (D-029). Photos access
    is read/write with `NSPhotoLibraryUsageDescription` (D-051); Limited is
    enough because the app's own takes are included [S-35]. **Without
    Photos access, recording is not allowed** (D-056). The screen explains
    why and has a button that opens the app's page in Settings. Share,
    delete, and edit of the take happen in the Photos app (D-043).
    *Proposed timing (agent, per HIG [S-15]):* ask for Photos access when
    the record button is first tapped, the moment the need is obvious.
5.3 Clean up temporary files.
5.4 **Gallery of past takes** (D-044). Reads from Photos using the stored
    local identifiers of the app's own takes (D-051). Opens from a
    last-take thumbnail, placed as in Apple's Camera app; match it against
    the current Camera app on a device (D-053). **View-only** (D-055),
    like the preview.

**Status (Session 17, 2026-12-03):**
- 5.1 ✅ Preview sheet (D-072), opens after capture by default (D-040).
- 5.2 ✅ Auto-save to Photos; no recording without access (D-056).
- 5.3 ✅ Temporary takes removed after saving / previewing, leftovers at launch.
- 5.4 ✅ Gallery built (D-110): round last-take thumbnail bottom-left, full-screen
  viewer, swipe between takes, looping, view-only; deleted takes drop out.
  **Not verified on the device yet.**

## Stage 6: Native polish 🔄 (6.1, 6.3, 6.4 built in Session 18; 6.2 and 6.5 wait for the owner)

6.1 Camera Control (iPhone 16 and later) and hardware-button capture [S-18].
6.2 Optional LockedCameraCapture extension (launch from the Lock Screen or
    Control Center) [S-11]. Ask the owner before adding extension targets.
6.3 TipKit tips for first use (HIG onboarding [S-16]).
6.4 Haptics, VoiceOver labels, Dynamic Type, Reduce Motion, landscape layout.
6.5 **Smart assist** (D-046): Vision-based subject tracking that corrects
    the zoom live. Optional; only after the core works.

**Status (Session 18, 2026-12-03):**
- 6.1 ✅ Volume buttons and Camera Control press = shutter; Camera Control
  zoom, Start/End and duration where the phone has one (D-111). Whether the
  17e has a Camera Control is read from the device report.
- 6.2 ❓ Q-43 (Lock Screen launch needs an extension target).
- 6.3 ✅ Three first-use tips (D-113).
- 6.4 ✅ Haptics for idle moments (D-112; RI-11 device check), Large Content
  Viewer, Reduce Motion, accessibility audit as a UI test (D-114). Landscape:
  iPad landscape covered by `CameraLayout` (D-102); iPhone stays portrait (D-031).
- 6.5 ❓ Q-44 (smart assist now or after test takes).
- Not verified on the device yet: buttons, Camera Control, tips, haptics.
- **Session 22 (owner request): first-launch onboarding** (D-120): intro pages,
  language, permissions page; automatic stabilization by default (D-121). The
  intro pictures come from the owner (Gemini); built-in animations stand in.

## Stage 7: Quality pass 🔄 (audits 1–11 done; device matrix needs more iPhones)

7.1 UI tests with a stand-in camera mode, so the flows run in the Simulator.
7.2 Device matrix across lens configurations: single-lens, dual, triple, and
    front.
7.3 Performance and thermal behaviour over repeated takes. Memory and leaks.
7.4 Full pass (English only since D-128). Light and dark mode where relevant.
    Accessibility audit.

## Stage 8: App Store release ✅ (version 1.0 live, 2026-12-05)

Hosting decided: GitHub Pages or a similar free host (D-047).

8.1 Re-read the App Review Guidelines sections marked "summary only" (RI-7).
8.2 App icon (Icon Composer). Launch screen per the HIG. **Icon done in Session 20 (D-118); launch screen still to check.**
8.3 Privacy policy and support URLs. Privacy label ("Data Not Collected" if
    still true). Final privacy manifest check.
8.4 ~~The owner's Mongolian translation pass~~ (withdrawn, D-128). Screenshots
    from real devices (2.3.3), and metadata in English.
8.5 Remove all placeholder content (2.1). TestFlight. Submit.

**Status (Session 21, 2026-12-03):**
- First App Store package built: version 1.0 (1), `build/Export/DollyVertigoff.ipa`
  (D-119). The owner uploads it.
- 8.1 ⏳ Re-read the "summary only" App Review sections before submitting.
- 8.2 ✅ Icon (D-118). Launch screen: generated, plain (HIG: no text).
- 8.3 🔄 Privacy policy and support pages published (D-122):
  https://nmka55.github.io/DollyVertigoff/privacy.html and
  https://nmka55.github.io/DollyVertigoff/support.html. **Still needed:** a
  "Privacy Policy" link inside the app (5.1.1(i) [S-51]) and a new build.
  Privacy label: "Data Not Collected".
- 8.4 ✅ Translation pass no longer needed: English only (D-128). Screenshots ⏳ (owner).
- 8.5 ✅ No placeholder content found (scan); debug-only code excluded from Release.

**Status (Session 43, 2026-12-04):**
- 8.3 ✅ "Privacy Policy" link inside the app (D-126). The live privacy page still mentions
  the removed language setting; the fixed page waits in `site/` for the owner's OK to
  republish.
- 8.3 ✅ Privacy page republished without the language setting (Session 45).
- 8.5 ✅ **Live on the App Store** (checked 2026-12-05, https://apps.apple.com/app/id6842334896); submitted 2026-12-04 16:02 UTC: build 1.0 (4), listing in `docs/APP_STORE.md`, tag `v1.0-build4` (Session 48).
- 8.5 ✅ **Build 1.0 (4)** (How to Film, swipe-down gallery, Audits 11–12) archived for
  TestFlight (Session 45); before it, **build 1.0 (3)** archived and opened in the Organizer for TestFlight public
  testing (Session 42). The owner uploads it and fills in the test information; the first
  external build goes through Beta App Review [S-53].
- Audit 11 before pushing (readability, comments, Apple rules, iOS 26 APIs).
- iOS 26: the minimum is 26.0 and every API used exists there (compiler check, zero
  warnings). Not run on an iOS 26 Simulator: the owner chose compiler checks only.

**Status (Session 52, 2026-12-05):** Stage 8 done. Version 1.0 (build 4) is live:
https://apps.apple.com/app/id6842334896. 8.1 closed: approved, and no App Review message reached this project. 8.4:
screenshots uploaded, 8 iPhone (6.3") and 8 iPad (13"), D-168. Still open from earlier
stages: Stage 2 and 4 multi-lens and LiDAR checks (need another device), Stage 6.2 and 6.5
(Q-43, Q-44), Stage 7's device matrix.
