# Tools

Small Swift programs that run on your **Mac**, not on the iPhone. They made the App Store
images and prepared the how-to videos. They are not part of the app, so they live outside
the app folder: Xcode builds every Swift file in `DollyVertigoff/` into the app, and these
use Mac-only code that would break that build.

| Tool | What it makes | Used for |
|---|---|---|
| [`Screenshots.swift`](Screenshots.swift) | The 8 App Store screenshots in 3 sizes | ✅ the listing |
| [`HowToVideos.swift`](HowToVideos.swift) | Small copies of the how-to videos for the app | ✅ the app |
| [`AppPreview.swift`](AppPreview.swift) | A 25-second App Store preview video | not uploaded |
| [`StoreAssets.swift`](StoreAssets.swift) | The App Store header and search images | not uploaded |
| [`ReadmeGif.swift`](ReadmeGif.swift) | The looping GIF in the main README | ✅ the README |

## How to run them

You need a Mac with Xcode. Run the commands from the repository's top folder. Each tool is
built once with `swiftc`, then run. Output goes to `build/`, which git ignores.

### Screenshots.swift

Makes the App Store screenshots: a black page, a headline with one yellow word, and real parts
of the app (cards cropped from app screenshots, or frames from two takes). It renders all three
sizes Apple asks for: iPhone 6.9" (1320 × 2868), iPhone 6.3" (1206 × 2622) and iPad 13"
(2064 × 2752), as PNG without transparency.

```sh
swiftc -O tools/Screenshots.swift -o build/screenshots
build/screenshots <input folder> build/app-store
```

The input folder needs the 11 app screenshots in
[`assets/app-store/source-app-screenshots/`](../assets/app-store/source-app-screenshots) and
the two takes used on screenshots 1 and 2 (`take-3932…mov`, `take-A375…mov`), which are not in
the repository. The file names, headlines and layout are written in the tool itself.

### HowToVideos.swift

Shrinks the how-to videos for the app: square 1024 × 1024, 24 fps, about 3 Mbps, no sound.
It took the four Pip and Toffee videos from 32 MB to 9.3 MB with no visible difference.

```sh
swiftc -O -swift-version 5 tools/HowToVideos.swift -o build/howto-videos
build/howto-videos assets/how-to/videos-original/1-pip-in-the-golden-hour.mp4 DollyVertigoff/Resources/HowTo/howto-1.mp4
```

Give it any number of `input output` pairs. Inputs must already be 1024 × 1024.

### AppPreview.swift

Cuts an App Store preview video from a screen recording made on the iPhone: five in-app
moments with short text over them, scaled to 886 × 1920, 30 fps, H.264, stereo sound, which is
what Apple asks for. The cut times are written in the tool for one particular recording, so a
new recording needs new times.

```sh
swiftc -O -swift-version 5 tools/AppPreview.swift -o build/app-preview
build/app-preview <screen recording.MP4> build/app-store/AppPreview-886x1920.mp4
```

### StoreAssets.swift

Makes Apple's newer App Store images (iOS 27 and later): the product page header
(3840 × 1646, a filmstrip of one take) and the search result image (3840 × 2560, a headline
beside two app screens). It also writes a copy of each with Apple's safe area outlined, to
check what every device shows.

```sh
swiftc -O -swift-version 5 tools/StoreAssets.swift -o build/store-assets
build/store-assets <folder with the takes> <screen recording.MP4> build/app-store
```

### ReadmeGif.swift

Turns a square video into a GIF that loops forever. GitHub plays GIFs inside a README, but not
videos stored in the repository. The README's "How to film one" GIF is the meadow walk at
480 × 480 and 12 fps, 72 frames, about 0.9 MB.

```sh
swiftc -O -swift-version 5 tools/ReadmeGif.swift -o build/readme-gif
build/readme-gif assets/how-to/videos-original/3-pip-and-toffee-meadow-walk.mp4 assets/how-to/meadow-walk.gif 480 12
```

## More

- Why the App Store images look the way they do: decisions D-158 and D-159 in
  [`docs/DECISIONS.md`](../docs/DECISIONS.md)
- The how-to videos: D-160; the folder layout: D-164; the README GIF: D-166
- Where the finished images and videos are kept: [`assets/`](../assets/README.md)
