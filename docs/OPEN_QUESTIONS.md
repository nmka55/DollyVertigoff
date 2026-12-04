# Open Questions for the Owner

Rule R1: do not build anything that depends on an open question. When the
owner answers, record it in `DECISIONS.md`, move it to "Answered" with the
decision ID, and log it.

## Open

| ID | Question | Blocks | Raised |
|---|---|---|---|
| Q-43 | Should Dolly Vertigoff open straight from the Lock Screen, Control Center and the Action button, like Apple's Camera app? It needs a second small program inside the app (a "capture extension"). While it is opened from the Lock Screen it can record, but it cannot show past takes or Settings until the phone is unlocked. Recommendation: not now; add it after the gallery and the core are checked on your phone, because it doubles the places a bug can hide. | Stage 6.2 | 2026-12-03 |
| Q-44 | Should "smart assist" (the app follows the subject and corrects the zoom by itself during the take) be built now, or after you have checked normal takes on your phone? The plan agreed it is optional and comes "only after the core works". Recommendation: after your test takes. | Stage 6.5 | 2026-12-03 |
| Q-45 | Automatic stabilization (your default) records with a slightly smaller field of view than the preview shows, by Apple's own description. In one test take, is the recorded video framed tighter than what you saw on the screen while recording? If yes: (a) keep Automatic and accept it; (b) make the default Standard, which crops less; or (c) default to Off, so the recording matches the preview exactly. Recommendation: check one take first; if it bothers you, (b). | Stabilization default (D-121) | 2026-12-03 |
| Q-49 | The repository is public: should the Pip and Toffee art and videos, the App Store screenshots and the old intro videos stay in it, carry a notice that they are not under the code's license, or move out (a private repository or your own storage)? Screenshots 1–2 also show the Pooh plush. | What stays public | 2026-12-05 |

---

## Answered

| ID | Answer (owner, 2026-12-02) | Decision |
|---|---|---|
| Q-01 | "All of it", so professionals have artistic freedom | D-021 |
| Q-02 | 1–20 seconds | D-022 |
| Q-03 | No user input. LiDAR measures the distance, shown at the bottom above the capture button, in the phone's region units | D-023 |
| Q-04 | Ask: change lens (optical, ~1 s hiccup) or stay (lower quality), plus a control | D-024 |
| Q-05 | Record audio | D-025 |
| Q-06 / Q-07 | iPhone and iPad, iOS 18 (now iOS 26, D-140) | D-026 |
| Q-08 | Bundle ID confirmed. Team from the Mac's signing certificate | D-027 |
| Q-09 | Language changeable in the app's Settings (withdrawn: English only, D-128) | D-028 |
| Q-09b | Preselect **English** | D-045 |
| Q-10 | Auto-save to Photos. Settings toggle for opening the preview | D-029, D-030 |
| Q-10b | Gallery of **past takes** | D-044 |
| Q-11 | Controls fixed in portrait, icons rotate | D-031 |
| Q-12 | Countdown 3-2-1. Pacing cues, sound and visual | D-032, D-033 |
| Q-14 | Smart assist: "ok", for later | D-046 |
| Q-15 | GitHub Pages on the owner's GitHub, or a similar free host | D-047 |
| Q-16 | The owner translates Mongolian at the end with Google Gemini (withdrawn, D-128) | D-048 |
| Q-17 | Whatever the system offers, listed (MOV is the only container the system writes) | D-034 |
| Q-18 | Stepper, 0.5 s steps, default 3 s | D-035 |
| Q-19 | Semi-transparent draining progress bars on both sides while recording, all devices; no relative guidance; distance only measured before the take | D-036 |
| Q-20 | Remember the answer. Default: automatic lens switch | D-037 |
| Q-21 | Yes: sound only in the countdown, plus a toggle (off) for sound during recording | D-038 |
| Q-22 | Yes: Off / 3 / 5 / 10 s | D-039 |
| Q-23 | Preview opens automatically: **on** | D-040 |
| Q-24 | Rearrange in iPad windows if possible; if not, leave it | D-041 |
| Q-25 | OK: distance before the take only | D-036 |
| Q-26 | Yes: manual controls in a retractable panel opened by a six-grid button, like the iOS 27 Camera app | D-042 |
| Q-27 | Preview is view-only; all other actions in Photos | D-043 |
| Q-13 | No flashlight with the selfie camera | D-049 |
| Q-28 | Remove the speed calculation | D-050 |
| Q-29 | A: Photos access | D-051 |
| Q-30 | Six squares icon | D-052 |
| Q-31 | Like Apple's Camera app | D-053 |
| Q-09c | Yes: "English" / "Монгол" | D-054 |
| Q-32 | Just view | D-055 |
| Q-33 | 1: no recording without Photos access; explain, with a button to Settings | D-056 |
| Q-34 | Set both ends (Start and End markers) | D-066 |
| Q-35 | Shot bar on the camera screen | D-067 |
| Q-39 | Hide Motion JPEG | D-084 |
| Q-40 | Object Outline by default, with more visible lines | D-085 |
| Q-41 | Yes: 720p, 1080p, 4K | D-079 |
| Q-36 | Record without sound, with a warning at the bottom of the screen | D-071, D-096 |
| Q-37 | Yes | D-070 |
| Q-38 | Yes | D-066 |
| Q-42 | "do it" after the recommendation: the selfie camera stops at the same zoom as the back camera (6× on the 17e) | D-109 |
| Q-46 | Exposure ruler, 1/3 stop per tick (2026-12-04): "exposure is good now" | D-154 |
| Q-47 | Icons instead of words for card options (2026-12-04): "leave as is" | D-154 |
| Q-48 | The wait after stopping (about 2 s: 0.9 s finishing the last frames, 0.3 s saving to Photos, then the preview) (2026-12-04): "Keep as it is" | D-155 |
