# Permaisuri — design

A queens logic puzzle for the Games tab. *Permaisuri* is Malay for "queen"
(the king's consort).

## Why

The user wants games that challenge their mind. After the move-planning
puzzles (Jalan Sesak, Tolak Kotak, Robot Pantul) this one is pure
deduction: every square is settled by reasoning, never by guessing.

## Goals

- Place one queen in every row, every column and every colour region, with
  no two queens touching, not even diagonally.
- Every board has exactly one answer and can be solved by logic alone.
- Endless generated levels that need harder reasoning as you go (user
  picked approach A).
- Hint explains *why* a square must be a queen or an ✕, not just where.

## Non-goals

- No hand-designed level packs, no editor.
- No timer, no lives, no multiplayer.
- No auto-✕ (marking squares for you after a queen is placed) — that is
  thinking the game would do for you. *(My call.)*

## Anti-goals

- A board with two answers, or one that needs guessing.
- Difficulty that doesn't grow: level 30 must need harder reasoning than
  level 5.
- Telling the player a queen is wrong just because it isn't in the answer
  (user picked "only show clashes"); that would turn deduction into
  guess-and-check.
- The screen freezing while a level is made.

## Approaches considered

- **A. Endless generated levels rated by a human-style solver (picked).**
  Generate boards with one answer, then solve them with the same named
  reasoning steps a person uses; the hardest step needed sets the level's
  difficulty. Guarantees logic-only boards and real difficulty growth, and
  powers explained hints. The solver is the biggest piece of work.
- B. Generated, checked only for a single answer. Simpler, but difficulty
  is random.
- C. About 30 hand-designed boards. Crafted, but they run out.

## The game

- **Board:** an N×N grid split into N colour regions. Thick borders between
  regions as well as colours, so regions are clear to colour-blind players.
- **Marks:** each square is empty, ✕ (the player's note "no queen here"),
  or a queen (a crown). Tap cycles empty → ✕ → queen → empty. Dragging a
  finger across squares paints ✕ on the empty squares it passes (the first
  square decides: start on an empty square to paint ✕, start on an ✕ to
  clear ✕s). Only the first finger counts. *(My call: drag-to-✕ is the
  standard way this genre stays quick on phones.)*
- **Clashes (user picked):** when two queens share a row, column or region,
  or touch, both turn red. Nothing else is judged: a queen that clashes with
  nothing is never flagged, even if it isn't in the answer.
- **Win:** N queens and no clashes. Because the answer is unique, this is the
  answer. The crowns light up, stars show, next level starts.
- **Buttons:** Undo (one tap or one drag stroke), Restart (clear the board),
  Hint.
- **Hint** (from the human-style solver):
  1. If a mark the player made is wrong (a queen not in the answer, or an ✕
     on an answer square), the hint points at it: "This queen can't be
     right — undo it?" / "There must be a queen under this ✕." The first
     such mark in reading order.
  2. Otherwise it finds the next reasoning step from the player's current
     marks, highlights the squares it settles, and shows one sentence under
     the board, e.g. "The yellow region fits only in row 3, so no other
     square in row 3 can hold a queen." It does not place the marks; the
     player does.
- **Stars:** no hints = ⭐⭐⭐, one hint = ⭐⭐, more = ⭐. *(My call: a
  hint here teaches, so one hint shouldn't cost everything.)* Only a hint
  that gives a reasoning step counts; pointing out a wrong mark is free, and
  so is a hint that finds nothing. Restart does not give hints back.
  *(My calls: a wrong-mark warning is a safety net, not help with the
  logic; free hints after Restart would let you reset the count.)*
- **Hint and queens already placed:** since there is no auto-✕, a hint may
  be just "this queen rules out these squares" — that is a tier 1 step.
- **Reopening the game** resumes the saved level with a fresh board; marks
  on a half-done board are not kept, as in Robot Pantul.
- **Status pill:** `Level 3 · 6×6 · Hints 0`.
- **Score:** `10 × level + 10 × stars` per level; best saved under
  `permaisuri` every time it grows.
- **Progress:** like Tolak Kotak and Robot Pantul, the level and run score
  are saved and resume on reopen; the pause menu's Restart starts a new run
  at level 1.

## The human-style solver

Solves from a set of known facts (queens and ✕s) using named steps, in
order from easiest; the first step that settles something is applied, then
it starts again from the easiest. *(Tiers are my call; the builder tunes
the exact list.)*

| Tier | Step | Example sentence |
|------|------|------------------|
| 1 | **Last square:** a row, column or region with one square left must hold the queen. Placing a queen ✕s its row, column, region and 8 neighbours. | "Only one square is left in the blue region." |
| 2 | **Line lock:** a region whose squares all lie in one row (or column) owns that row; ✕ the rest of it. Also the reverse: a row whose open squares all lie in one region ✕s the rest of that region. | "The yellow region fits only in row 3…" |
| 3 | **Touch-out:** a square where a queen would leave some row, column or region with no open square is ✕. | "A queen here would block every square of the green region." |
| 4 | **Groups:** k regions whose open squares all lie in the same k rows (or columns) own those rows; ✕ everything else in them. Same in reverse. | "The red and pink regions fill rows 2 and 3 between them…" |
| 5 | **What-if:** suppose a queen on a square; apply tiers 1–4; if that leads to a clash or an empty row/column/region, that square is ✕. | "If a queen sat here, the orange region would have nowhere left." |

A board's **difficulty** = its hardest tier needed, then how many steps of
that tier. A board the solver cannot finish with tiers 1–5 is rejected.

## Making levels

- Logic lives in pure Dart files with no drawing code, like
  `pantul_logic.dart`: rules + exact solver + human-style solver +
  generator. *(Split into files as the builder sees fit.)*
- **Generator:** place N non-touching queens, one per row and column, at
  random; grow N regions outward from them at random until every square
  belongs to one; check with an exact solver (backtracking) that the answer
  is unique; if not, reshape a few border squares and recheck, or start
  over. Then rate with the human-style solver and keep boards in the level's
  band; within the time budget keep the best match.
- Runs off the main thread (`compute`), next level made ahead, short budget
  and small search on the web. Reuse Robot Pantul's loading, look-ahead,
  stale-result and failed-load handling.

## Difficulty

*(My call; the builder tunes the numbers.)*

| Levels | Board | Hardest tier needed |
|--------|-------|---------------------|
| 1–3    | 5×5   | 1–2 |
| 4–8    | 6×6   | 2–3 |
| 9–15   | 7×7   | 3–4 |
| 16–25  | 8×8   | 4, sometimes 5 |
| 26+    | 9×9   | 4–5, more steps over time |

Boards stop at 9×9 so squares stay big enough to tap on a phone.

## Look

Soft, distinct region colours (a fixed palette of 9), thick dark borders
between regions, thin lines inside them. Queens drawn as a small gold crown;
✕ as a small grey cross; clashing crowns red. Hint squares get a glowing
outline; the hint sentence sits under the board where the prompt
(`Tap: ✕ then queen · drag to ✕`) normally is. Follows the Flame +
`MiniGame` pattern; on the Games tab right after Robot Pantul.

Games tab entry *(my wording)*:
- Subtitle: "One queen in every row, column and colour. No two may touch.
  Pure logic, no guessing!"
- How to play: "Tap a square for ✕, tap again for a queen"
- Tips: "Mark ✕ where a queen can't go.", "A colour stuck in one row owns
  that row.", "No hints earns 3 stars."

## Tests

- Rules: clashes in row, column, region and touching (diagonal too); win
  only with N queens and no clashes; tap cycle; drag paints/clears ✕ and
  never touches queens; undo per tap and per stroke; restart.
- Exact solver: counts answers (1 on a known board, 2+ on a known
  two-answer board).
- Human-style solver: each tier fires on a small hand-made board built for
  it and not on easier ones; it finishes known boards; its sentences name
  the right region/row.
- Hint: wrong queen and wrong ✕ are pointed out first; otherwise the next
  step matches the solver; hint count drives stars.
- Generator: every board has N regions, each connected, unique answer,
  solvable by tiers 1–5, and the hardest tier is within the level's band.
- Game: status pill, stars, best and progress saved, resume, pause-menu
  restart, input ignored while loading or in the clear pause, stale level
  dropped, failed load retried, second finger ignored.
- The game appears on the Games tab.

## Left to the builder

Colours and art, exact tier list and band numbers, time budgets and search
caps, how the generator reshapes regions, hint sentence wording, sounds
(reuse existing `Sfx`).
