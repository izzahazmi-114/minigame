# App promo video: design

## Intent

A short, calm, professional-looking ad for the Mini Games app. It shows people
what is inside by giving each of the four home tabs a brief moment, with real
footage of the app in a phone frame and one line of on-screen text that says
what you play there. It ends by pointing people to the free web version.

## Goals

- One vertical MP4, 1080×1920, about 30 seconds, ready for Reels / TikTok / Shorts.
- Real app footage (recorded from the web build), not mock-ups.
- Each tab gets one short moment and one short caption:
  1. **Games**: arcade, puzzle, board and kampung games.
  2. **Mystery Stories**: solve spooky detective cases.
  3. **Cooking Stories**: cook with Nenek.
  4. **Play Together**: party games on one phone.
- Calm mood: soft pacing, gentle fades and slides, no shouting text.
- Sound: only quiet sound effects (taps, soft whooshes, a gentle chime at the
  end). No music, no voiceover.

## Non-goals

- No voiceover or subtitles (Whisper is installed but not used here).
- Not a tour of every game; each tab gets a few seconds only.
- No 16:9 version in this round (can be added later from the same project).

## Anti-goals

- Fast, loud, hype-style cutting: it should feel calm.
- Looking like a slideshow of still screenshots.
- Footage or text that misrepresents the app (only show what is really there).
- Shipping anything that changes the app itself.

## Constraints

- Tools: HyperFrames (HTML compositions rendered to MP4) and FFmpeg. Node 22.23
  is installed, which meets HyperFrames' Node >= 22.19 requirement.
- Footage source: the Flutter web build (`flutter build web`), served locally
  and driven by an automated browser (Playwright), recorded at phone size.
- Sound effects come from the app's own `assets/audio/*.wav` (it is the user's
  own audio), e.g. `tap.wav`, `click.wav`, `whoosh.wav`, `pop.wav`, `ding.wav`,
  `star.wav`. Kept quiet under the visuals.
- The app's icon (`assets/icon/icon_rounded.png`) is used for the ending.

## Approaches

- **A. HyperFrames + real recorded gameplay (chosen).** Record short clips of
  each tab from the web build, then compose phone frame, captions, transitions
  and sound effects in HyperFrames. Looks like a real app ad and is easy to
  tweak later because it's plain HTML/CSS. Costs some setup for recording.
- **B. Remotion + animated screenshots.** Faster, but still images read as a
  slideshow. Not chosen.
- Using both Remotion and HyperFrames was dropped: they do the same job.

The user picked A with HyperFrames.

## Storyboard (about 30s)

| Time | Scene | Caption | Sound |
|------|-------|---------|-------|
| 0–3s | Soft gradient background, phone fades/slides up showing the home screen | "96 mini games. One app." | soft whoosh |
| 3–9s | Games tab: scroll the grid, then a few seconds of one game (e.g. Fruit Merge) | "Arcade, puzzles & kampung classics" | taps, pop |
| 9–15s | Mystery Stories tab: open a case, a scene/clue | "Solve cosy mystery cases" | tap, soft click |
| 15–21s | Cooking Stories tab: a cooking move with Nenek | "Cook with Nenek" | tap, sizzle (low) |
| 21–27s | Play Together tab: Werewolf/Mafia setup or Imposter Word | "Party games on one phone" | card flip |
| 27–31s | Phone eases away, app icon + name | "Play free in your browser" + URL | gentle chime |

Each caption appears below or above the phone with a gentle fade-and-rise. Tab
changes use a soft crossfade inside the phone screen.

## Layout

```
┌──────────────────────┐
│   caption (2 lines)  │
│   ┌──────────────┐   │
│   │              │   │
│   │  app footage │   │  ← phone frame (rounded body, notch), drop shadow
│   │  (9:19.5)    │   │
│   │              │   │
│   └──────────────┘   │
│   small tab label    │
└──────────────────────┘
  calm pastel gradient background
```

## Where it lives

- `promo/` in the repo: the HyperFrames project (`index.html`, styles,
  assets), the recording script, and a README with how to re-record and
  re-render.
- Recorded clips and the rendered MP4 go in `promo/out/` and `promo/clips/`,
  which are gitignored (large, regenerable). Committing the final MP4 is up to
  the user.

## Left to the builder

- Exact clips chosen within each tab, and the scripted taps to get them.
- The phone frame: drawn in CSS (no third-party device mockup images).
- Exact pastel colours (drawn from the app's own theme), fonts, easing.
- Sound effect picks and volumes, as long as they stay soft.
- Whether to record via Playwright's video capture or frame screenshots, as
  long as the result is smooth.
