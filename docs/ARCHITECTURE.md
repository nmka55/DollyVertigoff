# Architecture

Status: **planned**. Only the Stage 0 skeleton exists. Parts that depend on
open questions are marked with the question number (`Q-xx`, see
`OPEN_QUESTIONS.md`). Update this file whenever the structure changes (R2).

## 1. Platform and toolchain

| Item | Value | Decision |
|---|---|---|
| Platform | iPhone and iPad (no Mac, no Vision Pro) | D-026 |
| Minimum iOS / iPadOS | 18.0. Newer APIs behind `if #available` with an iOS 18 path (RESEARCH §6.11) | D-026 |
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
├── DollyVertigoff/                      app target (synchronized folder)
│   ├── App/
│   │   ├── DollyVertigoffApp.swift      @main ✅
│   │   └── RootView.swift               language gate → main screen; applies interfaceLocale() ✅
│   ├── Features/
│   │   ├── Language/                    first-launch language choice + shared LanguagePicker (D-004, D-054, D-060) ✅
│   │   ├── Camera/                      CameraScreen (layout D-061, rotating icons D-031) + CameraModel ✅ Stage 2
│   │   ├── Camera/ShotBar.swift         top-bar ValuePillButton + ShotIslandView (D-075), MarkerPicker (D-066), RecordingOverlay (D-036) ✅
│   │   ├── Camera/ZoomControl.swift     preset buttons + press-and-drag dial (D-065) ✅
│   │   ├── ProControls/ControlsPanel    tiles: resolution, fps, color, codec, focus, exposure, WB, stabilization (D-042, D-076, D-077) ✅
│   │   ├── Review/                      TakePreviewView: view-only looping player sheet (D-043, D-072) ✅
│   │   ├── Gallery/                     past takes from Photos via stored local identifiers (D-044, D-051); last-take thumbnail entry (D-053); view-only (D-055)
│   │   └── Settings/                    language (D-028), open preview after capture (D-030/D-040), sound cues during recording (D-038), about, privacy policy link
│   ├── Capture/                         AVFoundation layer
│   │   ├── CaptureService.swift         actor on its own serial queue; session, input, zoom, torch [S-11] ✅
│   │   ├── CameraCatalog.swift          discovers cameras/lenses, LiDAR presence; CameraDescriptor ✅
│   │   ├── PreviewView.swift            preview layer + rotation; UIKit tap/hold/drag/pinch (D-081) ✅
│   │   ├── FrameGuide.swift             first-frame grabber + transparent/outline renderer (D-080) ✅
│   │   │                                (zoom timeline + recording live in CaptureService: record(plan:), D-068) ✅
│   │   ├── LensSwitchPolicy.swift       "switch automatically" vs. "stay on lens" (D-024); iOS 27 lock-with-device + iOS 18 fallback
│   │   ├── DistanceService.swift        LiDAR distance before the take, only where LiDAR exists (D-023, RI-9)
│   │   └── (icon rotation lives in CameraModel: back-camera RotationCoordinator → Domain/IconRotation) ✅
│   ├── Domain/                          pure Swift, no AVFoundation, fully unit-tested
│   │   ├── ShotPlan.swift               direction, zoom start/end, duration ✅
│   │   ├── ShotDuration.swift           1–20 s, 0.5 s steps, default 3 s (D-022, D-035) ✅
│   │   ├── DistanceFormatting.swift     region units, app language (D-023, D-059) ✅
│   │   ├── ZoomPresets.swift            lens/zoom buttons from device-reported factors (D-015) ✅
│   │   ├── ZoomRampControl.swift        ramp rate that follows the linear profile smoothly (D-074) ✅
│   │   ├── FormatCatalog.swift          system-offered sizes/fps/color/codec; best format for a selection (D-034, D-076) ✅
│   │   ├── ProControls.swift            focus/exposure/WB/stabilization types, shutter and kelvin math (D-077) ✅
│   │   ├── IconRotation.swift           capture angle → icon rotation (D-031) ✅
│   │   ├── DollyZoomMath.swift          linear zoom profile z(t), draining-bar fraction, clamping (RESEARCH §4); no speed (D-050) ✅
│   │   └── CaptureCapabilities.swift    value types describing what a device can do
│   ├── Settings/
│   │   ├── AppSettings.swift            @Observable, persisted in UserDefaults (CA92.1) ✅
│   │   └── AppSettings+Preview.swift    DEBUG-only preview settings ✅
│   ├── Localization/
│   │   ├── AppLanguage.swift            en / mn, endonyms, locale = app language + phone region ✅
│   │   └── InterfaceLocale.swift        .interfaceLocale() modifier: root + every sheet (D-057) ✅
│   ├── Audio/CueSound.swift             countdown/pacing beeps, generated tone, own actor (D-069) ✅
│   ├── Library/                         PhotoLibrary (save, access D-051/D-056), TakeLibrary (ids), TemporaryTakes ✅
│   ├── Diagnostics/
│   │   ├── CapabilityReport.swift       DEBUG only: Documents/camera-capabilities.json (D-064) ✅
│   │   └── TakeLog.swift                DEBUG only: Documents/take-log.txt, one line per take ✅
│   └── Resources/
│       ├── Assets.xcassets              AppIcon (empty), AccentColor ✅
│       ├── Localizable.xcstrings        en (source) + mn ✅
│       ├── InfoPlist.xcstrings          purpose strings (camera ✅; microphone and Photos in Stage 3)
│       └── PrivacyInfo.xcprivacy        privacy manifest ✅
├── DollyVertigoffTests/                 Swift Testing unit tests (synchronized folder) ✅
└── DollyVertigoffUITests/               XCTest UI tests, e.g. LanguageFlowUITests (D-058) ✅
```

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

## 4. The dolly-zoom capture sequence (planned, Stage 3)

1. The user sets up the shot: lens, start zoom → end zoom (this sets the
   direction), and duration of 1–20 s (D-022). If the range crosses a lens
   boundary, the app asks "switch lenses or stay on lens" and the
   camera-screen control remembers the answer; the default is "switch
   automatically" (D-024, D-037).
2. On devices with LiDAR, `DistanceService` measures the start distance while
   the user frames the shot. It is shown above the capture button in region
   units (D-023). No speed or walking distance is calculated (D-050).
   **Measurement stops when capture starts** (D-036). Devices without LiDAR show no
   distance and no guidance.
3. Countdown: Off / 3 / 5 / 10 s, default 3 s (D-039), with sound and visual
   cues (D-038).
4. Turn depth delivery off for the take (RESEARCH §6.8). Set the start zoom.
   Apply the lens policy for the take (D-024). Start the movie output, video
   plus audio (D-025), with `maxRecordedDuration` as a safety limit [S-09].
5. When recording has **actually started** (delegate callback), start the
   zoom timeline at t = 0. This avoids the competitor's "stops one second
   early" problem (RESEARCH §5).
6. On each tick, set `videoZoomFactor = z(t)` from the **linear** profile
   (D-014, RESEARCH §4.3). Clamp to the available zoom range.
7. At t = T, stop recording. Confirm that the file's duration ≥ T (Stage 3
   test). During the take, the only guidance is the semi-transparent
   progress bars on both sides, draining from full to empty (D-036), plus
   haptics if inaudible (RI-11). Sound only if the Settings toggle is on
   (D-038, off by default).
8. Save the take to Photos automatically (D-029). Open the view-only review
   sheet if the Settings toggle is on (D-030, default on per D-040).

## 5. Localization

- Source language English. Mongolian (`mn`) is in `knownRegions` and in the
  String Catalog.
- The in-app language choice is stored in `AppSettings` and applied at the
  root. How it is applied is decided in the Stage 1 spike (RESEARCH §8,
  RI-1). Do not change this design until the spike result is logged.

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
