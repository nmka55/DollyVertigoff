# Project Memory

A short snapshot for whoever picks this up next. Keep it current (R2). Details
live in the linked docs. This file only points to them.

_Last updated: 2026-12-05 (Session 52)_

## What this is

**Dolly Vertigoff**: a free iPhone and iPad camera app that records
dolly-zoom ("vertigo effect") videos of 1–20 s. **Version 1.0 is live on the App
Store** (https://apps.apple.com/app/id6842334896). The user picks a start and end zoom, a duration
(slider, whole seconds, default 3 s, D-135) and, on multi-lens iPhones, a lens (D-129). On
devices with LiDAR, the app measures the distance to the subject **before** the take.
After a countdown (3, 5 or 10 s, default 3 s, with sound, D-131), it records video with
audio, zooming at an even speed (D-137) while the person filming walks toward or away from
the subject. During the take: progress bars draining on both sides of the screen and a short
hint saying which way to walk. Guides: Rule of Thirds (default) or Golden Ratio; an outline
or see-through first frame only with stabilization Off (D-145); the strongest stabilization
by default (D-146). A "?" button opens How to Film with Pip and Toffee (D-160). Takes are saved to Photos
automatically. A view-only preview opens afterwards (Settings toggle, on by
default), and there is a gallery of past takes read from Photos (read/write
access, Limited is enough: D-051). No flashlight with the selfie camera
(D-049). The gallery and preview are view-only (D-043, D-055). Without
Photos access the app does not record (D-056). Format options are exactly
what the system offers (MOV container). Pro manual controls live in a
retractable panel behind a six-grid button. Everything is free (D-002). **English
only** (D-128, Session 27: the owner dropped Mongolian; no language screen or
setting). Native Apple frameworks only.

Owner requirements: `PLAN.md` F1–F37. The original app it improves on:
"Dolly Zoom CAM", last updated in 2020 (`RESEARCH.md` §5).

## Current state

- **Now (Session 52, 2026-12-05):** version 1.0 (build 4) is **live on the App Store**. The
  app code on `main` is the same as tag `v1.0-build4`; only docs, the README and the Mac
  tools changed since. Open: Q-43, Q-44, Q-45 (later versions); the Lens features need a
  multi-lens iPhone; the owner revokes the App Store Connect API key. Everything else in
  `docs/TODO.md` is closed.

### History by session, oldest first (details in `DEVELOPMENT_LOG.md`)

- **Stages 0–1 ✅. Stage 2 🔄** (single-lens path verified on the iPhone 17e).
  **Stage 3 🔄 built:** Start/End markers, press-and-drag zoom dial, shot bar
  and countdown/duration as **top-bar pills with pop-up islands** (D-075),
  countdown beeps, recording with a **smooth ramp-driven** linear zoom
  (D-074), draining bars, auto-save to Photos, view-only preview. Device: the
  file is never shorter than planned (+~0.2 s; S-41). 38/38
  Simulator tests pass. Installed on the 17e; **device checks pending**: the
  owner records takes, then pull `Documents/take-log.txt` (D-068 exit
  check).
- **Stage 4 🔄 built:** controls panel (six squares): resolution/aspect,
  frame rate, color (SDR/P3/HDR/Log), codec, focus, exposure (EV/ISO/shutter),
  white balance (K), stabilization; formats remembered per camera;
  quality note; five same-size top buttons. 50/50 iPhone Simulator tests.
  Device checks pending.
- **Session 12 additions:** standard sizes only (D-079), tap to focus / AE-AF
  lock / sun slider (D-081), controls button next to the lens buttons (D-082,
  D-083), frame guidance None/Transparent/Outline (D-080). 55/55 iPhone
  Simulator tests.
- **Session 13:** iOS 27 Camera look (D-086: black cards, dot-selected tinted
  text, FORMAT card, bare top icons, cards at the bottom), Outline default and
  bolder (D-085), Motion JPEG hidden (D-084), swipe up for the panel (D-087),
  centred zoom with the controls button above flip (D-088), swipe to open the
  dial (D-089).
- **Sessions 14–15:** iPad test run; public GitHub repo with the PolyForm
  Noncommercial licence (D-095).
- **Session 16:** one-to-one copy of the owner's iOS 27 Camera screenshots
  (D-096): every card at the bottom, ‹ / × buttons, "HD / 30" readout, Start/End
  pill styled like the mode switcher. Layout **measured and anchored to the
  video's bottom** (`CameraLayout`, D-102), tested on 38 iPhone/iPad screens.
  Circular zoom dial (D-097) starting from the current zoom (L-13). One font set
  and column-aligned options in every card (D-103); bottom controls hidden while
  a card is open (D-104). Coloured, thinner, fuller outline with Settings for
  colour/width/opacity (D-100). Zoom capped at Apple's recommended range: 1–6×
  on the 17e back camera (D-105). Walking guide (D-106). Rules R7/R8 and
  `docs/TODO.md` (D-107). **First audit** (AUDIT_LOG.md): fixed a possible hang
  (A-01) and a parallel-take race (A-02); the code-review skill found 8 more
  (A-07 to A-14), all fixed. 76/76 unit tests, 1/1 UI test, Thread Sanitizer clean.
- **Session 17:** selfie camera capped at the back camera's 6× (D-109, Q-42
  answered); **gallery of past takes built** (D-110, Stage 5.4): round
  thumbnail bottom-left, full-screen viewer, view-only. Code review found 6
  issues (AUDIT_LOG B-01 to B-06), all fixed. Selfie cap confirmed 1–6× on the 17e.
- **Session 18 (Stage 6):** volume buttons and Camera Control press as the
  shutter; Camera Control zoom, Start/End and duration where available (D-111);
  idle-only haptics (D-112); first-use tips (D-113); accessibility audit as a UI
  test, Large Content Viewer, Reduce Motion (D-114). 87/87 tests. Q-43 and Q-44
  open. Installed on the 17e over USB (Session 19). The 17e has **no Camera
  Control** [S-49]; its hardware shutter is the volume buttons. Warnings now sit
  just above the zoom buttons (D-115); the "zoom is digital" note shows only
  for 5 s after a zoom change, on the open dial (D-116).
- **iPhone 17e:** one back lens, no LiDAR, no front torch (RESEARCH §10.1).
  Lens switching and LiDAR wait for another device.
- **Session 20:** Photos limited-access reminder turned off (D-117); app icon
  from the owner's Gemini design as a layered Icon Composer icon (D-118).
  Both installed on the 17e over USB.
- **Session 21:** first App Store package, version 1.0 (1), exported to
  `build/Export/DollyVertigoff.ipa` (D-119) for the owner to upload. Before
  review: privacy policy and support URLs, Mongolian texts, screenshots.
- **Session 22:** first-launch onboarding (intro → language → permissions →
  camera, D-120) and automatic stabilization (D-121). Intro pictures pending
  pictures added (owner's ChatGPT videos).
- **Session 23:** second full analysis (AUDIT_LOG Audit 6), green after three
  review rounds. Open: Q-43, Q-44, Q-45; Mongolian texts before App Review.
- **Session 24–25:** App Store texts; privacy and support pages live on GitHub
  Pages (D-122); tips sized to their text (D-123); default 1080p 60 fps, preview
  picture fixed, full-height preview (D-124); press haptics (D-125); Privacy
  Policy link in Settings (D-126). **Build 1.0 (2)** is the one to upload (it has
  the in-app privacy link); it is in the Organizer.
- **Session 26:** zoom and bars no longer hold 1–2 s at the start of a take
  (D-127, `TakeTimeline`): they follow the time since the record request; the
  recorder's clock only ends the take. Review fixes M-02 to M-05 (AUDIT_LOG
  Audit 7). M-01 needs one device take: read `startedCallbackAfter` and
  `firstFrameWrittenAfter` in `Documents/take-log.txt`.
- **Session 27:** **English only** (D-128). Language screen, setting, in-app
  locale, Mongolian strings and the `mn` region removed. First launch: intro →
  permissions → camera. Build 2 still has the language screen and the start
  delay, so a **build 3** is needed for review.
- **Session 28:** default zooms = highest lens button → 1× (D-129); Lens card in
  the top bar and Lens Switching tile in the controls panel, multi-lens phones
  only, **not tried on hardware** (the 17e has one lens) (D-129); duration in
  0.1 s with a slider (D-130); countdown 3/5/10 only (D-131); flash hidden while
  capturing (D-132). Review Audit 8 fixed; N-08 (Camera Control zoom labels with
  one lens alone) and the lens features need a multi-lens iPhone to check.
- **Session 29:** zoom range follows the lens (D-133): Auto = widest lens to the
  Camera app's limit (Apple's Camera Control slider); one lens alone = its own zoom
  to its own limit, never above the Camera app's, with the app's own Camera
  Control slider over that range. Review Audit 9 fixed (P-03 = M-01 still to
  measure with one take).
- **Session 30:** frame guide only from a frame captured at the start zoom (D-134);
  duration slider in whole seconds, − / + in tenths, no tick line; Camera Control
  sliders updated on their own queue (Q-01).
- **Session 31:** duration card = value + slider only; whole seconds everywhere (D-135).
- **Session 32:** takes stop on time (D-136; were 1.15 s long, frozen end). Outline
  still from 1×: DEBUG build saves `Documents/guide-source.jpg` and logs the grab;
  **waiting for one take from the End tab**, then pull and read.
- **Session 33:** outline from the picture area only (D-139: an old 1× strip sat
  outside it); saving shows at the stop tap (D-138); even zoom speed (D-137);
  minimum iOS 26 (D-140). Next: one take to confirm the outline (DEBUG saves
  `guide-source.jpg` and `guide-whole-buffer.jpg`).
- **Session 34:** cause found: the outline's frame feed stops at the full-detail
  zoom (2× on the 17e); the app now adds the rest (D-141). Frame taken 0.5 s before
  the take. Waiting for one zoom-out take to confirm; then remove DEBUG image saving.
- **Session 35:** measured: with stabilization on the outline's feed stops at the native
  crop zoom (2×); D-143 enlarges by zoom ÷ 2 then. D-141 withdrawn (3.8× in 4K), D-142
  withdrawn (stabilizing the feed stopped the camera). Waiting for a zoom-out take.
- **Session 36:** measured per stabilization mode: only Off gives a frame feed that
  matches the screen; the screen copy is black (iOS blocks it). Record button turns round
  at the stop (D-144).
- **Session 37:** guides = Rule of Thirds (default) / Golden Ratio / Off; Outline and
  Transparent Frame only with stabilization Off (D-145); fixed magenta style; Settings rows
  removed; strongest stabilization by default (D-146). All stabilized-frame matching code
  removed.
- **Session 38:** camera cards, grid and spiral measured from the owner's screenshots and
  matched (D-147, D-148); exposure ruler; all labelled rows share one inset. 1/3 stop per
  ruler tick and words for options kept (owner, D-154).
- **Session 39:** content between the ‹ circle and its mirror; ‹ circle always; Focus /
  Exposure / WB without labels (sliders show only their reading); FORMAT keeps stock labels;
  32 pt bottom padding clears the home bar (D-149).
- **Session 40:** the sun slides on a fixed track (shown only while dragging); focus square and
  sun at measured stock sizes; tap-drag brightness limited to ±2 stops like the ruler (D-150).
- **Session 41:** haptics died after the first take (mic attached, the allow flag set before
  the commit). Now set after every setup commit and after each take, never during one (D-151).
- **L-30:** audio-session options set inside a capture configuration block are undone by the
  commit; set them after it, and again after anything that sets up the audio.
- **Session 42:** the controls panel always opens at its tiles (D-152); haptics re-allowed
  when the camera starts or resumes, on audio changes and before each countdown (D-153); the
  stop wait measured (0.86 s finishing + 0.29 s Photos + the sheet); kept as it is (D-155).
  **Build 1.0 (3)** archived for TestFlight public testing and opened in the Organizer.
- **Session 43:** Audit 11 green (AA-01 to AA-12 fixed or answered); comment style D-156
  (short, no owner quotes or session history in code); readability split (D-157); iOS 26 by
  compiler checks only (owner). Pushed to `main`.
- **L-31:** a comment pass can be proved safe: strip comments and whitespace from every file
  before and after and compare; any difference is a code change.
- **Session 44:** App Store screenshots (3 sizes × 8) and an iPhone app preview made by
  `tools/*.swift` into `build/app-store/` (not in git), D-158, D-164; the owner kept the Pooh
  plush and iPhone takes despite the trademark risk.
- **Session 45:** "?" left of the shutter opens How to Film (four Pip and Toffee videos,
  `HowToStep` shared with the intro, D-160); swipe down closes the gallery (zoom transition,
  D-161); `assets/` keeps the art, original videos, old intro videos and App Store
  screenshots (D-162). Only the screenshots get uploaded.
- **Audit 12 (Session 45):** clean checks; six older bugs fixed (AB-01 to AB-06): controls
  hidden while a take is prepared, no preview touches during a take (D-163), manual shutter
  fitted to the format, marker race, old camera kept on a failed connect, failed takes deleted.
  **Build 1.0 (4)** in the Organizer for TestFlight; privacy page republished (no language
  setting, effective December 5, 2026).
- **Session 46:** README rewritten (graphics, plain English, links); pushed. Open: Q-49, what
  stays public (AI art is hard to protect; the Pooh plush screenshots are the real risk).
- **Sessions 47–48:** folders `assets/` and `tools/` (D-164); everything stays public (D-165);
  listing text in `docs/APP_STORE.md`; build code at tag `v1.0-build4`.
- **Sessions 49–50:** listing read and fixed through the App Store Connect
  API (description, review notes); **version 1.0 (build 4) submitted, Waiting for Review**
  since 2026-12-04 16:02 UTC, released automatically after approval. Sealed at tag
  `v1.0-submitted`. Next: answer App Review if it writes; the owner revokes the API key.
- **Session 51:** version 1.0 is **live on the App Store** (https://apps.apple.com/app/id6842334896).
  README: Apple's App Store badge (D-167), no mascot at the top, looping GIF (D-166). Privacy scan of the
  whole history: clean. Next: answer users and App Review if they write; the owner revokes
  the API key.
- **Session 52:** docs brought up to date: to-do list closed out (D-170), the App Store
  listing work recorded (D-168), personal-information rule R9 (D-169), old branch
  `sessions-16-18` deleted.
- **Waiting on the owner:** Q-43, Q-44, Q-45; revoking the App Store Connect API key.

## Repository

Public: https://github.com/nmka55/DollyVertigoff (`origin`). Two branches: `main` (the
code, default) and `gh-pages` (the website: the privacy policy and support pages the App
Store listing links to; **never delete it**). The old `sessions-16-18` branch was merged in
Session 19 and deleted in Session 52 (D-170). Tags: `v1.0-build4` (the code Apple reviewed)
and `v1.0-submitted`. License: PolyForm Noncommercial 1.0.0 (D-095). Commits use the GitHub
noreply identity set for this repository only. Personal information (R9, D-169): the
owner's name may appear; never the owner's email, phone number, device or Mac IDs, the Mac's
name or network details. Other projects' names stay out of the public docs (D-095).

## Settings in effect (all accepted)

Bundle ID `com.nmka55.DollyVertigoff`, team `Z584JMNMJ5` (D-027).
iPhone + iPad, iOS 26.0+ (D-140; was 18.0, D-026). iPhone interface locked to portrait with
rotating icons; iPad all orientations (D-031, Q-24). Swift 6 mode with
MainActor default isolation (D-011).

## Key facts (with sources)

1. Subject size stays constant when **zoom ÷ distance stays constant**.
   Walking at constant speed needs zoom that changes **linearly** in time
   (RESEARCH §4).
2. Apple's `rampToVideoZoomFactor` is **exponential**, so it does not fit.
   We drive the zoom ourselves (D-014) [S-08].
3. **No walking-speed calculation** (owner removed it, D-050). LiDAR
   devices only show the distance before the take (D-023, D-036). All
   devices show draining progress bars during the take.
4. **LiDAR depth during a take costs quality and smooth zoom** (forced
   upscaling, limited zoom ranges). Measure before the take, turn depth off
   during it (RESEARCH §6.8, Q-25).
5. Lens switching: the user chooses "switch automatically" or "stay on lens"
   (D-024). iOS 27 can lock to a chosen lens; iOS 18–26 needs a fallback
   (RESEARCH §6.3, §6.11).
6. Audio is recorded, so **speaker cues end up in the video**. Haptics are
   off during audio recording by default (Q-21) [S-29].
7. **The Simulator has no camera** [S-11]. **No iOS 18 Simulator runtime**
   is installed (only iOS 27.x).
8. **Mongolian is not an iOS system language** [S-24]. Only relevant if a
   language choice ever comes back (it was removed, D-128).
9. iPadOS 26 requires resizable windows. Orientation lock works only when the
   app is full screen [S-31, S-32].
10. Privacy-manifest reasons: CA92.1 UserDefaults, E174.1 disk-space check,
    C617.1 file metadata [S-14].

## Lessons (do not repeat)

- **L-1:** never open or touch sibling projects in `PERSONAL_PROJECTS/`
  without being asked (R6).
- **L-2:** Apple docs and HIG pages are JS-rendered. Fetch
  `developer.apple.com/tutorials/data/<path>.json` instead.
- **L-3:** parse structured docs by structure, not by nearby text.
- **L-4:** when recording owner answers, write **only what was said**. Gaps
  and consequences become questions or labelled Inferences, never plan text.
- **L-5:** ask the owner in plain words and explain jargon. "Torch" got a
  "?" answer.
- Capture writes **MOV only** [S-09]. With Limited Photos access, the app
  still sees its own takes [S-35]. There is no public six-circle SF Symbol
  [S-36].
- **L-6:** swapping a Locale's language drops the region unless it is
  carried in `languageComponents.region`.
- **L-7:** an open sheet keeps its old `locale`. Apply `.interfaceLocale()`
  at every sheet and cover root (R5).
- **L-35:** close owner tasks in `docs/TODO.md` as soon as they are known to be done, and move
  finished lists to "Done" (R8); by Session 52 about 30 boxes were open for work long done.
- **L-34:** App Store Connect's screenshot slots change (now iPhone, iPhone Duo, iPad, Apple
  Watch; 6.9" no longer taken). Check the live slots before making screenshots (D-168).
- **L-33:** GitHub does not play videos stored in the repository inside a README; a GIF
  plays (D-166).
- **L-32:** Apple's badge tools moved: `tools.applemarketingtools.com` no longer resolves;
  badges come from `toolbox.marketingtools.apple.com`, the app's own page there [S-58].
- **L-29:** for "make it the same", measure the reference and the result the same way
  (pixels at 3 px/pt), and check every variant of a component after a layout change.
- **L-28:** stabilizing a second video output (the outline's feed) stopped the camera
  from starting on the 17e; after any session-configuration change, launch the app on
  the device and see the camera run.
- **L-27:** a camera's own zoom setting is not proof of what an output delivers;
  compare an output's frames with the recorded video (the data output stops at the
  full-detail zoom, D-141).
- **L-26:** when a fix for a device-only bug does not work, collect the device's
  own evidence (take log, saved frames) before the next change.
- **L-25:** when a frame must show a particular state (zoom, lens), check its
  capture time, not the order frames arrive in.
- **L-24:** test a checking script on a case it must catch before trusting an
  empty result (the catalog check missed every `String(localized:)` text).
- **L-23:** a "locked" multi-lens camera cannot zoom out past the lens it is
  on; for one lens through a take, lock the lens for the wider zoom.
- **L-22:** after removing a localization, check a clean build's bundle; an
  incremental build leaves the old `.lproj` folder in place.
- **L-21:** a take timeline driven by the recorder's own clock inherits every
  pipeline delay (cinematic stabilization: 1–2 s); follow the time since the
  start request, and use the recorder's clock only to know the file is complete.
- **L-20:** take each new ID (Q-, D-, S-, audit) from the highest existing one in
  its file, not from the last one in view: Q-39 to Q-41 were reused for new
  questions until Audit 6 caught it (now Q-42 to Q-44).
- **L-19:** build the Release configuration too: `#Preview` code compiles in
  Release, and the first archive failed on debug-only preview settings (rule E3).
- **L-18:** never search the whole disk (`find /`, the home folder): it makes
  macOS ask the owner about iCloud Drive, network drives and Music. Look inside
  the project, the SDK or the tool's own bundle; ask before going wider.
- **L-17:** when a change makes the app read Photos (or other protected data) at
  launch, check which system prompts that triggers under Limited access; the
  gallery's launch read brought back iOS's "select more photos" alert every
  launch until D-117.
- **L-16:** for data loaded from Photos (or any outside store), plan the
  failure and retry path, and what happens when the data changes while a
  screen shows it; the first gallery version only handled the happy path.
- **L-15:** run the code-review skill after every large change, before calling it
  done; three of the eight audit findings came from the same day's rewrite.
- **L-14:** every `withCheckedContinuation` must resume exactly once on every
  path (replacement, timeout, cancellation). Guard user actions on the task
  doing the work, not on UI state; check `Task.isCancelled` after each await a
  user can interrupt. Verify every audit claim with a search before writing it.
- **L-13:** never key gesture state on local coordinates of a view that the
  gesture resizes; use `.global`. Say plainly when a fix is not yet verified on
  the device.
- **L-12:** gesture state must reset on every new touch (iOS can cancel a drag
  without `onEnded`); read live model values, not ones captured in closures.
- **L-11:** reproduce before naming a cause (the iPad failure was slow Simulator
  launches, not parallel builds). Probe real output before changing code or tests.
- **L-10:** never write a test result before reading it. Background test runs
  get their own `-derivedDataPath`.
- **L-9:** direct `videoZoomFactor` steps look robotic. Use Apple's ramp and
  re-aim its rate (D-074).
- **L-8:** keep audio hardware calls (AVAudioPlayer play/prepare) off the main
  actor, and read UI-test console warnings, not only pass/fail.
- From the competitor: start the zoom timeline only when recording has
  actually started, and test that the output duration matches the chosen
  duration.

## Where things are

| Need | File |
|---|---|
| Rules | `docs/DEVELOPMENT_RULES.md` |
| Stages and tasks | `docs/PLAN.md` |
| Code structure | `docs/ARCHITECTURE.md` |
| Research and math | `docs/RESEARCH.md` |
| Sources | `docs/SOURCES.md` |
| Decisions | `docs/DECISIONS.md` |
| History, fixes, open items | `docs/DEVELOPMENT_LOG.md` |
| Questions for the owner | `docs/OPEN_QUESTIONS.md` |
| Unfinished tasks (read first) | `docs/TODO.md` |
| Audits and their findings | `docs/AUDIT_LOG.md` |
| App Store listing text and review notes | `docs/APP_STORE.md` |
| Art, videos, screenshots, the badge | `assets/README.md` |
| Mac tools (screenshots, videos, README GIF) | `tools/README.md` |
