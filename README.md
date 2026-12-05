# Dolly Vertigoff

Make the **vertigo effect** with your iPhone or iPad. You walk, the app zooms.
Every feature is free. No ads, no account, no tracking.

<p align="center">
  <a href="https://apps.apple.com/app/id6842334896"><img src="assets/readme/app-store-badge.svg" alt="Download on the App Store" height="56"></a>
</p>

<p align="center">
  <img src="assets/app-store/screenshots/iphone-6.9in-1320x2868/03-every-control.png" alt="Every control, from minute one" width="190">
  <img src="assets/app-store/screenshots/iphone-6.9in-1320x2868/05-stabilization.png" alt="Bring your own gimbal" width="190">
  <img src="assets/app-store/screenshots/iphone-6.9in-1320x2868/06-manual.png" alt="Manual when you want it" width="190">
  <img src="assets/app-store/screenshots/iphone-6.9in-1320x2868/07-guides.png" alt="Frame it right" width="190">
</p>

## What is a dolly zoom?

The camera moves toward your subject while the lens zooms out, or moves away while it zooms
in. Your subject stays the same size, but the world behind it seems to stretch or shrink.
Alfred Hitchcock made it famous in *Vertigo* (1958); Steven Spielberg used it in *Jaws*.

Doing it by hand takes a dolly, a zoom lens and a lot of practice. This app does the zoom
for you, so all you do is walk.

Learn more:

- [Dolly zoom](https://en.wikipedia.org/wiki/Dolly_zoom) on Wikipedia
- [What is a dolly zoom shot?](https://www.studiobinder.com/blog/dolly-zoom/) by StudioBinder
- [The dolly zoom shot](https://www.adobe.com/creativecloud/video/production/cinematography/camera-shots-and-angles/dolly-zoom-shot.html) by Adobe
- [How to do a dolly zoom, with 12 examples](https://shotkit.com/dolly-zoom/) by ShotKit
- [The Hitchcock zoom: its history and how to do it](https://www.videomaker.com/how-to/shooting/composition/the-hitchcock-zoom-its-history-and-how-to-achieve-it/) by Videomaker

## How to film one

<p align="center">
  <img src="assets/how-to/meadow-walk.gif" alt="Pip and Toffee in the meadow, from the app's How to Film guide" width="360">
</p>

1. **Set Start and End.** Tap Start and zoom to where the take begins. Tap End and zoom to
   where it finishes.
2. **Tap record.** After the countdown, walk toward your subject or away from it (the screen
   says which way) at an even pace. Keep it in the middle.
3. **Stop when the bars on the sides run out.** The take is saved to Photos.

Stuck? Tap **?** next to the record button for a short how-to with Pip and Toffee.

## What you can control

- **Format:** resolution, frame rate, SDR, P3 or HDR color, and codec, as far as your iPhone goes
- **Focus, exposure, white balance:** Auto, Lock or Manual, with sliders
- **Stabilization:** off for your own gimbal, or any mode your iPhone offers
- **Guides:** Rule of Thirds, Golden Ratio, or an outline of your first frame
- **Lens:** pick one back camera on iPhones that have more than one
- **Buttons:** the volume buttons and Camera Control (iPhone 16 and later) start a take

## Requirements

- iPhone or iPad with iOS / iPadOS 26 or later: [get it on the App Store](https://apps.apple.com/app/id6842334896)
- To build: Xcode 27.2. Camera features need a real iPhone; the Simulator has no camera.

## Build and test

```sh
xcodebuild test -project DollyVertigoff.xcodeproj -scheme DollyVertigoff \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

App Store archive steps are in [`CLAUDE.md`](CLAUDE.md).

## Privacy

Nothing leaves your device. Settings stay on the phone and takes go to your Photos library.
Read the [privacy policy](https://nmka55.github.io/DollyVertigoff/privacy.html).

## Project docs

| Doc | What's in it |
|---|---|
| [`CLAUDE.md`](CLAUDE.md) | Start here: how to work on the project |
| [`docs/TODO.md`](docs/TODO.md) | What's being worked on |
| [`docs/MEMORY.md`](docs/MEMORY.md) | Where things stand, key facts |
| [`docs/PLAN.md`](docs/PLAN.md) | The plan, stage by stage |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | How the code is organised |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Every decision and why |
| [`docs/DEVELOPMENT_LOG.md`](docs/DEVELOPMENT_LOG.md) | What changed, session by session |
| [`docs/AUDIT_LOG.md`](docs/AUDIT_LOG.md) | Code audits and their fixes |
| [`docs/OPEN_QUESTIONS.md`](docs/OPEN_QUESTIONS.md) | Questions for the owner |
| [`docs/APP_STORE.md`](docs/APP_STORE.md) | The App Store listing text and review notes |
| [`docs/DEVELOPMENT_RULES.md`](docs/DEVELOPMENT_RULES.md) | The working rules |
| [`docs/RESEARCH.md`](docs/RESEARCH.md) | Dolly zoom, iOS camera APIs, Apple's guidelines |
| [`docs/SOURCES.md`](docs/SOURCES.md) | Every source used |
| [`assets/README.md`](assets/README.md) | Art, videos and App Store screenshots |
| [`tools/README.md`](tools/README.md) | Mac tools that made the App Store images and the how-to videos |

## License

[PolyForm Noncommercial License 1.0.0](LICENSE.md). You may use, copy, change and share this
code for **non-commercial** purposes, such as personal use, study, research, hobby projects,
and charities, schools or public bodies. **Commercial use is not allowed.** This is a
source-available license, not an OSI "open source" license.

Required Notice: Copyright 2026 nmka55 (https://github.com/nmka55)

<sub>Apple and the Apple logo are trademarks of Apple Inc., registered in the U.S. and other countries. App Store is a service mark of Apple Inc., registered in the U.S. and other countries.</sub>
