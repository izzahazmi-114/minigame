// Records one phone-sized clip per promo scene from the Flutter web build.
//
// Serve the build first:  (cd build/web && python3 -m http.server 8765)
// Then:                   node record.mjs [clipName ...]
//
// Flutter draws on a canvas, so every tap is a screen coordinate on a
// 393x852 viewport (taken from screenshots). A visible Chromium window is
// used because headless Chromium draws Flutter too slowly to look smooth.
// Frames come from Chrome's screencast at 2x (786x1704) with timestamps.
// Each scene marks the moments it wants kept; those frames are joined into
// promo/assets/clips/<name>.mp4 (786x1704, 30 fps, H.264, no audio).

import { chromium } from 'playwright';
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const clipsDir = join(here, '..', 'assets', 'clips');
const framesDir = join(here, 'frames');
const localBin = (name) => join(here, 'bin', name);
const ffmpeg = process.env.FFMPEG ?? (existsSync(localBin('ffmpeg')) ? localBin('ffmpeg') : 'ffmpeg');
const ffprobe = process.env.FFPROBE ?? (existsSync(localBin('ffprobe')) ? localBin('ffprobe') : 'ffprobe');
const url = process.env.APP_URL ?? 'http://localhost:8765/';

const VIEW = { width: 393, height: 852 };
const SIZE = { width: 786, height: 1704 };

// The shortest each clip may be: its slot in index.html (data-media-start +
// data-duration) plus 0.2s spare. Change these together with index.html.
const MIN_SECONDS = { home: 3.8, games: 8.8, mystery: 7.2, cooking: 7.2, together: 6.8 };

// Home tab buttons (y = 176).
const TAB = { games: 60, mystery: 151, cooking: 241, friends: 331 };

/** Helpers bound to one page; `at()` returns the time in epoch seconds,
 *  the same clock as the screencast frame timestamps. */
function actions(page) {
  const wait = (ms) => page.waitForTimeout(ms);
  const at = () => Date.now() / 1000;
  const glide = async (x, y, steps = 18) => page.mouse.move(x, y, { steps });
  const tap = async (x, y) => {
    await glide(x, y);
    await page.mouse.click(x, y);
  };
  const scroll = async (dy, ms = 1600) => {
    await page.mouse.move(196, 560);
    const n = 24;
    for (let i = 0; i < n; i++) {
      await page.mouse.wheel(0, dy / n);
      await wait(ms / n);
    }
  };
  const drag = async (x1, y1, x2, y2) => {
    await page.mouse.move(x1, y1);
    await page.mouse.down();
    await page.mouse.move(x2, y2, { steps: 25 });
    await page.mouse.up();
  };
  return { wait, at, tap, glide, scroll, drag };
}

// Each scene returns the [start, end] segments (epoch seconds) to keep.
// The home clip runs about 4s and the others about 7s, so each fills its
// slot in the composition (3s and 6s) with room for the crossfades.
const scenes = {
  async home({ wait, at, scroll }) {
    const s = at();
    await wait(1200);
    await scroll(260, 1800);
    await wait(1000);
    return [[s, at()]];
  },

  async games({ wait, at, tap, scroll }) {
    const s1 = at();
    await scroll(320, 1300); // a peek down the grid and back
    await scroll(-320, 1000);
    await wait(300);
    const e1 = at();
    await tap(289, 358); // Fruit Merge Garden
    await wait(900);
    const s2 = at(); // the game's intro card
    await wait(900);
    await tap(196, 586); // Tap to play
    await wait(500);
    for (const x of [150, 250, 190]) {
      await tap(x, 230); // drop a fruit where you tap along the top
      await wait(650);
    }
    await wait(600);
    return [[s1, e1], [s2, at()]];
  },

  async mystery({ wait, at, tap }) {
    const s1 = at();
    await tap(TAB.mystery, 176);
    await wait(1600);
    await tap(250, 320); // Case 01: The Frangipani House
    await wait(1300);
    await tap(196, 478); // Start case
    await wait(600);
    const e1 = at();
    await wait(4800); // the chapter title fades into the first room (cut out)
    const s2 = at();
    await wait(3100); // the storm scene and its first line
    return [[s1, e1], [s2, at()]];
  },

  async cooking({ wait, at, tap, drag }) {
    const s1 = at();
    await tap(TAB.cooking, 176);
    await wait(1500);
    await tap(158, 497); // Start: Milo Ais
    await wait(1100);
    const e1 = at();
    for (let i = 0; i < 5; i++) {
      await tap(196, 760); // step through Nenek's story (cut out)
      await wait(700);
    }
    await wait(500);
    const s2 = at(); // Nenek's step card
    await wait(800);
    await tap(196, 543); // Let's cook!
    await wait(1000);
    for (let i = 0; i < 2; i++) {
      await drag(93, 520, 294, 470); // scoop Milo into the glass
      await wait(500);
    }
    await wait(500);
    return [[s1, e1], [s2, at()]];
  },

  async together({ wait, at, tap, scroll }) {
    const s1 = at();
    await tap(TAB.friends, 176);
    await wait(1500);
    await tap(103, 397); // Werewolf
    const e1 = at(); // setup screen is cut: its emoji title needs a font that loads late
    await wait(1200);
    await tap(208, 136); // Suggested roles
    await wait(2500); // role card pictures finish loading (cut out)
    const s2 = at();
    await wait(600);
    await scroll(500, 2400);
    await wait(1500);
    return [[s1, e1], [s2, at()]];
  },
};

async function record(name) {
  const browser = await chromium.launch({ headless: false, args: ['--window-size=420,960'] });
  const context = await browser.newContext({ viewport: VIEW, deviceScaleFactor: 2 });
  const page = await context.newPage();
  await page.goto(url);
  await page.waitForTimeout(8000); // Flutter boots and draws the home screen

  const dir = join(framesDir, name);
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(dir, { recursive: true });
  const frames = []; // { file, t }
  const cdp = await context.newCDPSession(page);
  cdp.on('Page.screencastFrame', ({ data, metadata, sessionId }) => {
    const file = join(dir, `${String(frames.length).padStart(5, '0')}.jpg`);
    writeFileSync(file, Buffer.from(data, 'base64'));
    frames.push({ file, t: metadata.timestamp });
    cdp.send('Page.screencastFrameAck', { sessionId }).catch(() => {});
  });
  await cdp.send('Page.startScreencast', {
    format: 'jpeg', quality: 95, maxWidth: SIZE.width, maxHeight: SIZE.height, everyNthFrame: 1,
  });
  await page.mouse.move(196, 120); // wakes the screencast with a first frame
  await page.waitForTimeout(500);

  const segments = await scenes[name](actions(page));
  await page.waitForTimeout(300);
  await cdp.send('Page.stopScreencast');
  await browser.close();

  cut(frames, segments, dir, join(clipsDir, `${name}.mp4`));
  rmSync(dir, { recursive: true, force: true });
  const secs = segments.reduce((sum, [s, e]) => sum + e - s, 0);
  console.log(name, `${frames.length} frames, ${secs.toFixed(2)}s kept`);
}

/**
 * Joins the frames that fall inside each [start, end] segment into one clip.
 * The screencast only sends a frame when the screen changes, so each frame
 * is held until the next one (or the segment end).
 */
function cut(frames, segments, dir, out) {
  const lines = [];
  for (const [start, end] of segments) {
    // The frame on screen at `start` is the last one at or before it.
    let first = frames.findLastIndex((f) => f.t <= start);
    if (first < 0) first = 0;
    for (let i = first; i < frames.length && frames[i].t < end; i++) {
      const from = Math.max(frames[i].t, start);
      const to = Math.min(frames[i + 1]?.t ?? end, end);
      if (to <= from) continue;
      lines.push(`file '${frames[i].file}'`, `duration ${(to - from).toFixed(4)}`);
    }
  }
  lines.push(lines.at(-2)); // concat demuxer needs the last file repeated
  const list = join(dir, 'list.txt');
  writeFileSync(list, lines.join('\n') + '\n');
  execFileSync(ffmpeg, [
    '-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', list,
    '-vf', `scale=${SIZE.width}:${SIZE.height},fps=30`,
    '-c:v', 'libx264', '-crf', '16', '-preset', 'slow', '-pix_fmt', 'yuv420p', '-an', out,
  ]);
}

/** Length of a clip in seconds, read with ffprobe. */
function duration(file) {
  const out = execFileSync(ffprobe, ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', file]);
  return Number(String(out).trim());
}

/** Fails if any clip is missing or shorter than its slot needs. */
function checkClips(names) {
  const short = names.filter((n) => {
    const file = join(clipsDir, `${n}.mp4`);
    const secs = existsSync(file) ? duration(file) : 0;
    const ok = secs >= MIN_SECONDS[n];
    console.log(`${ok ? 'ok   ' : 'SHORT'} ${n}: ${secs.toFixed(2)}s (needs ${MIN_SECONDS[n]}s)`);
    return !ok;
  });
  if (short.length) {
    console.error(`Too short: ${short.join(', ')}. Lengthen the scene's final wait and record again.`);
    process.exit(1);
  }
}

const args = process.argv.slice(2);
const checkOnly = args[0] === '--check';
const wanted = (checkOnly ? args.slice(1) : args);
const names = wanted.length ? wanted : Object.keys(scenes);
const unknown = names.filter((n) => !scenes[n]);
if (unknown.length) {
  console.error(`Unknown clip: ${unknown.join(', ')}. Clips: ${Object.keys(scenes).join(', ')}`);
  process.exit(1);
}
execFileSync(ffmpeg, ['-version']); // fail fast if FFmpeg is missing, before any recording

if (!checkOnly) {
  mkdirSync(clipsDir, { recursive: true });
  try {
    for (const name of names) await record(name);
  } finally {
    rmSync(framesDir, { recursive: true, force: true });
  }
}
checkClips(names);
