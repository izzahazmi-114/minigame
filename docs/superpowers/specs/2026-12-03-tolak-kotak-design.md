# Tolak Kotak — design

A crate-pushing puzzle for the Games tab. *Tolak kotak* is Malay for "push
the box".

## Why

After Jalan Sesak, the user wants another puzzle that challenges their mind.
Crate pushing is the deepest-thinking of the ideas offered: you can push but
never pull, so careless pushes trap crates and you must plan ahead.

## Goals

- Walk a porter around a storeroom and push every crate onto a marked spot.
- Endless generated levels that get bigger and harder (user picked option A).
- Every level is guaranteed solvable, and the game knows the fewest pushes.
- Same feel as Jalan Sesak: undo, restart, hint, stars for doing it in the
  fewest pushes.

## Non-goals

- No hand-designed level packs, no level editor.
- No timer or lives.

## Anti-goals

- An unsolvable level, or a wrong "fewest pushes" number.
- The screen freezing while a level is made (lesson from Jalan Sesak's web
  review).
- Fiddly movement: walking somewhere should never feel like a chore.

## Approaches considered

- **A. Endless generated levels (picked).** Start from a finished room and
  work backwards, so every level can be solved; the solver gives the exact
  fewest pushes. Never runs out; some levels feel random rather than clever.
- B. About 30 hand-designed levels. More "aha" moments, but they run out.
- C. Both. Best of each, about twice the work.

## The game

- **Room:** a grid with walls, floor, goal spots, crates and the porter.
  Crates on a goal spot glow.
- **Rules:** the porter steps up, down, left or right onto empty floor or a
  goal. Stepping into a crate pushes it one square if the square beyond is
  free. Can't push two crates at once; can't pull.
- **Win:** every crate on a goal spot.
- **Controls:** swipe or arrow keys/WASD to take one step (or push). Tap a
  floor square to walk there by the shortest path; walking never pushes.
  *(My call: tap-to-walk keeps it about thinking, not walking.)* Only the
  first finger counts.
- **Buttons:** Undo (takes back one push, along with the walking before it),
  Restart, Hint. *(My call: undo by push, not by step, so undo is quick.)*
- **Hint:** highlights the next crate to push and an arrow for the direction,
  from the solver. Using it caps that level at 1 star.
- **Stuck warning:** when a crate not on a goal is pushed into a corner, a
  small "Stuck! Undo?" note appears. *(My call.)*
- **Stars:** fewest pushes = ⭐⭐⭐, up to 3 extra = ⭐⭐, more = ⭐.
- **Status pill:** `Level 3 · Pushes 4 · Target 6`.
- **Level done:** crates sparkle, stars show, next level starts.
- **Score:** `10 × level + 10 × stars` per level; best score saved under
  `tolak_kotak` every time it grows. A run starts at level 1.

## Difficulty

*(My call; the builder tunes the numbers.)*

| Levels | Room (inside walls) | Crates | Fewest pushes |
|--------|---------------------|--------|---------------|
| 1–3    | 6×6                 | 2      | 4–8           |
| 4–8    | 7×7                 | 2–3    | 9–15          |
| 9–15   | 8×8                 | 3      | 16–25         |
| 16+    | 9×9                 | 3–4    | 26+           |

Rooms get a few random inner walls so they aren't plain boxes.

## Making levels

- Logic lives in a pure Dart file with no drawing code, like Jalan Sesak's
  `jam_logic.dart`.
- One position = where the crates are plus which area the porter can reach.
- Start from every finished position (crates on all goals, porter in each
  reachable area) and search backwards with *pulls*. That gives the exact
  fewest pushes from every position that can be solved. Pick a position in
  the band, or the hardest one found.
- Runs off the main thread (`compute`); the next level is made while the
  current one is played; a short budget on the web. Reuse Jalan Sesak's
  loading, look-ahead, stale-result and failed-load handling.
- The solver also powers Hint.

## Look

Top-down kampung storeroom: plank floor, brick walls, wooden crates, goal
spots drawn as painted circles. Porter in a simple round-head style.
Follows the existing Flame + `MiniGame` pattern and the Games tab `_Entry`
list, placed after Jalan Sesak.

## Tests

- Rules: walking, pushing, blocked pushes (wall, two crates), win check,
  undo by push, restart.
- Tap-to-walk finds the shortest path and never pushes.
- Solver gives the known fewest pushes on small hand-made rooms; returns
  nothing for an unsolvable one.
- Generator: rooms are closed by walls, crates = goals, solvable, fewest
  pushes in the band, not already solved.
- Game: status pill, stars, best score saved, hint caps stars, buttons
  ignored while busy, stale level dropped, second finger ignored.
- The game appears on the Games tab.

## Left to the builder

Exact colours and art, the difficulty numbers and time budgets, inner-wall
layout rules, sounds (reuse existing `Sfx`).
