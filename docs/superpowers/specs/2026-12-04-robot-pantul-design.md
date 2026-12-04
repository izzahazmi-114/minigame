# Robot Pantul — design

A sliding-robot puzzle for the Games tab. *Pantul* is Malay for "bounce".

## Why

The user wants a puzzle that properly challenges their mind, in the same
family as Tolak Kotak and Jalan Sesak. They found the first Tolak Kotak too
easy: long levels were not tricky levels. So this game aims for *tricky*
from day one, not just long.

Robot Pantul was picked over Guli Senget (tilt marbles) and Lompat Katak
(frog hop) because it gives the strongest "plan five moves ahead" feeling:
the goal is often in plain sight but unreachable, and you must park one
robot so another can stop against it.

## Goals

- Slide robots around a small walled board until the target robot stops on
  the goal square.
- Endless generated levels that get trickier (user picked approach A).
- Every level is solvable, and the game knows the fewest moves.
- Same feel as Tolak Kotak: undo, restart, hint, stars for fewest moves.

## Non-goals

- No hand-designed levels, no level editor.
- No timer, no lives, no multiplayer race.

## Anti-goals

- An unsolvable level, or a wrong "fewest moves" number.
- Levels you can solve by moving only the target robot without thinking
  (after the first few levels).
- The screen freezing while a level is made.
- Fiddly controls: moving the wrong robot by accident.

## Approaches considered

- **A. Endless generated levels, tricky from day one (picked).** Build many
  boards, solve each exactly, score how tricky it is, keep the trickiest.
  Never runs out; reuses the Tolak Kotak level-maker setup. Some boards may
  feel random rather than clever.
- B. About 30 hand-designed levels, each built on one trick. Most "aha", but
  they run out and can't be tuned against the player.
- C. Both: hand-made levels as a guided start, then generated. About twice
  the work.

## The game

- **Board:** a square grid of floor tiles with an outer wall. Inner walls
  sit on the *edges between* tiles (thin wall bars), not on whole tiles, so
  a robot can stop beside a wall in the middle of the board. A few tiles may
  be solid blocks. *(My call: edge walls give far more interesting stops
  than block walls.)*
- **Robots:** 2–4 robots, each a different colour **and** a number/shape so
  colour-blind players can tell them apart. One is the **target robot**
  (marked with a star); the goal square shows the same star and colour.
- **Rules:** a move picks one robot and one direction. The robot slides until
  the next step would cross a wall bar, enter a block, leave the board, or
  hit another robot. A move that would not move the robot at all is not a
  move (no count, small bump animation). Robots never pass through each
  other.
- **Win:** the target robot *stops* on the goal. Sliding over the goal does
  not count. Other robots may stop on the goal square; it is just floor for
  them.
- **Controls:**
  - Swipe starting on a robot moves that robot in the swipe direction.
  - Tap a robot to select it (glowing ring); swipe anywhere else moves the
    selected robot. The target robot is selected at level start.
  - Keyboard: arrow keys/WASD move the selected robot; 1–4 or Tab select a
    robot.
  - Only the first finger counts; input is ignored while a robot is sliding.
  *(My call: swipe-on-robot is the fast way, select-then-swipe helps small
  phones where robots are tiny.)*
- **Slide feel:** robots slide quickly (about 0.15 s per tile, capped) and
  give a small bounce when they stop, with a thud sound.
- **Buttons:** Undo (one move), Restart, Hint.
- **Hint:** highlights the robot to move next and an arrow for the direction,
  from the solver. Using it caps that level at 1 star.
- **Stars:** fewest moves = ⭐⭐⭐, up to 2 extra = ⭐⭐, more = ⭐.
  *(Tighter than Tolak Kotak's 3 because levels are short.)*
- **Status pill:** `Level 3 · Moves 4 · Target 6`.
- **Level done:** the target robot spins, stars show, next level starts.
- **Score:** `10 × level + 10 × stars` per level; best saved under
  `robot_pantul` every time it grows.
- **Progress:** like Tolak Kotak, the current level and run score are saved
  and the game picks up there when reopened; "New run" in the pause menu
  starts again at level 1. *(My call: matches Tolak Kotak, and replaying easy
  levels every time works against the challenge.)*

## What makes a level tricky (the score)

The solver finds the fewest moves and one shortest solution. Following that
solution, count:

- **Helper moves:** moves of robots other than the target. A level that
  needs a helper parked first is the heart of this game.
- **Robot switches:** how often the solution changes which robot it moves.
  When two moves are equally good, prefer keeping the same robot so this
  isn't inflated.
- **Near misses:** from the start position, the number of single moves that
  put the target robot in the goal's row or column (it *looks* close) but
  do not shorten the fewest moves. These are the tempting wrong moves.

Tricky score = 4 × helper moves + 2 × switches + near misses.
*(My call; the builder tunes the weights.)*

From level 4 on, a level must need at least one helper move, **strictly**:
moving only the target robot can never win, at any length. Check this with a
second search over the target robot alone (helpers fixed); it is tiny, at
most one state per tile. Levels 1–3 may be solvable with the target alone,
to teach sliding. *(My call: the looser reading — "the shortest solution
happens to use a helper" — would let a player ignore the helpers and only
lose a star, which breaks the anti-goal.)*

## Difficulty

*(My call; the builder tunes the numbers.)*

| Levels | Board | Robots | Fewest moves | Tricky target |
|--------|-------|--------|--------------|---------------|
| 1–3    | 6×6   | 2      | 2–4          | low, rising   |
| 4–8    | 7×7   | 3      | 4–6          | needs a helper |
| 9–15   | 8×8   | 3      | 5–8          | rising        |
| 16+    | 8×8   | 4      | 6–10         | rising to a cap |

Moves are big (a robot crosses the board in one move), so these numbers
already mean real thinking. Boards stay at most 8×8 so tiles are large
enough to touch on a phone.

## Making levels

- Rules and solver live in a pure Dart file with no drawing code
  (`pantul_logic.dart`), like `kotak_logic.dart`.
- One position = where every robot is. Non-target robots of the same kind
  are still told apart (they have different colours on screen), so they are
  not merged.
- **Solver:** breadth-first search forward from the start, stopping at the
  first position where the target robot is on the goal, with a cap on
  states and depth. Exact fewest moves because every move costs 1. If the
  cap is hit before a solution, the board is thrown away.
- **Generator:** random board (edge walls, a few blocks, random robot
  starts, random goal not under a robot), solve, reject if too short / too
  long / no helper needed (level 4+), score trickiness, keep the trickiest
  found within the time budget. Stop early once the target score is reached.
- Runs off the main thread (`compute`); the next level is made while the
  current one is played; short budget on the web. Reuse Tolak Kotak's
  loading, look-ahead, stale-result and failed-load handling.
- The solver also powers Hint (solve from the current position on demand;
  positions are small enough to do this quickly).

## Look

Top-down kampung workshop: light floor tiles, dark wall bars along tile
edges, chunky round toy robots in bright colours with a number on top, goal
drawn as a painted star square in the target's colour. Follows the existing
Flame + `MiniGame` pattern and the Games tab `_Entry` list, placed after
Tolak Kotak.

Games tab entry *(my wording)*:
- Subtitle: "Robots slide until they hit something. Get the star robot onto
  the star. Use the others as stoppers!"
- How to play: "Swipe a robot to send it sliding"
- Tips: "Robots only stop at walls or other robots.", "Park a helper robot
  to make a stopper.", "Fewest moves earns 3 stars."

## Tests

- Rules: sliding stops at edge walls, blocks, board edge, other robots; a
  no-move swipe isn't counted; sliding over the goal doesn't win; stopping
  on it does; a helper on the goal doesn't win; undo, restart.
- Solver gives known fewest moves on small hand-made boards (one solvable
  with the target alone, one that needs a helper); returns nothing for an
  unsolvable board.
- Trickiness counts helper moves, switches and near misses correctly on
  hand-made boards.
- Generator: boards are closed, robots don't overlap, goal not under a
  robot at start, not already solved, fewest moves in the band, and from
  level 4 the target robot alone can never win.
- Game: status pill, stars, best score saved, hint caps stars, input
  ignored while sliding, second finger ignored, stale level dropped,
  selection by tap and by swipe-on-robot, progress resumes on reopen and
  "New run" restarts at level 1.
- The game appears on the Games tab.

## Left to the builder

Exact colours and art, the difficulty numbers, tricky weights and target
curve, wall and block density, solver caps and time budgets, slide speed,
sounds (reuse existing `Sfx`).
