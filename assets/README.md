# Assets

Art, videos and App Store material, kept for later use. Nothing here is built into the app;
the app's own copies live in `DollyVertigoff/` (the icon, `Resources/HowTo/`).

| Folder | What |
|---|---|
| [`app-icon/`](app-icon) | The app icon as first generated (D-118) |
| [`how-to/art/`](how-to/art) | Pip and Toffee, the how-to mascots: the character sheet and three world paintings, made with ChatGPT (D-160) |
| [`how-to/videos-original/`](how-to/videos-original) | The four how-to videos at full quality. The app uses copies re-encoded to about 3 Mbps by [`tools/HowToVideos.swift`](../tools/HowToVideos.swift), in `DollyVertigoff/Resources/HowTo/howto-1…4.mp4` |
| [`how-to/meadow-walk.gif`](how-to/meadow-walk.gif) | The looping GIF in the main README, made from the third how-to video by [`tools/ReadmeGif.swift`](../tools/ReadmeGif.swift) (D-166) |
| [`readme/app-store-badge.svg`](readme/app-store-badge.svg) | Apple's black "Download on the App Store" badge, from Apple's App Store marketing tools, unchanged (D-167). Apple's artwork, used under Apple's marketing guidelines; **not covered by this repository's license** |
| [`intro-2026-12-03/`](intro-2026-12-03) | The first intro videos, kept after the Pip videos replaced them |
| [`app-store/screenshots/`](app-store/screenshots) | The App Store screenshots: iPhone 6.9" (1320 × 2868), iPhone 6.3" (1206 × 2622), iPad 13" (2064 × 2752), eight each (D-158) |
| [`app-store/source-app-screenshots/`](app-store/source-app-screenshots) | The 11 app screenshots from the iPhone 17e they were made from |

To make the screenshots again, see [`tools/Screenshots.swift`](../tools/Screenshots.swift). It also
needs the two takes used on screenshots 1 and 2, which are not in the repository. Output goes to
`build/app-store/`, which git ignores.

Rights: screenshots 1 and 2 show a Winnie the Pooh toast plush and an iPhone Home Screen; the
owner chose to use them despite the trademark risk (D-158). What stays public is open question Q-49.
