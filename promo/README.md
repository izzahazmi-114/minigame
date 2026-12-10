# Promo video

A calm, 31-second vertical ad (1080×1920) for the Mini Games app. It shows
each home tab in a phone frame with one caption, plus soft sound effects
(copied from the app's `assets/audio` into `promo/assets/sfx`). Made with [HyperFrames](https://hyperframes.heygen.com).

The rendered video goes to `promo/out/minigame-ad.mp4`. Recorded clips and
renders are not committed; follow the steps below to make them again.

## Make the video

You need Node 22.19 or newer, Flutter and FFmpeg.

```bash
# 1. Build and serve the web app
flutter build web --release
(cd build/web && python3 -m http.server 8765)      # leave running

# 2. Record the app clips into promo/assets/clips/
cd promo/record
npm install
npx playwright install chromium
node record.mjs                 # or one clip: node record.mjs games
node record.mjs --check         # only check the clips are long enough

# 3. Check, look at frames, render
cd ..
npx --yes hyperframes@0.10.29 check
npx --yes hyperframes@0.10.29 snapshot --at 1.5,6,12,18,24,29.5
npx --yes hyperframes@0.10.29 render -o out/minigame-ad.mp4
```

A Chromium window opens while recording: headless Chromium draws the Flutter
app too slowly to look smooth.

Recording fails if a clip comes out shorter than its slot in `index.html`
(`MIN_SECONDS` in `record.mjs`). Lengthen that scene's final wait and record
it again. If you change a slot in `index.html`, change `MIN_SECONDS` too.

**FFmpeg without Homebrew:** `promo/record` installs `ffmpeg-static` and
`ffprobe-static`. Link them into `promo/record/bin/` (the recorder uses them
there, otherwise `ffmpeg` on `PATH`) and point HyperFrames at them (it ignores
FFmpeg folders inside the project on `PATH`):

```bash
cd promo/record && mkdir -p bin
ln -sf "$(node -p "require('ffmpeg-static')")" bin/ffmpeg
ln -sf "$(node -p "require('ffprobe-static').path")" bin/ffprobe
cd .. && export HYPERFRAMES_FFMPEG_PATH=$PWD/record/bin/ffmpeg HYPERFRAMES_FFPROBE_PATH=$PWD/record/bin/ffprobe
```

## Where things live

| What | Where |
|------|-------|
| Captions, tab labels, ending text | `index.html`, the `cap-*` and `end` blocks |
| When each scene starts | `data-start` on each `<video>` and caption (scenes at 0, 3, 9, 15, 21s; ending 27.3s) |
| Fades and motion | the GSAP timeline in the `<script>` at the bottom of `index.html` |
| Sound effects and volume | the `<audio id="sfx-…">` elements (`data-start`, `data-volume`) |
| Colours, phone size | CSS variables at the top of `index.html` |
| What each clip records, and its tap positions | `scenes` in `record/record.mjs` |
| Shortest each clip may be | `MIN_SECONDS` in `record/record.mjs` |

Tap positions are screen coordinates on a 393×852 viewport, because Flutter
draws on a canvas. If the app's layout changes, find new positions with
`node record/shot.mjs out/shot.png '[["wait",7000],["click",151,176],["wait",1500]]'`
and look at the screenshot.
