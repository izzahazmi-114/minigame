# App Promo Video Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A calm, 30-second vertical MP4 ad showing each of the app's four home tabs in a phone frame, with on-screen captions and soft sound effects.

**Architecture:** A Playwright script drives the Flutter web build at phone size and records one clip per scene. A HyperFrames project in `promo/` places those clips inside a CSS phone frame on a pastel background, animates captions with GSAP, places sound effects from `assets/audio`, and renders the MP4 with FFmpeg.

**Tech Stack:** HyperFrames 0.10.29 (pinned), GSAP 3.15 (template default), Playwright (Chromium), FFmpeg, Flutter web build.

**Spec:** `docs/superpowers/specs/2026-12-10-app-promo-video-design.md`

## Global Constraints

- Output: 1080×1920, H.264 MP4 with an audio track, duration 30–32s.
- No music, no voiceover. Sound effects only, from `assets/audio/*.wav`, kept soft (`data-volume` ≤ 0.5).
- Calm motion: fades and eased slides of 0.6–1.0s, no hard cuts, no shake or flash.
- Captions, verbatim:
  - 0–3s: `96 mini games. One app.`
  - 3–9s: `Arcade, puzzles & kampung classics` (small label `Games`)
  - 9–15s: `Solve cosy mystery cases` (label `Mystery Stories`)
  - 15–21s: `Cook with Nenek` (label `Cooking Stories`)
  - 21–27s: `Party games on one phone` (label `Play Together`)
  - 27–31s: `Play free in your browser` + `izzahazmi-114.github.io/minigame`
- Ending shows `assets/icon/icon_rounded.png` and the name `Mini Games`.
- Phone frame is drawn in CSS; no third-party device images.
- Recorded clips and rendered video are gitignored (`promo/assets/clips/`, `promo/out/`, `promo/node_modules/`).
- Nothing under `lib/` changes.
- HyperFrames commands run as `npx --yes hyperframes@0.10.29 …` from `promo/`.

## Review Focus

- A clip shorter than its scene leaves a frozen or black phone screen: each clip must be at least 6.5s (Task 2 check).
- First frames of a recording show Flutter's loading screen or a blank canvas: the script waits for the home screen before capturing and trims the start (Task 2 check by snapshot).
- A tap at the wrong coordinates lands on the wrong tab: each clip is checked by looking at a frame from its middle (Task 2).
- A caption wraps to three lines or runs off the 1080px canvas: `hyperframes check` layout pass plus snapshots at every scene (Task 3).
- Sound effects louder than intended or clipping: `hyperframes audio` peak below −1 dBTP on the render (Task 4).

---

### Task 1: Scaffold the HyperFrames project

**Files:**
- Create: `promo/` (via `hyperframes init`), `promo/.gitignore`
- Create: `promo/assets/sfx/` (copies of `whoosh.wav`, `tap.wav`, `click.wav`, `pop.wav`, `flip.wav`, `sizzle.wav`, `ding.wav` from `assets/audio/`)
- Create: `promo/assets/icon.png` (copy of `assets/icon/icon_rounded.png`)

**Interfaces:**
- Produces: project root `promo/` with `index.html` (composition id `main`, 1080×1920) and the asset paths above, used by Task 3.

- [ ] **Step 1:** Confirm tools: `ffmpeg -version` and `npx --yes hyperframes@0.10.29 doctor`. Expected: FFmpeg found, Node ≥ 22.19, Chrome available.
- [ ] **Step 2:** From the repo root run `HYPERFRAMES_SKIP_SKILLS=1 npx --yes hyperframes@0.10.29 init promo --example=blank --resolution=portrait --non-interactive --skip-skills`.
- [ ] **Step 3:** Write `promo/.gitignore` with `node_modules/`, `out/`, `assets/clips/`, `*.mp4`, `*.webm`. Copy the sound effects and icon listed above.
- [ ] **Step 4:** Run `cd promo && npx --yes hyperframes@0.10.29 check`. Expected: 0 errors.
- [ ] **Step 5:** Commit: `git add promo && git commit -m "Scaffold the promo video project"`.

### Task 2: Record the app clips

**Files:**
- Create: `promo/record/package.json` (dependency `playwright`), `promo/record/record.mjs`
- Output (gitignored): `promo/assets/clips/{home,games,mystery,cooking,together}.mp4`

**Interfaces:**
- Consumes: Flutter web build at `build/web` (built with `flutter build web --release`, default base href `/`).
- Produces: five H.264 MP4 clips, 786×1704 (393×852 viewport recorded at 2×), each ≥ 6.5s, no audio, starting on a fully drawn screen.

Scene content to record:
| Clip | What happens |
|------|--------------|
| `home` | Home screen on Games tab, still or slow scroll |
| `games` | Scroll the Games grid briefly, open Fruit Merge, tap Play, drop a few fruits |
| `mystery` | Switch to Mystery Stories tab, open the first case, show its opening scene |
| `cooking` | Switch to Cooking Stories tab, open chapter 1 (Milo), do the first cooking step |
| `together` | Switch to Play Together tab, open Werewolf setup or Imposter Word and show role cards |

- [ ] **Step 1:** Run `flutter build web --release`, then serve it: `npx --yes http-server build/web -p 8765 -s` (background).
- [ ] **Step 2:** Implement `record.mjs`: for each clip, launch Chromium with a new context `{ viewport: {width: 393, height: 852}, deviceScaleFactor: 2, recordVideo: { dir, size: {width: 786, height: 1704} } }`, open `http://localhost:8765/`, wait until the home screen is drawn (poll screenshots until the page isn't the loading screen, or a fixed 6s wait if that proves reliable), then perform the scene's taps with `page.mouse.click(x, y)` at coordinates found from a screenshot (Flutter draws on a canvas, so text selectors don't work), with ~0.6–1s pauses so movement looks calm. Record the time the scene starts; after closing the context, convert with `ffmpeg -ss <sceneStart> -i in.webm -t 7 -c:v libx264 -crf 16 -pix_fmt yuv420p -an out.mp4`.
- [ ] **Step 3:** Run `cd promo/record && npm install && npx playwright install chromium && node record.mjs`.
- [ ] **Step 4:** Check each clip: `ffprobe -v error -show_entries stream=width,height:format=duration -of csv=p=0 promo/assets/clips/<name>.mp4`. Expected: `786,1704` and duration ≥ 6.5.
- [ ] **Step 5:** Look at a middle frame of each: `ffmpeg -ss 3 -i promo/assets/clips/<name>.mp4 -frames:v 1 /tmp/<name>.png`, then view it. Expected: the right tab or game, no loading screen, no blank canvas. Re-tune coordinates if not.
- [ ] **Step 6:** Commit the script only: `git add promo/record/package.json promo/record/record.mjs && git commit -m "Record app clips for the promo video"`.

### Task 3: Build the composition

**Files:**
- Modify: `promo/index.html`

**Interfaces:**
- Consumes: clips from Task 2, `assets/sfx/*`, `assets/icon.png` from Task 1.
- Produces: composition `main`, `data-duration="31"`.

Layout and timing (values the builder must keep):
- Background: soft pastel gradient taken from the app's theme colours, slowly drifting (seek-safe GSAP tween over the whole 31s).
- Phone: body ~820×1720 with 64px radius, dark bezel, notch, drop shadow; screen ~786×1704 inside; centred, slightly below the middle to leave room for the caption above. Enters 0–1s by fading and rising 80px; leaves 27–28s by easing down and fading.
- Caption: above the phone, max two lines, about 64px semi-bold, dark ink. The small tab label sits under the phone, about 34px. Each caption fades and rises 24px in over 0.7s at the scene start and fades out over 0.5s before the next.
- Clips: one `<video muted>` per scene inside the phone screen, at the scene's start time; neighbouring clips crossfade over 0.6s.
- Ending (27–31s): icon (~260px) scales from 0.9 to 1 with a fade, then `Mini Games`, then `Play free in your browser` and the URL.
- Sound (`<audio>` elements with `data-start`): whoosh 0.2s; tap at each tab change (3, 9, 15, 21s) plus one or two taps that match visible taps in the clips; pop during Fruit Merge; flip in Play Together; sizzle at low volume in Cooking; ding at 28s. All `data-volume` ≤ 0.5.

- [ ] **Step 1:** Write `promo/index.html` to the layout and timing above, captions verbatim from Global Constraints.
- [ ] **Step 2:** Run `npx --yes hyperframes@0.10.29 check`. Expected: 0 errors, no layout or contrast warnings left unreviewed.
- [ ] **Step 3:** Run `npx --yes hyperframes@0.10.29 snapshot --at 1.5,6,12,18,24,29.5` and look at every frame. Expected: correct caption per scene on at most two lines, phone fully inside the canvas, clip visible in the screen, ending readable.
- [ ] **Step 4:** Commit: `git add promo/index.html && git commit -m "Compose the promo video: phone frame, captions and sound"`.

### Task 4: Render and document

**Files:**
- Create: `promo/README.md`
- Output (gitignored): `promo/out/minigame-ad.mp4`

- [ ] **Step 1:** Render: `cd promo && npx --yes hyperframes@0.10.29 render -o out/minigame-ad.mp4`.
- [ ] **Step 2:** Verify: `ffprobe -v error -show_entries stream=codec_type,width,height:format=duration -of csv=p=0 out/minigame-ad.mp4`. Expected: video stream 1080,1920, an audio stream, duration 30–32.
- [ ] **Step 3:** Check loudness: `npx --yes hyperframes@0.10.29 audio out/minigame-ad.mp4`. Expected: true peak below −1 dBTP. Lower `data-volume` and re-render if not.
- [ ] **Step 4:** Write `promo/README.md`: how to rebuild the web app, record clips (`promo/record`), preview, check and render; where captions and timings live in `index.html`.
- [ ] **Step 5:** Commit: `git add promo/README.md && git commit -m "Add the promo video README"`.
