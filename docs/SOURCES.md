# Source Registry

Every external fact used in this project must trace back to an entry here
(rule R2 in `DEVELOPMENT_RULES.md`). Cite sources elsewhere as `[S-xx]`.

**Reliability levels**
- **Primary**: Apple documentation, Apple SDK headers, Apple guidelines, the App Store listing itself.
- **Secondary**: encyclopedias, film-school articles, blogs, forum posts.
- **Unverified**: only seen through a search-result summary or a partial read. Do not build features on an unverified fact. Verify it first.

**How Apple pages were read.** `developer.apple.com` pages are rendered with
JavaScript, and an ordinary fetch returns an empty shell. The same content is
served as DocC JSON at `https://developer.apple.com/tutorials/data/<path>.json`,
for example `.../tutorials/data/design/human-interface-guidelines/privacy.json`.
Use that route (see DEVELOPMENT_LOG, Session 1, lesson L-2).

| ID | Source | Location | Level | Accessed | Supports |
|---|---|---|---|---|---|
| S-01 | Wikipedia, "Dolly zoom" (revision 1388630331, last edited 2026-11-29) | https://en.wikipedia.org/wiki/Dolly_zoom | Secondary | 2026-12-02 | Names, definition, width/FOV/distance formula, history (Irmin Roberts, Vertigo), film examples |
| S-02 | Rob Hardy, "Everything You Need to Know About the Dolly Zoom", No Film School, 2014-01-21 | https://nofilmschool.com/2014/01/everything-need-know-dolly-zoom | Secondary | 2026-12-02 | Definition, use with purpose and technical precision, Goodfellas and Road to Perdition examples |
| S-03 | StudioBinder, "Dolly Zoom Shot" guide | https://www.studiobinder.com/blog/dolly-zoom/ | Secondary | 2026-12-02 | Dolly plus zoom lens in opposite directions; relative speed is the defining factor; practise first; emotional uses by direction |
| S-04 | Adobe, "Dolly zoom shot" | https://www.adobe.com/creativecloud/video/production/cinematography/camera-shots-and-angles/dolly-zoom-shot.html | **Unverified** (search summary only) | 2026-12-02 | Hitchcock had the idea and Roberts built the camera and lens moves |
| S-05 | Film School Rejects, "How Does the Dolly Zoom Work?" | https://filmschoolrejects.com/dolly-zoom/ | **Failed** (HTTP 404) | 2026-12-02 | Nothing; listed so nobody retries it |
| S-06 | Web search summary of Adobe, Videvo, and WeVideo pages on shooting a dolly zoom | https://videvo.net/blog/dolly-zoom-whats-behind-the-vertigo-effect · https://wevideo.com/blog/dolly-zooms | **Unverified** (search summary only) | 2026-12-02 | Rehearsal for timing; focus kept on the subject; motion-control rigs can automate the move; handheld versions tend to be shaky; post-production keyframing as a fallback |
| S-07 | App Store listing, "Dolly Zoom CAM" by Denis Prokopchuk (US store) | https://apps.apple.com/us/app/dolly-zoom-cam/id1477057052 | Primary (the listing), paraphrased | 2026-12-02 | Competitor features, IAP, version history, ratings, privacy label |
| S-08 | iOS 27.2 SDK header `AVCaptureDevice.h` | `/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS27.2.sdk/System/Library/Frameworks/AVFoundation.framework/Headers/AVCaptureDevice.h` | Primary | 2026-12-02 | Device types, virtual-device lens switching, iOS 27 lens lock, zoom, ramp, torch, focus, stabilization |
| S-09 | iOS 27.2 SDK header `AVCaptureFileOutput.h` | same folder, `AVCaptureFileOutput.h` | Primary | 2026-12-02 | `maxRecordedDuration`, `availableVideoCodecTypes`, switching behaviour while recording |
| S-10 | iOS 27.2 SDK header `AVVideoSettings.h` | same folder, `AVVideoSettings.h` | Primary | 2026-12-02 | Video codec constants (HEVC, H.264, ProRes family) |
| S-11 | Apple, "AVCam: Building a camera app" (sample code) | https://developer.apple.com/documentation/avfoundation/avcam-building-a-camera-app | Primary | 2026-12-02 | `CaptureService` actor pattern; Simulator has no camera access; preview layer hosted in a UIView; LockedCameraCapture |
| S-12 | Apple, "Privacy manifest files" | https://developer.apple.com/documentation/bundleresources/privacy-manifest-files | Primary | 2026-12-02 | `PrivacyInfo.xcprivacy` contents and how to create it |
| S-13 | Apple, "Describing use of required reason API" | https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api | Primary | 2026-12-02 | Since May 1, 2024, App Store Connect rejects apps that use required-reason APIs without declaring a reason |
| S-14 | Apple, `NSPrivacyAccessedAPITypeReasons` | https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons | Primary | 2026-12-02 | Reason codes: CA92.1 (UserDefaults, own app), E174.1 (disk space check before writing), 85F4.1 (show disk space), C617.1 (file metadata inside app container) |
| S-15 | Apple HIG, "Privacy" | https://developer.apple.com/design/human-interface-guidelines/privacy | Primary | 2026-12-02 | When to request permission, purpose-string style, pre-alert screen rules |
| S-16 | Apple HIG, "Onboarding" | https://developer.apple.com/design/human-interface-guidelines/onboarding | Primary | 2026-12-02 | Fast optional onboarding, TipKit tips, permission requests in onboarding |
| S-17 | Apple HIG, "Launching" | https://developer.apple.com/design/human-interface-guidelines/launching | Primary | 2026-12-02 | Launch screen without text; restore previous state |
| S-18 | Apple HIG, "Camera Control" | https://developer.apple.com/design/human-interface-guidelines/camera-control | Primary | 2026-12-02 | Camera Control overlay, controls, SF Symbols only, LockedCameraCapture |
| S-19 | Apple HIG, "Sheets" | https://developer.apple.com/design/human-interface-guidelines/sheets | Primary | 2026-12-02 | Detents (medium/large), grabber, swipe to dismiss, one sheet at a time |
| S-20 | Apple, "Localization" (Xcode) | https://developer.apple.com/documentation/xcode/localization | Primary | 2026-12-02 | Localization workflow; String Catalogs |
| S-21 | Apple, "Localizing and varying text with a string catalog" | https://developer.apple.com/documentation/xcode/localizing-and-varying-text-with-a-string-catalog | Primary | 2026-12-02 | String Catalog workflow |
| S-22 | Apple, "Supporting multiple languages in your app" | https://developer.apple.com/documentation/xcode/supporting-multiple-languages-in-your-app | Primary | 2026-12-02 | "Write your code so your app automatically adapts to the language and region settings of the device." |
| S-23 | Apple, "Previewing localizations" | https://developer.apple.com/documentation/xcode/previewing-localizations | Primary | 2026-12-02 | SwiftUI `.environment(\.locale, …)` selects the localization in previews |
| S-24 | Apple, "iOS and iPadOS 27 – Feature Availability" | https://www.apple.com/ios/feature-availability/ | Primary | 2026-12-02 | System Language list has no Mongolian; Mongolian appears only under QuickType keyboard language support (checked against the raw HTML) |
| S-25 | Apple Developer Forums thread 721302, "Localization settings hidden if only 1 preferred language in iOS" | https://developer.apple.com/forums/thread/721302 | **Unverified** (search summary only) | 2026-12-02 | A developer reports Apple asks apps to link to Settings rather than offer an in-app language choice; the per-app Language row may be hidden |
| S-26 | Apple, "App Review Guidelines" | https://developer.apple.com/app-store/review/guidelines/ | Primary, **partly read** | 2026-12-02 | Read word for word: 2.1, 2.3, 2.3.3, 2.3.7, 2.5.1, 2.5.2, 2.5.5. **Seen only in a summary, so re-read before relying on them:** 5.1.1 (privacy policy link in App Store Connect and in the app; purpose strings), 2.5.14 (recording indicator and consent), 4.1, 4.2, 5.2.5 |
| S-27 | Xcode 27.2 project templates (local) | `/Applications/Xcode.app/Contents/Developer/Library/Xcode/Templates/Project Templates/Base/` | Primary | 2026-12-02 | Default build settings for new apps: MainActor default isolation, approachable concurrency, String Catalog symbols, Swift 5 language mode by default |
| S-28 | iOS 27.2 SDK, SwiftUI module interface | `/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS27.2.sdk/System/Library/Frameworks/SwiftUI.framework/` | Primary | 2026-12-02 | Available for checking API details offline |
| S-29 | iOS 27.2 SDK header `AVFAudio/AVAudioSession.h` | `…/iPhoneOS27.2.sdk/System/Library/Frameworks/AVFAudio.framework/Headers/AVAudioSession.h` | Primary | 2026-12-02 | `setAllowHapticsAndSystemSoundsDuringRecording` (iOS 13+): system sounds and haptics do **not** play while audio input is active unless the app opts in (default NO) |
| S-30 | iOS 27.2 SDK, Foundation module interface | `…/iPhoneOS27.2.sdk/System/Library/Frameworks/Foundation.framework/Modules/Foundation.swiftmodule/arm64e-apple-ios.swiftinterface` | Primary | 2026-12-02 | `Locale.measurementSystem` and `Locale.MeasurementSystem` exist (used for the distance units the owner requires) |
| S-31 | Apple, `UIRequiresFullScreen` | https://developer.apple.com/documentation/bundleresources/information-property-list/uirequiresfullscreen | Primary | 2026-12-02 | Deprecated in iOS/iPadOS 26.0. "In iPadOS 26 and later, support multitasking and dynamic resizing." Describes compatibility-mode behaviour |
| S-32 | Apple, `UIViewController.prefersInterfaceOrientationLocked` (iOS/iPadOS 26.0+) | https://developer.apple.com/documentation/uikit/uiviewcontroller/prefersinterfaceorientationlocked | Primary | 2026-12-02 | The orientation lock is honoured only when the scene is centred, the same size as the screen, and not occluded |
| S-33 | Signing certificate in this Mac's keychain (`security find-identity -v -p codesigning`; subject `OU`) | local keychain | Primary (local evidence) | 2026-12-02 | The only code-signing identity is "the owner's Apple Development certificate", team OU = `Z584JMNMJ5` |
| S-34 | iOS 27.2 SDK header `AVKit/AVCaptureEventInteraction.h` | `…/iPhoneOS27.2.sdk/System/Library/Frameworks/AVKit.framework/Headers/AVCaptureEventInteraction.h` | Primary | 2026-12-02 | Hardware-button capture events, iOS 17.2+; `defaultCaptureSoundDisabled` iOS 26+ |
| S-35 | Apple, "Delivering an Enhanced Privacy Experience in Your Photos App" | https://developer.apple.com/documentation/photokit/delivering-an-enhanced-privacy-experience-in-your-photos-app | Primary | 2026-12-02 | Add-only apps use `NSPhotoLibraryAddUsageDescription`; any other access (for example retrieving assets) needs `NSPhotoLibraryUsageDescription`. "The system automatically adds assets that your app creates with a PHAssetCreationRequest to the user's limited library selection." With Limited access, apps can't create or fetch user albums |
| S-36 | SF Symbols name list on this Mac (`/System/Library/CoreServices/CoreGlyphs.bundle/Contents/Resources/name_availability.plist`) | local | Primary (local) | 2026-12-02 | `square.grid.3x2` and `rectangle.grid.3x2` exist (iOS 13+). There is **no** public `circle.grid.2x3` or `circle.grid.3x2` six-circle symbol |
| S-37 | MacRumors, "iOS 27: Customize Controls in the Camera App" | https://www.macrumors.com/how-to/ios-set-up-controls-camera-app/ | **Unverified** (search summary only) | 2026-12-02 | The Camera controls panel opens from "the button with six circles inside in the bottom-right"; it has an Edit mode and "Reset to Essentials" |
| S-38 | 9to5Mac, "iOS 27 gives Camera app on iPhone three powerful new features" (2026-09-15) | https://9to5mac.com/2026/09/15/ios-27-gives-camera-app-on-iphone-three-powerful-new-features/ | **Unverified** (search summary only) | 2026-12-02 | The controls panel opens from "the icon with six dots in the bottom-right" |
| S-39 | Cult of Mac, "iOS 27 Camera features" | https://www.cultofmac.com/news/ios-27-camera-features | **Unverified** (search summary only) | 2026-12-02 | The Camera Controls grid button moved from the top to the right side; the menu adds toggles (depth, Night mode, grid, level, format) |
| S-40 | Capability report from the owner's iPhone 17e (DEBUG `CapabilityReport`, D-064), pulled with `devicectl` | `build/DeviceReports/iphone17e-camera-capabilities.json` (git-ignored; values copied into RESEARCH §10) | Primary (device) | 2026-12-03 | iPhone 17e, iOS 27.2.1: one back wide camera, not virtual, zoom 1–123.75, `secondaryNativeResolutionZoomFactors` [2], upscale threshold 2 (1080p format), torch yes; front wide camera, no torch; no LiDAR |
| S-41 | DEBUG take log from the owner's iPhone 17e (`TakeLog`), pulled with `devicectl` | `build/DeviceReports/iphone17e-take-log.txt` (git-ignored; values in DEVELOPMENT_LOG Session 10) | Primary (device) | 2026-12-03 | Three takes (build before D-074): planned 3.0/3.0/10.5 s → file 3.233/3.200/10.735 s; one audio track each; all saved to Photos |

## Adding a source

1. Add the next `S-xx` row. Do not renumber existing rows.
2. Set the level honestly. A page you only saw summarised is **Unverified**.
3. If a fetch failed, add a row anyway with the failure, so nobody repeats it.
4. When an unverified fact is later confirmed, update the row and note the
   change in `DEVELOPMENT_LOG.md`.
