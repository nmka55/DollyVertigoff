# App Store listing: Dolly Vertigoff 1.0

The text and settings for App Store Connect, matching build 1.0 (4). Every claim describes what
the app does today. Character limits are Apple's.

## Check of App Store Connect (2026-12-05, read through the API)

Matches this file: name, subtitle, promotional text, keywords, support and privacy URLs,
categories, age rating (every question answered None: 4+), iPad 13" screenshots.
To fix before submitting:

- [x] **Build:** build 4 attached (the owner switched it from build 1)
- [x] **iPhone screenshots:** App Store Connect now offers iPhone, iPhone Duo, iPad and Apple
  Watch slots and no longer takes the 6.9" size; the iPhone slot holds the 6.3" set
  (1206 × 2622). If submission asks for iPhone Duo screenshots, `tools/Screenshots.swift`
  can render that size
- [x] **Description:** replaced through the API with the one below (the old one promised
  outline color, thickness and opacity settings, which are gone, and had a "familiar from
  the first tap" paragraph pointing at the likeness to Apple's Camera app, guideline 5.2.5)
- [x] **Review notes:** replaced through the API with the ones at the end
- [x] **Copyright:** the owner's full name (owner's choice)
- [x] **Submitted for review** by the owner: **Waiting for Review** since 2026-12-04 16:02 UTC,
  build 4, released automatically after approval. Read back after submitting: all text
  above matches App Store Connect word for word; 8 iPhone and 8 iPad screenshots
- [x] **Live on the App Store** (checked 2026-12-05): https://apps.apple.com/app/id6842334896

## Product page

**Name** (30): `Dolly Vertigoff`

**Subtitle** (29 of 30):
```
Vertigo effect, automatically
```

**Promotional text** (150 of 170; can be changed any time without a review):
```
Film the famous vertigo effect in seconds: set where the zoom starts and ends, tap record and walk. Every feature is free, with no ads and no account.
```

**Keywords** (96 of 100; commas, no spaces; "dolly" is left out because the app name is already searched):
```
vertigo,zoom,zolly,trombone shot,cinematic,filmmaking,video effect,camera,film,movie,perspective
```

**Description:**
```
Dolly Vertigoff turns your iPhone into a dolly zoom camera.

The dolly zoom, the "vertigo effect" made famous by classic thrillers, keeps your subject the same size while the world behind it stretches or shrinks. Film crews do it with a camera dolly and a zoom lens moved in perfect sync. Dolly Vertigoff does the zoom for you: you just walk.

HOW IT WORKS
• Set where the zoom starts and ends, for example 2× to 1×.
• Choose how long the take lasts, from 1 to 20 seconds.
• Tap record. After a short countdown the app zooms smoothly and evenly over the whole take while you walk toward or away from your subject. A hint tells you which way to walk, and bars on both sides of the screen show the time left.
• Every take is saved to Photos automatically and plays right away.

MADE FOR THE EFFECT
• Smooth automatic zoom at an even speed from the first frame to the last.
• A circular zoom dial and quick lens buttons.
• Guides: Rule of Thirds or Golden Ratio. With stabilization off, an outline or a see-through copy of the first frame helps keep your subject in place.
• Zoom kept within the range your camera handles well, with a short note when you go into digital zoom.
• On iPhones with more than one back camera, pick one lens or let the camera switch.

FULL CONTROL
• Resolution, frame rate, color (including HDR and Apple Log on supported devices) and codec.
• Focus, exposure (EV, ISO, shutter speed) and white balance: Auto, Lock or Manual.
• Stabilization: turn it off to use your own gimbal, or pick any mode your iPhone offers.
• Tap to focus, hold to lock focus and exposure, flash, front and back cameras.
• Record with the volume buttons, or with Camera Control on iPhone models that have it.

AND ALSO
• How to Film: four short animated guides with Pip and Toffee, one tap from the camera.
• A gallery of your past takes; swipe down to get back to the camera.
• iPhone and iPad.

FREE AND PRIVATE
Every feature is free. No ads, no subscriptions, no account. Nothing leaves your device: no tracking, no data collection. The source code is public on GitHub.
```

**Copyright:** the year and the owner's name, as entered in App Store Connect (`2026` and the
owner's legal name; `2026 nmka55` would also do).

## URLs

| Field | URL |
|---|---|
| Support URL | https://nmka55.github.io/DollyVertigoff/support.html |
| Marketing URL (optional) | https://nmka55.github.io/DollyVertigoff/ |
| Privacy Policy URL | https://nmka55.github.io/DollyVertigoff/privacy.html |

## Settings

| Setting | Value |
|---|---|
| Category | Photo & Video (secondary: Entertainment) |
| Price | Free |
| Age rating | 4+ (no objectionable content) |
| App Privacy label | Data Not Collected |
| Encryption | Uses no non-exempt encryption (declared in the app, `ITSAppUsesNonExemptEncryption = NO`) |
| Sign-in | Not required |
| Release | Automatically after approval (as set) |

## Screenshots

From [`assets/app-store/screenshots/`](../assets/app-store/screenshots): the iPhone 6.9" set
(1320 × 2868) and the iPad 13" set (2064 × 2752); the 6.3" set if App Store Connect asks for
it. Only screenshots are uploaded: no header, search image or preview (D-162). Screenshots 1
and 2 show a Winnie the Pooh plush; the owner chose to keep them (D-158, D-165).

## Notes for App Review

The notes in App Store Connect, corrected for build 4 (the earlier version named a language
setting and frame guidance in Settings, both gone):

```
Dolly Vertigoff records "dolly zoom" (vertigo effect) videos: the camera zooms
automatically over a short take while the person filming walks toward or away from
the subject, so the subject keeps its size while the background stretches or shrinks.

NO ACCOUNT NEEDED
There is no sign-in, no account, no in-app purchase, no subscription, no ads and no
tracking. Every feature is free. Nothing is sent over the network; all processing
happens on the device. The only links (Settings > Privacy Policy, Source Code on GitHub)
open Safari.

PLEASE TEST ON A DEVICE WITH A CAMERA
The app needs a real iPhone or iPad camera. In Simulator it shows "No Camera Available".

FIRST LAUNCH
1. Three short intro pages explain the effect (Next or Skip).
2. "Before You Start" explains the three permissions; Continue shows the system prompts:
   - Camera: required to record.
   - Photos: required to record, because every take is saved to the Photos library.
     Limited access works: the app only reads back the takes it recorded itself.
   - Microphone: optional. If declined, takes are recorded without sound and the app
     says so on screen.
   If a permission is declined, the app keeps working and explains how to allow it.

HOW TO RECORD A DOLLY ZOOM (about 1 minute)
1. On the camera screen, tap START in the pill at the bottom, then choose a zoom with
   the zoom buttons (for example 2x). Swiping sideways or holding on the zoom buttons
   opens a circular zoom dial.
2. Tap END and choose another zoom (for example 1x).
3. Optional: the stopwatch icon at the top sets the take length (default 3 s), the timer
   icon sets the countdown (default 3 s).
4. Point at a person or object a few meters away and tap the red record button (the
   volume buttons also work). After the countdown, walk slowly and steadily toward the
   subject while the app zooms; bars on both sides show the remaining time, and a short
   hint above the controls says which way to walk.
5. When the take ends it is saved to Photos and plays in a preview. The round thumbnail
   at the bottom left opens the gallery of past takes (view only; swipe down to close).

OTHER FEATURES
- "?" button left of the record button: How to Film, four short animated guides.
- Six-dots button (or swipe up): format (resolution, frame rate, color, codec), focus,
  exposure, white balance, stabilization and guides (Rule of Thirds, Golden Ratio; with
  stabilization off also an outline or see-through copy of the take's first frame).
- On iPhones with more than one back camera: a lens button at the top and a Lens
  Switching setting in the six-dots panel.
- Settings (gear icon): preview after capture, sound cues during recording, privacy
  policy, source code.
- On iPhone models with Camera Control, pressing it records, and its overlay offers
  zoom, Start/End and duration.
- iPad is supported in all orientations.
```
