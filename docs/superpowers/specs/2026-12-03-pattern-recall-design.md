# Pattern Recall — design

A memory game for the Games tab with two modes in one game.

## Why

The user wants a "remember a quick flash" game in two flavours: count the
boxes that flashed, and tap the squares that lit up. One game, two modes
(user agreed).

Approved by the user on 2026-12-03.

## Approaches considered

- **One game, two modes (picked).** One card, shared flash-and-remember
  screen; pick Count or Pattern.
- Two separate games: easier to find, but nearly the same screen twice.
- Twists (rotate, mirror, opposite, colours) were offered; the user asked for
  the plain versions, so no twists for now.

## How it plays

**Choosing a mode:** when the game opens (and after every Play again), two big
buttons: **Count** and **Pattern**. A small "Mode" button during play goes
back to the choice (ends the current run).

**Every round:** "Ready…" for a moment → the flash → it disappears → you
answer. No tapping during the flash. **3 lives**; the run ends when they run
out (the usual game-over panel with Play again).

### Count mode
- Boxes appear scattered over a 6×6 area for a moment, then vanish.
- A number pad (0–9, delete, OK) to type how many there were.
- Right → next round. Wrong → lose a life, the boxes show again with the right
  number, then a new round at the same difficulty.
- The flash starts at **3 seconds** and gets shorter each round (user's
  choice): 0.1 s less per round, never under 1 second.
- Difficulty *(my call)*: round 1 shows 3–5 boxes; each round the count range
  moves up by 1. The count is picked at random within the range, so you
  can't just guess "one more than last time".
- Score: +number of boxes for each right answer.

### Pattern mode
- A grid of squares; some light up for a moment, then go dark.
- Tap the same squares, **in any order**. A right tap turns green.
- A wrong tap → lose a life, the right pattern shows, then a new pattern at
  the same difficulty.
- Difficulty *(my call)*: 3×3 grid with 3 lit; one more lit square each
  round; grid grows to 4×4, 5×5, then 6×6 as the pattern grows (never more
  than half the grid lit). Same flash timing as Count: **3 seconds** at
  first, 0.1 s less per round, never under 1 second.
- Score: +number of lit squares for each pattern finished.

## Scores

- Each mode keeps its own best score (`pattern_recall_count`,
  `pattern_recall_pattern`), saved when a run ends. The Games tab card shows
  the Pattern best *(my call)*.
- No "continue" between visits: runs are short and end with lives, unlike
  Tolak Kotak's levels.

## Look

Same bright Flame style as the other games: rounded squares, a soft glow when
lit, green for right, red for wrong, a hearts row for lives.

## Tests

- Logic (no drawing): round sizes and flash time per round (3 s → 1 s), count picked
  within range, pattern tapping in any order, a wrong tap costs a life, game
  over at 0 lives, repeat difficulty after a miss.
- Game: mode choice, no input during the flash, best score per mode.
- The game appears on the Games tab.

## Left to the builder

The short "Ready…" pause, colours, layout of the number pad, sounds (reuse `Sfx`).
