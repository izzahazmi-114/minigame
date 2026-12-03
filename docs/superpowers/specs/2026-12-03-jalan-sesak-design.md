# Jalan Sesak — design

A sliding-block traffic puzzle for the Games tab.

## Why

The user enjoys Potion Sort but wants a puzzle that properly challenges their
mind: planning many moves ahead, not just tidying. The app has no
sliding-block or move-planning puzzle yet.

## Goals

- A new solo puzzle: free your car from a jammed car park by sliding the other
  vehicles out of the way.
- Hard levels need real lookahead (15+ moves in the right order).
- Endless levels that get harder, like Potion Sort.
- Every level is guaranteed solvable, and the game knows the fewest moves.

## Non-goals

- No hand-designed level packs, no level editor.
- No timer or lives: the challenge is thinking, not speed.
- No online features.

## Anti-goals

- A level that cannot be solved, or a "fewest moves" number that is wrong.
- The app freezing while it makes a level.
- Fiddly controls that make you fail on dragging, not on thinking.

## Approaches considered

- **A. Traffic jam escape (picked by the user).** Endless generated levels,
  solver gives the exact fewest moves, star rating rewards replaying.
- B. Crate pushing. Very brainy, but good levels must be hand-made, so a fixed
  set only.
- C. Potion Sort hard mode (hidden layers, one empty bottle). Cheapest, but
  feels like the same game.

## The game

- **Board:** 6×6 grid seen from above, a car park. The exit is a gap in the
  right wall on the third row.
- **Your car:** red, 2 cells long, lying across the exit row. Win when it can
  slide out through the exit.
- **Other vehicles:** cars (2 cells) and lorries (3 cells), each either
  horizontal or vertical. A vehicle only slides along its own direction and
  can't pass through others or walls.
- **Controls:** drag a vehicle along its line; it follows the finger, stops at
  blockers and snaps to the nearest cell on release. One drag = one move,
  however far it slides. Dropping it back where it started is not a move.
- **Buttons:** Undo, Restart level, Hint.
- **Hint:** briefly highlights the next vehicle to move and which way, from
  the solver. *(My call.)* Using a hint caps that level at 1 star.
- **Stars:** fewest moves = ⭐⭐⭐, up to 3 extra = ⭐⭐, more = ⭐.
- **Status pill:** `Level 4 · Moves 3 · Target 7`.
- **Level done:** your car drives out through the exit, a burst plays, the
  stars show, then the next level starts (same pacing as Potion Sort).
- **Score:** `10 × level + 10 × stars` per level; best score saved under
  `jalan_sesak`. A run starts at level 1, like Potion Sort. *(My call.)*

## Difficulty

The level number sets the fewest-moves target band *(my call; the builder
tunes the numbers)*:

| Levels | Fewest moves |
|--------|--------------|
| 1–3    | 3–6          |
| 4–8    | 7–11         |
| 9–15   | 12–17        |
| 16+    | 18+          |

More vehicles and lorries as levels rise.

## Making levels

- Logic lives in a pure Dart file with no drawing code (like
  `potion_logic.dart`), so it is easy to test.
- Generate: place vehicles at random, solve with breadth-first search
  (one state = all vehicle positions; one step = slide one vehicle any
  distance), keep the board if its fewest moves land in the band.
- Hard boards are rare by chance, so the generator runs off the main thread
  (`compute` / isolate) and has a time budget; when the budget runs out it
  uses the hardest board it found. While waiting, the board area shows a short
  "Parking cars…" message.
- The solver also powers Hint (solve from the current position).

## Look

Top-down car park: dark asphalt, painted bay lines, a striped boom gate at the
exit. Cars as rounded rectangles with windscreens; lorries longer with a cargo
box. Bright, distinct colours; your car red. Follows the existing
Flame + `MiniGame` pattern and the Games tab `_Entry` list.

## Tests

- Moves: blocked by walls and vehicles, slides the full allowed distance.
- Solved detection and undo.
- Solver returns the known fewest moves on a few hand-made boards.
- Generator returns solvable boards whose fewest moves fall in the band.
- The game appears on the Games tab and opens.

## Left to the builder

Exact colours and sizes, tuning the difficulty bands and time budget, sounds
(reuse existing `Sfx`), and how the hint highlight looks.
