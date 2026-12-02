# Project Memory

A short snapshot for whoever picks this up next. Keep it current (R2). Details
live in the linked docs. This file only points to them.

_Last updated: 2026-12-03 (Session 15)_

## What this is

**Dolly Vertigoff**: a free iPhone and iPad camera app that records
dolly-zoom ("vertigo effect") videos of 1–20 s. The user picks a lens, a start
and end zoom, and a duration (Stepper, 0.5 s steps, default 3 s). On devices
with LiDAR, the app measures the distance to the subject **before** the take.
After a countdown (default 3 s, with sound), it records video with audio,
zooming automatically while the person filming walks toward or away from the
subject. The only guidance during the take is a pair of semi-transparent
progress bars draining on both sides of the screen. Takes are saved to Photos
automatically. A view-only preview opens afterwards (Settings toggle, on by
default), and there is a gallery of past takes read from Photos (read/write
access, Limited is enough: D-051). No flashlight with the selfie camera
(D-049). The gallery and preview are view-only (D-043, D-055). Without
Photos access the app does not record (D-056). Format options are exactly
what the system offers (MOV container). Pro manual controls live in a
retractable panel behind a six-grid button. Everything is free (D-002). English and
Mongolian, chosen on first launch (English preselected) and changeable in
Settings. **Agents write English only. The owner translates Mongolian at the
end with Gemini** (D-048). Native Apple frameworks only.

Owner requirements: `PLAN.md` F1–F37. The original app it improves on:
"Dolly Zoom CAM", last updated in 2020 (`RESEARCH.md` §5).

## Current state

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
- **iPhone 17e:** one back lens, no LiDAR, no front torch (RESEARCH §10.1).
  Lens switching and LiDAR wait for another device.
- **Waiting on the owner:** takes on the device; Q-36 to Q-38; layout D-061.

## Repository

Public: https://github.com/nmka55/DollyVertigoff (`origin`, branch `main`).
License: PolyForm Noncommercial 1.0.0 (D-095). Commits use the noreply
identity set for this repository only. Keep personal identifiers (device
UDID, full name) out of committed files.

## Settings in effect (all accepted)

Bundle ID `com.nmka55.DollyVertigoff`, team `Z584JMNMJ5` (D-027).
iPhone + iPad, iOS 18.0+ (D-026). iPhone interface locked to portrait with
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
8. **Mongolian is not an iOS system language** [S-24], so the in-app choice
   matters.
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
