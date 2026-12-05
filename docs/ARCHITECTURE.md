# Architecture

Status: **planned**. Only the Stage 0 skeleton exists. Parts that depend on
open questions are marked with the question number (`Q-xx`, see
`OPEN_QUESTIONS.md`). Update this file whenever the structure changes (R2).

## 1. Platform and toolchain

| Item | Value | Decision |
|---|---|---|
| Platform | iPhone and iPad (no Mac, no Vision Pro) | D-026 |
| Minimum iOS / iPadOS | 26.0 (owner, D-140; was 18.0). iOS 27 APIs behind `if #available` with an iOS 26 path | D-026, D-140 |
| Signing | Bundle ID `com.nmka55.DollyVertigoff`, team `Z584JMNMJ5`, automatic signing | D-027 |
| Orientation | iPhone: interface locked to portrait; icons rotate; video follows the device. iPad: all orientations, resizable windows; rearrange if possible (D-041) | D-031 |
| SDK / Xcode | iOS 27.2 SDK, Xcode 27.2 | — |
| Language | Swift 6 language mode, strict concurrency | D-011 |
| Default isolation | `MainActor`, with approachable concurrency | D-011 |
| UI | SwiftUI, with UIKit only for the preview layer host | D-003 |
| Dependencies | Apple frameworks only | D-003 |
| Project format | Xcode project with synchronized folder groups (objectVersion 77) and a shared scheme | D-012 |

Because of **synchronized folders**, any file placed under `DollyVertigoff/`
or `DollyVertigoffTests/` is part of its target automatically. Do not edit
`project.pbxproj` to add files.

## 2. Folder layout

Files marked ✅ exist today. The rest is the plan.

```
DollyVertigoff/                         repo root
├── CLAUDE.md, AGENTS.md, README.md      agent entry points ✅
├── docs/                                project memory ✅ (not in the app target)
├── DollyVertigoff.xcodeproj/            ✅ (shared scheme in xcshareddata)
├── assets/                              not in the app (README): app-icon/ (D-118), how-to/ art and full-quality
│                                        videos (D-160) and the README GIF (D-166), intro-2026-12-03/, app-store/
│                                        screenshots and sources (D-162, D-164), readme/ Apple's App Store badge (D-167)
├── tools/                               Swift command-line tools for App Store material (Screenshots, AppPreview,
│                                        StoreAssets), the how-to videos (HowToVideos) and the README GIF (ReadmeGif);
│                                        output to build/ (D-158, D-164, D-166)
├── Config/DollyVertigoff-Info.plist     Info.plist keys the INFOPLIST_KEY_ settings cannot set; merged into the
│                                        generated plist via INFOPLIST_FILE (app target). Kept outside the
│                                        synchronized app folder so it is not copied as a resource (D-117) ✅
├── DollyVertigoff/                      app target (synchronized folder)
│   ├── AppIcon.icon/                    Icon Composer document: icon.json (gradient background, glass layer) +
│   │                                    Assets/Symbol.png (yellow symbol, transparent); the app icon (D-118) ✅
│   ├── App/
│   │   ├── DollyVertigoffApp.swift      @main ✅
│   │   └── RootView.swift               first-launch steps: intro → permissions → camera (D-120, D-128) ✅
│   ├── Features/
│   │   ├── Onboarding/                  HowToFilm (HowToStep: the four steps shared by the intro and the "?" page;
│   │   │                                HowToFilmView, HowToPage, stand-ins) (D-160), IntroView (first three steps; mixes
│   │   │                                with other audio), PermissionsView (one Continue, then system prompts), LoopingMedia
│   │   │                                (MP4/MOV loop, video track only, ignores touches, still with Reduce Motion)
│   │   │                                (D-120, I-03, I-05) ✅
│   │   ├── Camera/CameraScreen.swift    screen assembly: places every control from CameraLayout ("?" left of the shutter, D-160); status bar hidden;
│   │   │                                hardware shutter (D-111), haptics (CameraHaptics, D-112), tips, Reduce Motion;
│   │   │                                bottom controls hidden while a card is open (D-102, D-104); walking guide (D-106);
│   │   │                                RoundIconButton (47 pt), RecordButton (80 pt ring) ✅
│   │   ├── Camera/CameraScreenParts.swift RoundIconButton, RecordButton (stop square only while a take can be stopped,
│   │   │                                D-144), CameraMessage, FocusSquare + ExposureTrack (measured square; only the sun
│   │   │                                moves on a fixed track, shown while dragging, D-150), CameraHaptics, HardwareShutter,
│   │   │                                GuideGrid (Rule of Thirds / golden spiral, white 40 %, 1 pt, D-145, D-147, D-148)
│   │   │                                (moved out of CameraScreen.swift for readability, I-06) ✅
│   │   ├── Camera/CameraModel.swift     UI state, take flow (one take at a time, A-02), zoom markers, focus, guides,
│   │   │                                lens choice (D-129, D-133), sun drag ±2 stops (D-150), haptics re-allowed on
│   │   │                                camera/audio events (D-153); `isTakeInProgress`: from the record tap the shot is
│   │   │                                locked and preview touches ignored (D-163) ✅
│   │   ├── Camera/CameraLayout.swift    pure geometry measured from the iOS 27 Camera screenshot: video, band, shutter,
│   │   │                                zoom row, dial, side columns; tested on 38 iPhone/iPad screens (D-102) ✅
│   │   ├── Camera/CameraStyle.swift     card look measured from the Camera app (D-147, D-148, D-149): CameraStyle tokens and
│   │   │                                Card geometry; CameraCard (‹ / × always on its 35 pt circle; 32 pt bottom padding
│   │   │                                above the home indicator); cardContentInsets (content between the ‹ circle and its
│   │   │                                mirror); CardBigValue, CardValuePicker (value, options, optional content below),
│   │   │                                CardOption, CardOptionRow + ColumnFlowLayout (labelled rows, FORMAT only),
│   │   │                                CardBareSlider (no label, reading at the right), ExposureRuler (1/3 stop per tick,
│   │   │                                D-154), CircleTile, SixDotsIcon, PressHapticButtonStyle (D-125) ✅
│   │   ├── Camera/TopBarAndCards.swift  CameraCardKind, TopBarButton, FormatText (catalog names), FormatIndicator ("HD / 30"), CountdownCard,
│   │   │                                DurationCard (slider only, whole seconds, D-135), LensCard (D-129), MarkerPill (Start/End),
│   │   │                                RecordingOverlay + draining bars (D-036, D-098) ✅
│   │   ├── Camera/CameraTips.swift      TipKit first-use tips, ordered group (D-113) ✅
│   │   ├── Camera/ZoomControl.swift     preset buttons; swipe or hold opens the dial; gesture in global coordinates (L-13) ✅
│   │   ├── Camera/CircularZoomDial.swift drawn dial (Canvas), r = 215 pt, 130 pt per doubling, 10 ticks per doubling (D-097) ✅
│   │   ├── ProControls/ControlsPanel    six-dots panel: tiles → cards for format, focus, exposure, WB, stabilization, lens switching
│   │   │                                (multi-lens phones), guide (D-042, D-076, D-077, D-096, D-129, D-145). Focus, Exposure
│   │   │                                and WB without labels (D-149); the open card is kept by CameraScreen and cleared each
│   │   │                                time the panel opens, so it starts at the tiles (D-152) ✅
│   │   ├── Review/                      TakePreviewView: view-only looping player sheet (D-043, D-072) ✅
│   │   ├── Gallery/TakeGalleryView.swift full-screen viewer: pages newest first, loops the page on screen only,
│   │   │                                date + "2 of 12", view-only; zooms from the thumbnail, swipe down closes it
│   │   │                                (D-044, D-053, D-055, D-110, D-161) ✅
│   │   └── Settings/                    open preview after capture (D-030/D-040), sound cues during recording (D-038),
│   │                                    about, Privacy Policy link (D-126), GitHub link (D-099). The guide choice moved to
│   │                                    the controls panel and the outline style is fixed (D-145) ✅
│   ├── Capture/                         AVFoundation layer
│   │   ├── CaptureService.swift         actor on its own serial queue; session, input, zoom, torch [S-11]; record(plan:) with
│   │   │                                the take timeline (D-127, D-136); haptics allowed with the microphone after every
│   │   │                                setup commit and after each take, never during one (D-151, D-153); keeps the old
│   │   │                                camera if a new one cannot connect; manual shutter fitted to the format (AB-02, AB-05) ✅
│   │   ├── CameraControls.swift         Camera Control: system zoom slider (the app's own zoom slider in shown zoom while one
│   │   │                                lens is chosen, D-133), Start/End picker, duration slider,
│   │   │                                controls delegate (full-screen overlay) (D-111) ✅
│   │   ├── CameraCatalog.swift          discovers cameras/lenses, LiDAR presence; CameraDescriptor; zoom range capped at
│   │   │                                Apple's systemRecommendedVideoZoomRange (D-105) ✅
│   │   ├── PreviewView.swift            preview layer + rotation; UIKit tap/hold/drag/pinch (D-081) ✅
│   │   ├── FrameGuide.swift             FrameGuidance (Rule of Thirds default, Golden Ratio, Outline, Transparent, Off);
│   │   │                                Outline and Transparent only with stabilization Off (D-145); first-frame grabber
│   │   │                                (every request answered once, A-01) + white outline renderer on the clean aperture
│   │   │                                (D-139, D-148) ✅
│   │   │                                (zoom timeline + recording live in CaptureService: record(plan:), D-068) ✅
│   │   ├── (lens switching: Auto or One Lens is Domain/Lenses.swift + CaptureService lockLens/unlockLens, D-129)
│   │   ├── DistanceService.swift        planned, not built: LiDAR distance before the take, only where LiDAR exists (D-023, RI-9)
│   │   └── (icon rotation lives in CameraModel: back-camera RotationCoordinator → Domain/IconRotation) ✅
│   ├── Domain/                          pure Swift, no AVFoundation, fully unit-tested
│   │   ├── ShotPlan.swift               direction, zoom start/end, duration ✅
│   │   ├── ShotDuration.swift           1–20 s, whole seconds, default 3 s (D-022, D-035, D-135) ✅
│   │   ├── CountdownOption.swift        3, 5 or 10 s (no Off, D-131) ✅
│   │   ├── ShotMarkers.swift            Start/End markers; defaults: highest lens button → 1× (D-129) ✅
│   │   ├── TakeTimeline.swift           zoom and bars follow the time since the record request; stops on the wall clock
│   │   │                                (D-127, D-136) ✅
│   │   ├── GoldenSpiral.swift           golden-ratio squares and quarter arcs for the guide (D-147) ✅
│   │   ├── ZoomDialMath.swift           dial angle ↔ zoom (D-097) ✅
│   │   ├── Lenses.swift                 LensChoice, LensSwitching, LensOption, LensMath (lens list, lens covering a zoom) (D-129) ✅
│   │   ├── DistanceFormatting.swift     region units, app language (D-023, D-059) ✅
│   │   ├── ZoomPresets.swift            lens/zoom buttons from device-reported factors (D-015) ✅
│   │   ├── ZoomRampControl.swift        ramp rate that follows the linear profile smoothly (D-074) ✅
│   │   ├── FormatCatalog.swift          system-offered sizes/fps/color/codec; best format for a selection (D-034, D-076) ✅
│   │   ├── ProControls.swift            focus/exposure/WB/stabilization types, shutter and kelvin math (D-077) ✅
│   │   ├── IconRotation.swift           capture angle → icon rotation (D-031) ✅
│   │   ├── DollyZoomMath.swift          even zoom z(t) = z₀·(z₁/z₀)^(t/T) (D-137; was linear, D-014), draining-bar fraction,
│   │   │                                clamping (RESEARCH §4); no speed (D-050) ✅
│   │   ├── ZoomCap.swift                back camera's zoom cap in another camera's units (D-109); one lens alone: own limit,
│   │   │                                never above the Camera app's (D-133) ✅
│   │   └── CaptureCapabilities.swift    value types describing what a device can do
│   ├── Settings/
│   │   ├── AppSettings.swift            @Observable, persisted in UserDefaults (CA92.1) ✅
│   │   └── AppSettings+Preview.swift    DEBUG-only preview settings ✅
│   ├── Audio/CueSound.swift             countdown/pacing beeps, generated tone, own actor (D-069) ✅
│   ├── Library/                         PhotoLibrary (save, access D-051/D-056), TakeLibrary (ids), TemporaryTakes,
│   │                                    PermissionRequests (camera, microphone, Photos; D-120) ✅
│   │   └── TakeGallery.swift            TakeGallery (@Observable: existing takes + thumbnail), TakeOrder (pure),
│   │                                    TakeMedia (Photos requests off the main actor), LoadedVideo (D-110) ✅
│   ├── Diagnostics/
│   │   ├── CapabilityReport.swift       DEBUG only: Documents/camera-capabilities.json (D-064) ✅
│   │   └── TakeLog.swift                DEBUG only: Documents/take-log.txt, one line per take ✅
│   └── Resources/
│       ├── Assets.xcassets              AccentColor ✅ (the app icon is AppIcon.icon, D-118)
│       ├── Localizable.xcstrings        English only, a comment per string (D-128) ✅
│       ├── HowTo/                       howto-1…4.mp4: Pip and Toffee how-to videos (1024², 24 fps, 6 s loops, H.264
│       │                                about 3 Mbps, no sound track; made with ChatGPT from the owner's prompts) (D-160) ✅
│       ├── InfoPlist.xcstrings          purpose strings: camera, microphone, Photos ✅
│       └── PrivacyInfo.xcprivacy        privacy manifest ✅
├── DollyVertigoffTests/                 Swift Testing unit tests (synchronized folder) ✅
│                                        incl. CameraLayoutTests (all screens), LensTests, GalleryTests, ExposureTrackTests,
│                                        RenderSnapshotTests (PNG renders of cards, dial and screen layout into
│                                        $TEST_RUNNER_SNAPSHOT_DIR for visual checks against the owner's screenshots)
└── DollyVertigoffUITests/               XCTest UI tests: IntroFlowUITests (D-120), AccessibilityAuditUITests
                                         (Apple's audit on every reachable screen + text-size growth check, D-114) ✅
```

## 2b. Camera screen layout (D-102)

Everything is anchored to the **bottom**, measured from the owner's iOS 27
Camera screenshot (390 × 844 pt iPhone):

| Element | Rule | iPhone 17e value |
|---|---|---|
| Bottom band (Start/End pill, flip) | centre 24 pt above the bottom safe area (min. 12 pt margin) | 786 pt |
| Video (9:16, full width) | ends 40 pt above the band centre; shrinks to fit on short screens and iPad portrait | 53 → 746 pt |
| Shutter | centre 56 pt above the video's bottom | 690 pt |
| Zoom buttons | 80 pt above the shutter | 610 pt |
| Zoom dial | from 235 pt above the video's bottom down to it, clipped there | 511 → 746 pt |
| Warnings and walking guide | end 8 pt above the zoom buttons; hidden while the dial is open (D-115) | ≤ 578 pt |
| Brief "zoom is digital" note (5 s after a zoom change, D-116) | just above the open dial, else with the warnings | 489 pt above the dial |
| Six-dots / flip buttons | 47 pt, centred 58 pt from the right edge | x = 332 pt |
| Top controls | over the top of the video, 28 pt below its top | 81 pt |
| Cards | at the bottom, 8 pt from the screen edge; bottom controls hidden meanwhile (D-104) | |

`CameraLayout` is pure geometry and is tested on every iPhone and iPad size
iOS 26 runs on, portrait and (iPad) landscape, with and without a status bar.

## 3. Layers and data flow

```
 SwiftUI views (Features/*)            main actor, @Observable models
        │  user intent (pick lens, set range, record)
        ▼
 CameraModel (@Observable, @MainActor) owns the UI state and builds a ShotPlan
        │  async calls
        ▼
 CaptureService (actor) ── owns ──▶ AVCaptureSession, inputs, AVCaptureMovieFileOutput
        │                               ▲
        │ uses                          │ sets videoZoomFactor each tick
        ▼                               │
 ZoomDriver ── reads ──▶ DollyZoomMath (pure) ◀── ShotPlan (pure)
        │
        ▼ events (recording started/finished, lens switched, interruptions)
 CameraModel → Photos auto-save (read/write access, D-051) → view-only Review sheet (AVKit VideoPlayer, D-043)
```

- **Views** never touch AVFoundation directly.
- **Domain** knows nothing about AVFoundation, so the math can be tested in the
  Simulator.
- **CaptureService** is the only code that calls `lockForConfiguration()`.

## 4. The dolly-zoom capture sequence (as built)

1. The user sets up the shot: Start and End zoom (this sets the direction;
   defaults: the highest lens button → 1×, D-129) and a duration of 1–20 s
   in whole seconds (D-022, D-135). On phones with more than one back lens,
   a lens can be chosen in the top bar; the zoom range then follows that lens
   (D-129, D-133). Lens Switching: Auto, or One Lens (the take stays on the
   lens that covers both zooms, locked before the countdown, D-129).
2. The controls that change the shot hide and stay hidden until the take is
   saved (D-163). Photos access is checked; the microphone is added at the
   first take (D-025, D-062), and haptics are allowed again after it is set up
   (D-151).
3. Countdown of 3, 5 or 10 s (D-131) with beeps and a haptic per second
   (D-038, D-112). With the Outline or Transparent guide (stabilization Off
   only, D-145), the first frame is taken half a second before the countdown
   ends.
4. Recording starts; the zoom and the draining bars follow the time since
   the record request (D-127), with Apple's zoom ramp driving the **even**
   profile z(t) = z₀·(z₁/z₀)^(t/T) (D-074, D-137), clamped to the zoom range.
   `maxRecordedDuration` is only a safety limit [S-09].
5. At T the take stops on the wall clock (D-136); a tap on stop ends it at
   the tap (D-138). The screen shows saving at once (D-144) while the
   recorder writes the frames it already has (about 0.9 s with the strongest
   stabilization, kept as it is: D-155). During the take the only guidance
   is the draining bars (D-036); beeps only if the Settings toggle is on.
6. The take is saved to Photos automatically (D-029), and the view-only
   preview sheet opens if the Settings toggle is on (D-030, D-040).
7. Not built: LiDAR distance before the take (D-023, RI-9).

## 5. Localization

- **English only (D-128).** `knownRegions` is `en` and `Base`; the String
  Catalogs hold English with a comment per string. No in-app language
  choice: SwiftUI's `locale` is the system's, so numbers, dates and distance
  units follow the phone's region (D-059).
- Until Session 27 the app had an in-app English/Mongolian choice (D-004,
  D-057); its code (`AppLanguage`, `.interfaceLocale()`, the language screen
  and picker) was removed.

## 6. Persistence

- **Settings:** UserDefaults through `AppSettings`. Declare `CA92.1` in the
  privacy manifest in the same change (R3).
- **Recorded takes:** written to a temporary file and saved to Photos
  automatically (D-029). The temporary file is removed afterwards. Share,
  delete, and edit happen in Photos (D-043).
- **Gallery of past takes** (D-044, D-051): store each saved asset's local
  identifier (CA92.1 if kept in UserDefaults) and fetch it from Photos.
  Limited access still includes the app's own takes [S-35]. Albums can't be
  used under Limited access [S-35]. A take deleted in Photos simply
  disappears from the gallery.
- No network, no accounts, no analytics.

## 7. Testing strategy

| Layer | How | Where |
|---|---|---|
| Domain math | Swift Testing unit tests | Simulator / CI |
| Settings, localization | Unit tests (for example `LocalizationTests`) | Simulator |
| UI flows without a camera | UI tests, with a stand-in camera mode for the Simulator (Stage 7) | Simulator |
| Capture, zoom, lens switching, formats | Manual device test matrix, logged in DEVELOPMENT_LOG | Physical iPhones |
