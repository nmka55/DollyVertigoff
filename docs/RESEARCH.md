# Research

Facts cite `docs/SOURCES.md`. Text marked **Derived** is our own math built on
cited facts. Text marked **Inference** is reasoning that has not been verified.
Text marked **Unverified** has not been confirmed from a primary or fully read
source. Nothing here is filled in from memory.

---

## 1. What a dolly zoom is

- Alternative names: Vertigo shot, Hitchcock shot, Jaws effect, zolly shot,
  trombone shot, contra-zoom [S-01]. Also "Hitchcock zoom" [S-03]. The
  redirect "Hitchcock effect" on Wikipedia points to the Kuleshov effect,
  which is a different technique [S-01].
- **Technique:** the camera moves (dollies) toward or away from the subject
  while the zoom lens changes its angle of view in the opposite direction.
  The subject stays the same size in the frame [S-01, S-02, S-03].
  - Dolly in + zoom out: the background appears to stretch away. Poltergeist
    (1982) is an example [S-01].
  - Dolly out + zoom in: the background appears to close in around the
    subject [S-01].
- **What stays constant:** the subject's size in the frame. **What changes:**
  the background's apparent size and the sense of perspective [S-01].
- The effect has three main components: the direction the camera moves, the
  dolly speed, and the lens focal length [S-01].
- **Uses:** vertigo or unreality, a character's sudden realisation, suspense,
  tonal shifts, a seamless change of focal length within one take [S-01].
  StudioBinder links direction and speed to different emotions, for example
  paranoia for a slow dolly back with a slow zoom in [S-03]. No Film School
  warns it can look "cheesy" when overused and works best "with a strong
  purpose and a lot of technical precision" [S-02].

## 2. History

- Wikipedia credits the first use to **Irmin Roberts**, a Paramount
  second-unit cameraman, for Alfred Hitchcock's *Vertigo* (1958). Roberts had
  already built a camera that could change focal length quickly. He was not
  properly credited [S-01]. StudioBinder also names *Vertigo* (1958) as the
  first documented use [S-03].
- **Caveat:** the Wikipedia talk page disputes sole credit and mentions
  possible earlier uses. Treat the Roberts attribution as the commonly cited
  account, not settled fact [S-01, talk page via search].
- Notable uses [S-01]: Jaws (1975), Raging Bull (1980), Poltergeist (1982),
  Goodfellas (1990), The Lion King (1994), The Quick and the Dead (1995),
  The Fellowship of the Ring (2001), Shaun of the Dead (2004),
  Ratatouille (2007), Split (2016), Guardians of the Galaxy Vol. 2 (2017),
  Breaking Bad "Ozymandias", The Sopranos S1E12, Severance.

## 3. How film crews do it

What the sources say:

- Equipment: a dolly, which is a wheeled platform riding on track laid toward
  or away from the subject, and a lens with adjustable focal length [S-03].
- The **relative speed of dolly and zoom** is the defining factor [S-03].
  The zoom must move in unison with the dolly, which usually takes rehearsal
  [S-03; S-06 unverified].
- Focus has to stay on the subject for the whole move, because the
  camera-to-subject distance keeps changing [S-06 unverified].
- Motion-control rigs can be programmed to repeat a perfect move
  [S-06 unverified].
- Handheld versions tend to be shaky [S-06 unverified]. The effect can also
  be faked in post-production by keyframing scale and position
  [S-06 unverified].

**Not researched or not found.** The sources read do not cover specific crew
duties (dolly grip, focus puller, zoom operator), servo zoom motors, typical
speeds or focal-length ranges, or how the *Vertigo* stairwell shot was built.
Do not write any of this into the app or the App Store text without a source.

**What this means for the app (Inference).** On set, the crew controls both
speeds: the dolly and the zoom. In our app the zoom is automated and exact,
but the "dolly" is a person walking. That makes the person's pace the one
uncontrolled variable. The app's job is to make that pace easy to hit
(a countdown and progress bars; the owner removed speed guidance, D-050)
or to tolerate errors in it (the smart assist, D-046).

## 4. The math

### 4.1 Keeping the subject the same size

- Visible width at the subject's distance:
  `width = 2 · distance · tan(FOV / 2)` [S-01; Wikipedia writes the same
  formula solved for distance].
- `videoZoomFactor` "applies a centered crop for all image outputs, scaling as
  necessary to maintain output dimensions" [S-08]. A centred crop by a factor
  `z` divides `tan(FOV/2)` by `z`. **Derived.**
- Fraction of the frame the subject fills: `W / (2 · d · tan(FOV₀/2) / z)`,
  which is proportional to `z / d`. **Derived.**
- **Rule:** the subject stays the same size when `z / d` is constant:
  `z(t) = z₀ · d(t) / d₀`. **Derived.**
- On a virtual (multi-lens) camera, the switch-over zoom factors are defined
  as the factors "at which one of the constituent device's field of view
  matches the next constituent device's full field of view" [S-08]. So
  `videoZoomFactor` stays a consistent field-of-view scale across lenses, and
  the rule above holds across a lens switch. **Derived.** Confirm on a device
  in Stage 3.

### 4.2 Walking distance and speed (needed for "calculate the speed to step")

Start distance `d₀`, start zoom `z₀`, end zoom `z₁`, duration `T`:

- End distance: `d₁ = d₀ · z₁ / z₀`
- **Zoom out (z₁ < z₀) → walk forward** by `d₀ · (1 − z₁/z₀)`
- **Zoom in (z₁ > z₀) → walk backward** by `d₀ · (z₁/z₀ − 1)`
- Constant speed: `v = |d₁ − d₀| / T`

> **Not used in the app.** The owner removed the speed calculation (D-050,
> Session 4). This section stays as background research only.

All **Derived** from 4.1. The speed **cannot be computed without the start
distance `d₀`**. Owner decision D-023: `d₀` comes only from LiDAR, on
devices that have it, and the user never types it. What to show on devices
without LiDAR was settled by D-036: the progress bars only, with no
distance or speed guidance.

Worked examples (Derived), with `d₀ = 2 m`:

| Mode | Zoom | End distance | Walk | Speed, 3 s | Speed, 5 s |
|---|---|---|---|---|---|
| Zoom out, walk forward | 2× → 1× | 1.0 m | 1.0 m forward | 0.33 m/s | 0.20 m/s |
| Zoom out, walk forward | 3× → 1× | 0.67 m | 1.33 m forward | 0.44 m/s | 0.27 m/s |
| Zoom in, walk back | 1× → 2× | 4.0 m | 2.0 m back | 0.67 m/s | 0.40 m/s |
| Zoom in, walk back | 1× → 3× | 6.0 m | 4.0 m back | 1.33 m/s | 0.80 m/s |

Zooming in while walking back covers more ground for the same zoom ratio. For
a large ratio that can be impractical, so the UI should show the walking
distance before recording.

### 4.3 Why Apple's built-in zoom ramp does not fit

- `rampToVideoZoomFactor(_:withRate:)` scales zoom by `pow(2, rate · time)`.
  Apple: "Although the zoom factor will grow exponentially, this yields a
  visually linear zoom" [S-08].
- A person walking at **constant speed** changes `d` linearly, so the zoom
  must change **linearly in time**, `z(t) = z₀ + (z₁ − z₀) · t/T`. **Derived.**
- With the exponential ramp, a walker at constant speed sees the subject
  shrink or grow mid-shot. Subject size at mid-shot compared with the start
  (**Derived**):

| Zoom | Linear zoom at mid-shot | Ramp zoom at mid-shot | Subject size at mid-shot |
|---|---|---|---|
| 2× → 1× | 1.50 | 1.41 | 94% (6% smaller) |
| 1× → 3× | 2.00 | 1.73 | 87% (13% smaller) |
| 4× → 1× | 2.50 | 2.00 | 80% (20% smaller) |

- **Consequence:** the app drives `videoZoomFactor` itself, once per frame or
  on a fixed timer, along a linear profile (D-014).
- **Update (Session 10, D-074):** setting `videoZoomFactor` directly looked
  stepped on the device (L-9). The app now keeps the linear *profile* but
  moves the zoom with Apple's smooth ramp, re-aiming its rate about 30
  times a second (`ZoomRampControl`). For a ramp, `dz/dt = z · ln 2 · rate`,
  so `rate = (dz/dt) / (z · ln 2)` gives the linear speed at the current
  zoom. **Derived** from [S-08]. Setting `videoZoomFactor`
  requires `lockForConfiguration()` and cancels any running ramp [S-08].
  Stage 3 must confirm on a device that per-frame updates are smooth.

## 5. Competitor: "Dolly Zoom CAM" [S-07]

Listing facts (paraphrased, US store, read 2026-12-02):

- Developer Denis Prokopchuk. Free with in-app purchases. Photo & Video.
  17.6 MB. iPhone and iPod touch on iOS 12.4 or later; Mac with Apple M1 or
  later, marked "Not verified for macOS". English and Russian. Rated 4+.
  4.5 stars from 50 ratings.
- **Last update:** version 1.2 on 2020-01-28 ("Cosmetic changes"). Earlier:
  1.1 on 2019-09-28 (iOS 13 look), 1.0 on 2019-09-05.
- **Claimed features:** zoom-in or zoom-out mode; set the recording duration
  ("shorter means moving faster"); set the effect strength; set the distance
  to the subject; shoot vertically or horizontally; save to Camera Roll or
  share; no account needed.
- **In-app purchase listed:** "Reversed Dolly Zoom Effect", USD 2.99.
- **App Privacy:** "No Details Provided".
- **Reviews seen:** one complains recordings **stop about one second early**;
  one asks for a remote record trigger.

**How it probably works (Inference from the description; its code is not
visible).** It is open-loop and time-based. The user sets the mode, duration,
strength (zoom range), and distance. On capture the app zooms over the set
duration and the user moves to match. The listing does not say whether it
gives speed guidance.

**Owner-reported downsides** (from the owner's own use; not visible in the
listing): you cannot choose a specific lens (wide or telephoto), and
resolution is behind a paywall. The listing shows only one IAP, so the
resolution paywall could not be confirmed from the listing.

**Lessons for us:**
1. Record the full duration. The "stops one second early" complaint suggests
   the timeline and the recording are not aligned. Start the zoom timeline
   from the recording-started callback, and test the output file's duration
   (Stage 3 exit criterion).
2. Lens choice, resolution, and the reversed direction are free and built
   in (D-002).
3. Fill in the privacy label honestly ("Data Not Collected", if that stays
   true).
4. Consider a remote trigger later. The system Camera Control and the volume
   buttons are options (§6.7).
5. Original UI and name only. Do not copy the competitor (App Review 4.1
   [S-26, summary only]).

## 6. iOS camera capabilities (iOS 27.2 SDK)

All from the SDK headers [S-08, S-09, S-10] unless marked otherwise.

### 6.1 Cameras (device types)

- Physical cameras: `builtInWideAngleCamera`, `builtInUltraWideCamera`,
  `builtInTelephotoCamera`, `builtInTrueDepthCamera`,
  `builtInLiDARDepthCamera`.
- Virtual (multi-lens) cameras: `builtInDualCamera` (wide + tele),
  `builtInDualWideCamera` (ultra-wide + wide), `builtInTripleCamera`.
- New in iOS 27.1: `builtInOuterUltraWideCamera` and
  `builtInInnerUltraWideCamera`. Their meaning and which devices have them
  were **not researched**. Do not assume.
- **Rule (D-015):** never hard-code lens multipliers such as "0.5×, 1×, 3×".
  Discover cameras with `AVCaptureDevice.DiscoverySession` and read
  `constituentDevices` and `virtualDeviceSwitchOverVideoZoomFactors`.
- `displayVideoZoomFactorMultiplier` (iOS 18+) converts a device's
  `videoZoomFactor` into the number Apple's own interfaces show. Apple's
  example: zoom 1.0 × multiplier 0.5 is shown as "0.5". Use it for labels so
  our numbers match the system.

### 6.2 Zoom limits and quality

- On a physical camera, `videoZoomFactor` runs from 1.0 to
  `activeFormat.videoMaxZoomFactor`. A value outside the range raises
  `NSRangeException`. On virtual cameras, read `minAvailableVideoZoomFactor`
  and `maxAvailableVideoZoomFactor`.
- `videoZoomFactorUpscaleThreshold`: above this zoom the image is upscaled,
  which means quality loss.
- `secondaryNativeResolutionZoomFactors`: zoom factors where some sensors
  give "high-fidelity, non-upsampled images", meaning a sensor crop with no
  upscaling.
- **Use:** show a quality hint when the chosen zoom range enters upscaling.

### 6.3 Lens switching on virtual cameras (the "seamless transition" question)

- A virtual camera has one **primary constituent** camera producing frames.
  The main reason to switch is focal length: the longest lens that can reach
  the requested zoom gives the best image. Focus and exposure come second.
  For example, a telephoto lens whose minimum focus distance is 40 cm cannot
  focus on a closer subject, so the virtual camera falls back to the wide
  lens.
- Switching behaviours:
  - `.auto`: switches whenever the system thinks best (the default).
  - `.restricted`: fallback switches only under chosen conditions (zoom
    changed, focus mode changed, exposure mode changed). With **no**
    conditions, fallback switching is disabled. Switches needed to reach the
    requested zoom still happen.
  - `.locked`: stays on the current lens. Zoom cannot go below that lens's
    switch-over factor.
- While zooming **in**: when the zoom crosses a lens's switch-over factor,
  that lens becomes eligible and becomes active "if exposure and focus
  allow", after waiting for them to stabilise. While zooming **out** below
  the active lens's switch-over factor, a switch must happen.
- **Per recording:** `AVCaptureMovieFileOutput` can apply a different
  switching behaviour during recording only
  (`setPrimaryConstituentDeviceSwitchingBehaviorForRecording(_:restrictedSwitchingBehaviorConditions:)`).
  This lets the preview stay on `.auto` while the take itself is restricted
  [S-09].
- **New in iOS 27:**
  `setPrimaryConstituentDeviceSwitchingBehaviorLockedWithDevice(_:)` locks
  the virtual camera to a **specific** lens you choose. Check
  `isPrimaryConstituentDeviceSwitchingBehaviorLockedWithDeviceSupported`
  first. A running zoom ramp is clamped to the lens's range.
- `fallbackPrimaryConstituentDevices` limits which lenses may act as
  fallbacks.

**Options for a seamless dolly zoom across lenses:**

| Option | How | Pros | Cons |
|---|---|---|---|
| A. Auto | Virtual camera, `.auto` | Best quality at each zoom; Apple handles everything | A switch can happen at any moment, including fallback switches from focus or light changes |
| B. Restricted during the take | Virtual camera; movie output `.restricted` with no conditions | Only zoom-required switches happen, and they happen at known zoom factors; no surprise fallbacks mid-take | A switch while zooming in still waits for focus and exposure, so its exact moment is not guaranteed |
| C. Lock to a chosen lens | iOS 27 lock-with-device, or `.locked` | No switch at all, so the look stays consistent | Zoom beyond the lens is a digital crop (quality loss); the lens's lower zoom limit applies |
| D. Physical single-lens camera | Use e.g. `builtInTelephotoCamera` directly | No switch, simple | Same limits as C; preview and recording cannot borrow another lens |
| E. Plan the range | The UI suggests zoom ranges that stay on one lens | Avoids the problem | Limits creative range |

**Owner decision (D-024, supersedes the D-020 proposal):** the user decides.
When the zoom range crosses a lens boundary, the app explains the trade-off
and asks: **switch lenses** (optical quality, but a visible hiccup at the
switch) or **stay on the selected lens** (no hiccup, lower quality from
digital zoom). A camera-screen control lets the user set "switch
automatically" or "stay on lens" at any time.
- Switch lenses → option B (restricted switching during the take).
- Stay on lens → option C on iOS 27+, or option D / `.locked` on iOS 18–26
  (§6.11).
- The owner describes the hiccup as about 1 s. That is the owner's
  observation, **not yet measured**. Stage 3 records each switch on test
  devices: when it happened, how big the visual jump was, and whether locking
  exposure and white balance before the take reduces it. These effects are
  **not documented** by Apple and must be measured.

### 6.4 Recording

- `AVCaptureMovieFileOutput.maxRecordedDuration` sets a hard limit on the
  recorded duration. When the limit is reached, recording stops and the
  delegate gets an error explaining why [S-09].
- `availableVideoCodecTypes` lists the codecs available for the current
  configuration. "The first codec in the array is used by default." Codecs
  in the SDK: HEVC, H.264, ProRes 422 (Proxy, LT, standard, HQ), ProRes 4444,
  ProRes 4444 XQ, ProRes RAW (iOS 26+) [S-09, S-10]. **What a given iPhone
  offers must be read at runtime.**
- Resolution and frame rate come from `AVCaptureDevice.Format`
  (`activeFormat`), so the choices offered depend on the device.
- Stabilization modes: off, standard, cinematic, auto. Each mode's effect on
  a zoom-driven shot must be measured.
- `minimumFocusDistance` is in millimetres. On a virtual camera it reports
  the smallest value among its lenses.

### 6.5 Light ("flash")

- For video, the relevant control is the **torch** (continuous light):
  `hasTorch`, `isTorchAvailable`, `isTorchModeSupported`, `torchMode`.
  `torchMode` requires `lockForConfiguration()`. With torch mode **auto**, the
  torch turns on once recording starts if it is active [S-08].
- Whether front cameras report `hasTorch` was **not checked**. Read it at
  runtime and hide the control when there is no torch.

### 6.6 Architecture guidance from Apple's AVCam sample [S-11]

- A `CaptureService` **actor** owns all AVFoundation capture calls, because
  configuring and starting a session blocks and must stay off the main
  thread.
- The preview is an `AVCaptureVideoPreviewLayer` hosted as the backing layer
  of a `UIView` subclass, because SwiftUI cannot host layers directly.
- **Simulator has no camera access.** The camera must be tested on a
  physical device.
- AVCam adopts **LockedCameraCapture**, so it can launch from the Lock
  Screen, Control Center, the Action button, and the Camera Control. This
  needs extra app-extension targets.

### 6.7 Camera Control (iPhone 16 and later) [S-18]

- System overlay with sliders and pickers. The system also provides standard
  zoom and exposure controls. Controls must use SF Symbols, keep labels
  short, and put prominent values (such as major zoom steps) on sliders.
- Possible use: start a recording, or adjust zoom or duration, from the
  physical button. This also answers the competitor review asking for a
  remote trigger.
- Hardware-button capture (`AVCaptureEventInteraction`) is iOS 17.2+ [S-34].

### 6.8 LiDAR distance (owner decision D-023), added in Session 2

- `builtInLiDARDepthCamera` is "a device that consists of two cameras, one
  YUV and one LiDAR". The depth is "synchronized and perspective corrected to
  frames produced by the **paired** YUV camera" [S-08]. So LiDAR depth comes
  with **one** colour camera. It is not part of the triple camera's lens
  switching.
- Virtual devices "support limited zoom ranges when delivering depth data".
  Depending on the device format, a zoom factor outside the supported ranges
  either **raises an exception** or **suspends depth delivery** until the
  zoom returns to range (`supportedVideoZoomRangesForDepthDataDelivery`,
  iOS 17.2+) [S-08].
- "When depth data delivery is enabled, the effective
  videoZoomFactorUpscaleThreshold will be 1.0, meaning that all zoom factors
  that are not native zoom factors … result in digital upscaling" [S-08].
  **Depth delivery during a take would lower image quality.**
- Older behaviour (also in the header): with depth delivery on, setting a zoom
  factor snaps to the nearest supported factor "with a disruptive
  reconfiguration of the capture render pipeline" [S-08].
- `AVCaptureMultiCamSession` can run several cameras at once only for
  combinations listed in `supportedMultiCamDeviceSets` [S-08]. Whether the
  LiDAR camera plus a multi-lens camera is such a combination was **not
  checked**. It has to be read on a device.
- **Inference (to verify on a device in Stage 2):** measure distance while
  the user frames the shot, before recording. Then turn depth off (or switch
  inputs) for the take, so the zoom stays smooth and full quality. Showing a
  live distance **during** the take may be impossible without losing quality
  or smooth zoom. **Owner accepted this (D-036):** measure before the
  take only.
- Detect LiDAR at runtime by discovering `builtInLiDARDepthCamera`. Never
  check model names such as "Pro" (D-015). Some iPads also have a LiDAR
  camera; which ones was not researched.

### 6.9 Sound and haptics while recording audio (D-038)

- "Set allowHapticsAndSystemSoundsDuringRecording to YES in order to allow
  system sounds and haptics to play while the session is actively using audio
  input. Default value is NO." [S-29]. So by default, **haptic pacing cues are
  silenced while recording audio**, unless the app opts in.
- **Inference:** any pacing sound played through the speaker during the take
  will be picked up by the microphone and end up in the video.
- `AVCaptureEventInteraction.defaultCaptureSoundDisabled` (iOS 26+) relates
  to the capture sound for hardware-button capture [S-34]. Its exact
  behaviour was not researched.

### 6.10 Distance units from the phone's region (D-023)

- Foundation provides `Locale.measurementSystem` (`Locale.MeasurementSystem`)
  [S-30]. Distances will be formatted as `Measurement<UnitLength>` with the
  current locale, so the units follow the phone's region setting. Exact
  formatting behaviour (for example meters vs. feet and inches for UK
  English) is to be confirmed in unit tests.

### 6.11 API availability for minimum iOS 18 (D-026)

| API | Available from | Note |
|---|---|---|
| `displayVideoZoomFactorMultiplier` | iOS 18 | ✓ |
| `AVCaptureControl` (Camera Control) | iOS 18 | ✓ |
| `AVCaptureDeviceRotationCoordinator` | iOS 17 | ✓ |
| `AVCaptureEventInteraction` | iOS 17.2 | ✓ |
| Primary-constituent switching (auto/restricted/locked) | iOS 15 | ✓ |
| `supportedVideoZoomRangesForDepthDataDelivery` | iOS 17.2 | ✓ |
| `builtInLiDARDepthCamera` | iOS 15.4 | ✓ |
| **Lock to a specific lens** (`…LockedWithDevice`) | **iOS 27** | On iOS 18–26: set the zoom into that lens's range, then use `.locked`, which locks to the *active* lens, or use the single-lens physical camera (§6.3 option D) |
| `prefersInterfaceOrientationLocked` | iOS 26 | iPad only, see §7.6 |
| ProRes RAW codecs | iOS 26 | Behind availability checks |

Every iOS 26+ or 27+ API needs `if #available` with a working iOS 18 path.
**No iOS 18 Simulator runtime is installed** on this Mac (only iOS 27.x), so
iOS 18 behaviour needs a runtime download or a device on iOS 18.

### 6.12 File container (D-034), added in Session 3

- `AVCaptureMovieFileOutput` "writes captured media to QuickTime movie
  files" [S-09]. The output-file-type methods in that header belong to
  `AVCaptureAudioFileOutput`. So the container the capture system offers for
  video is **MOV**. MP4 would need a different pipeline (`AVAssetWriter` or
  re-export), which is not a system-offered capture option.
- Aspect ratios offered = the aspect ratios of the device's own capture
  formats (`AVCaptureDevice.formats` dimensions), read at runtime (D-015).

### 6.13 Photos access for the gallery of past takes (D-044, D-051)

- Add-only apps use `NSPhotoLibraryAddUsageDescription`. "For all other
  cases", including retrieving assets, apps need
  `NSPhotoLibraryUsageDescription` and read/write authorization [S-35].
- "The system automatically adds assets that your app creates with a
  PHAssetCreationRequest to the user's limited library selection" [S-35].
  So even with **Limited** access, the app can still see every take it saved.
- With Limited access the app "can't create or fetch user albums" [S-35].
  So the gallery should track its own takes by storing each asset's local
  identifier, not by using a Photos album. **Inference**, to confirm during
  implementation.
- Alternative: keep the app's own copy of every take in its container. This
  needs only add-only access but stores every video twice. **Owner chose
  Photos access (D-051).**

### 6.14 iOS 27 Camera app controls panel (owner reference for D-042)

- Reports (all **Unverified**, search summaries only): the iOS 27 Camera app
  opens a controls panel from a button with "six circles" or "six dots" in
  the bottom-right. The panel can be customized ("Edit", "Reset to
  Essentials") [S-37, S-38, S-39].
- SF Symbols has **no public six-circle grid**. The closest public symbols
  are `square.grid.3x2` and `rectangle.grid.3x2` (iOS 13+) [S-36]. A custom
  symbol would need owner approval (R4). **Owner chose `square.grid.3x2`
  (D-052).**

## 7. Apple guidelines that apply to this app

### 7.1 HIG: Privacy [S-15] (quoted)

- "Request permission only when your app clearly needs access."
- "Avoid requesting permission at launch unless the data or resource is
  required for your app to function." A camera app needs the camera to
  function, so asking at first use of the camera screen is consistent.
- Purpose strings: "Aim for a brief, complete sentence that's
  straightforward, specific, and easy to understand. Use sentence case, avoid
  passive voice, and include a period at the end."
- A screen shown before the system alert may have **only one button**,
  titled like "Continue" or "Next" and never "Allow", and no way to skip
  the alert.

### 7.2 HIG: Onboarding and launching [S-16, S-17]

- Onboarding should be "fast, fun, and optional". Prefer context-specific
  tips (TipKit). "Postpone nonessential setup".
- The launch screen should be nearly identical to the first screen, with
  **no text** ("any text you display won't be localized").
- Restore the previous state on relaunch: settings and last-used lens.

### 7.3 HIG: Sheets [S-19] (for the post-capture preview)

- On iPhone, "consider supporting the medium detent" for progressive
  disclosure. Include a **grabber** in a resizable sheet. Support **swipe to
  dismiss**, and ask for confirmation if dismissing would lose something
  (an unsaved take). Show one sheet at a time. Pair Done with Cancel.

### 7.4 Privacy manifest [S-12, S-13, S-14]

- `PrivacyInfo.xcprivacy` records the data the app collects and the
  required-reason APIs it uses. Since May 1, 2024, App Store Connect does not
  accept apps that use a required-reason API without declaring it.
- Reason codes we expect to need:
  - **CA92.1**: UserDefaults that only this app reads and writes (settings,
    language). Add it when UserDefaults is first used, in Stage 1.
  - **E174.1**: checking free disk space before writing files, where the app
    behaves visibly differently, for example "Not enough storage to record".
    Add it only if we call a disk-space API.
  - **C617.1**: file timestamps, size, or metadata inside the app container,
    for example if the review sheet shows a file size. Add it only if used.

### 7.5 App Review Guidelines [S-26]

Read word for word:
- 2.1(a) No placeholder text in a submitted build. No crashes or obvious
  technical problems. URLs must work.
- 2.3 Metadata, including privacy information, must reflect the app.
  2.3.3: screenshots show the app in use. 2.3.7: name at most 30 characters
  ("Dolly Vertigoff" is 15).
- 2.5.1 Public APIs only. 2.5.2 Stay inside the app's container.
  2.5.5 Must work on IPv6-only networks (the app has no networking).

**Seen only in a summary. Re-read the live page before Stage 8:**
- 5.1.1 Privacy policy link in App Store Connect **and** inside the app. The
  summary showed no exception for apps that collect no data. Purpose strings
  must clearly describe the use.
- 2.5.14 Explicit consent and a clear indication when recording.
- 4.1 No copycats. 4.2 Minimum functionality. 5.2.5 Nothing confusingly
  similar to Apple products.

### 7.6 iPad windows and orientation (D-026, D-041), added in Session 2

- `UIRequiresFullScreen` is **deprecated in iOS/iPadOS 26**. Apple: "In
  iPadOS 26 and later, support multitasking and dynamic resizing to make your
  iPad app flexible." [S-31]
- iOS 26+ `prefersInterfaceOrientationLocked` locks the scene's orientation
  only while "the scene is centered on the screen", "the same size as the
  screen", and "not occluded by another scene". The system turns the lock
  off as soon as these stop being true [S-32].
- **Consequence:** on iPhone, the owner's fixed-portrait layout with rotating
  icons is done with portrait-only `UISupportedInterfaceOrientations_iPhone`
  plus `AVCaptureDeviceRotationCoordinator`. On iPad, the camera screen must
  also work in resizable windows of any shape, so a permanently fixed portrait
  layout is not possible there. Owner decision D-041: rearrange in windows
  if possible; if not, leave it.

## 8. Localization: English + Mongolian

- **Mongolian is not an iOS system language.** On Apple's iOS 27 feature
  page, Mongolian is absent from the System Language list and appears only
  under QuickType keyboard support [S-24, checked against the raw page].
  So people cannot get a Mongolian app by setting their iPhone's language.
- Apple's general guidance: "Write your code so your app automatically adapts
  to the language and region settings of the device" [S-22].
- A developer-forum post reports Apple prefers linking to the app's page in
  Settings over an in-app language choice, and that the per-app Language row
  can be hidden [S-25, **Unverified**].
- **Conclusion (Inference).** Since Mongolian cannot be the device language,
  an in-app choice of English or Mongolian on first launch, as the owner
  requires (D-004), is the dependable way for Mongolian speakers to get the
  Mongolian interface.
- **How to switch at runtime is open.** Apple documents
  `.environment(\.locale, Locale(identifier: "mn"))` for choosing the
  localization in SwiftUI **previews** [S-23]. Whether it covers every string
  at runtime has **not been verified**. That includes `String(localized:)` in
  non-view code, system-provided labels, and Info.plist purpose strings, which
  the system shows in its own language. Stage 1 starts with a spike to test
  this (PLAN Stage 1, task 1.1).
- String Catalogs (`.xcstrings`) are Apple's current tool for strings,
  translations, and plurals [S-20, S-21].

### 8.1 Stage 1 spike results (RI-1, 2026-12-03). Verified, not assumed

Tested on the iPhone 17 Simulator (iOS 27.2) with the UI test
`LanguageFlowUITests` (screenshots in the result bundle) and unit tests:

| Question | Result | Evidence |
|---|---|---|
| Does `Text` follow `.environment(\.locale, …)` at runtime, not only in previews? | **Yes.** The first-launch screen switched to Mongolian instantly on tapping Монгол | UI test steps 1–2, screenshot |
| Does a locale like `mn_US` (Mongolian language, US region) find `mn.lproj`? | **Yes** | UI test step 2; `LocalizationTests` |
| Does a sheet follow a **later** locale change from the screen that presented it? | **No.** After switching to English inside the open Settings sheet, the screen behind it changed but the sheet's title stayed "Тохиргоо". Fixed by applying `.interfaceLocale()` inside the sheet (D-057, L-7) | First UI-test run failed at step 4; the UI hierarchy showed the presenter's "Settings" button in English and the sheet title still Mongolian. Passes after the fix |
| Can code outside views produce text in the in-app language? | **Yes**, with `LocalizedStringResource(…, locale:)` resolved by `String(localized:)` | `LocalizationTests.resourceWithInterfaceLocaleResolvesInThatLanguage` |
| What happens to strings with no Mongolian yet? | They show the English source text | `LocalizationTests.untranslatedStringFallsBackToEnglish`; screenshot |
| Swapping only the language in `Locale.Components` | **Drops the region** unless it is carried over in `languageComponents.region` (L-6) | `AppLanguageRegionTests` |

**Not yet tested:** system-drawn text, meaning permission alerts (purpose
strings) and AVKit player controls. Check these in Stage 2, when the first
permission prompt exists.

## 10. Test-device facts (read from the device, D-064)

### 10.1 iPhone 17e (owner's phone, iOS 27.2.1) [S-40]

| Camera | Type | Virtual | Zoom range | Native crop | Upscale from | Torch | Min focus |
|---|---|---|---|---|---|---|---|
| Back | `builtInWideAngleCamera` | No (single lens) | 1–123.75 | 2× | 2× (1080p format) | **Yes** | 120 mm |
| Front | `builtInWideAngleCamera` | No | 1–128.875 | — | ~1.91× | **No** | 200 mm |
| Front | `builtInTrueDepthCamera` | Yes (1 constituent) | 1–128.875 | — | ~1.91× | No | 200 mm |

- **No LiDAR** (`hasLiDAR: false`). The LiDAR distance (D-023) is hidden on
  this phone, and RI-9 cannot be done here.
- **Single back lens:** no lens switching. Every dolly zoom on this phone is
  digital. Lens-switch work (F11, D-024, RI-3) needs a multi-lens iPhone.
- **Quality note (Derived from the upscale threshold):** at the 1080p format,
  zoom up to 2× is a sensor crop without upscaling, so a 2×→1× or 1×→2×
  dolly zoom keeps full 1080p detail. Thresholds for other formats (4K)
  must be read again in Stage 4.
- **RI-5 answered for this phone:** the front camera has no torch (matches
  D-049).

## 9. Open research items

| # | Item | When |
|---|---|---|
| RI-1 | Runtime language switch. **Done** (§8.1); system-drawn text still to check in Stage 2 | Stage 1 ✅ / Stage 2 |
| RI-2 | Per-frame zoom smoothness, and any timer or display-link limits while recording | Stage 3 spike |
| RI-3 | Size and timing of the visual jump at lens switch-over, with and without exposure/WB lock and stabilization | Stage 3 device matrix |
| RI-4 | Which recording formats each test device offers (resolution, fps, codec, HDR) | Stage 4 |
| RI-5 | Front-camera torch availability | Stage 2 |
| RI-6 | Meaning of the iOS 27.1 inner/outer ultra-wide device types | Stage 2 |
| RI-7 | Re-read App Review Guidelines 5.1.1, 2.5.14, 4.1, 4.2 word for word | Stage 8 |
| RI-8 | Whether App Store Connect supports Mongolian metadata | Stage 8 |
| RI-9 | LiDAR: can the LiDAR camera run alongside the multi-lens camera (`supportedMultiCamDeviceSets`)? How long does switching inputs between framing and recording take? Is depth reliable at typical shooting distances? | Stage 2 spike (device with LiDAR) |
| RI-10 | How each aspect ratio and container is produced: **closed by D-034**: system-offered only, so no cropping and MOV only | — |
| RI-11 | Haptics during audio recording: are they audible in the recorded audio when allowed? | Stage 3 device test. Note (2026-12-04, D-151): the allow flag must be set after the capture configuration commit, or it is undone |
| RI-12 | Locale distance formatting per region. **Done**: `DistanceFormattingTests` (D-059) | Stage 1 ✅ |
| RI-13 | Name of the documented Info.plist key that stops iOS's automatic limited-Photos-access reminder (the Apple article mentions it; its page could not be found) | When convenient |
| RI-14 | Does the session accept a video-data output next to the movie output on each test device (frame guidance, D-080)? Read from the take log (`frameGuide=… available=…`) | Stage 4 device check |
