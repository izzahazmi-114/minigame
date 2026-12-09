# Brain training trio: Colour Trap, N-Back, Water Jugs

## Intent

Three new single-player brain games for the **Brain Puzzles** section of the
Games tab. Two are quick training rounds with a score to beat (Colour Trap
for focus, N-Back for working memory); one is a think-it-through puzzle with
levels (Water Jugs). The user asked for sensible defaults: for all ages,
easy to start, getting hard as you go.

## Goals

- Each game opens like every other: intro card, status pill, best score.
- Easy first minute for a child; a real stretch for an adult by the end.
- Rules logic kept apart from drawing so tests can drive it.

## Non-goals

- Daily streaks, stats charts or a "brain age".
- Colour-blind mode for Colour Trap (the game is about ink colour itself).
- A level picker for Water Jugs (it continues where you left off).

## Anti-goals

- Anything drawn under the top bar or status pill (the top ~120 px).
- A Water Jugs level that cannot be solved.
- N-Back rounds where "match" is luck: matches are planted, a fixed number.

## Approaches

1. **Flame games, one folder each (chosen).** Same as Math Sprint, Pattern
   Recall and Tolak Kotak: `*_logic.dart` (pure rules) and `*_game.dart`
   (Flame + `MiniGame`), an `_Entry` in `_brainPuzzles`. Reuses the game
   screen, sounds, best scores and test helpers.
2. Plain Flutter widget screens. Rejected: every Games-tab game is a Flame
   `MiniGame`, and the game screen, pause and results assume one.

## Colour Trap (`lib/games/colour_trap/`)

- A colour word (RED, BLUE, …) printed in a different ink colour. Tap the
  button for the **ink** colour before the card's timer bar runs out.
- **Three lives.** A wrong tap, or no tap before the card's time is up,
  loses one; the game ends with the last. Card time is 3 s at level 1,
  0.2 s shorter each level (1.6 s at level 8). (Changed after first play:
  it began as a 60-second round where a wrong tap cost 3 seconds and a
  missed card cost nothing.)
- Level goes up every 5 right answers (8 levels):
  - 1–2: 4 colours, rule "INK".
  - 3–4: the rule card flips at random between **INK** and **WORD**.
  - 5+: 6 colours; from 7 the answer buttons are shuffled each question.
- A right answer scores `10 × level + 2 × min(streak, 10)`; a lost life also
  breaks the streak. The word and ink differ about 3 times in 4.
- Score key `colour_trap`. Results: right answers and best streak.

## N-Back (`lib/games/n_back/`)

- A 3×3 grid; one square lights per step. Tap **MATCH** when the square is
  the same as the one *N* steps back. Starts at 1-back.
- A round is N + 20 steps, 2.5 s each (lit 0.6 s). Exactly 6 matches are
  planted; no accidental extra matches.
- Each step: a match tapped is a hit (+10 × N); a tap on a non-match is a
  false alarm; a match not tapped is a miss. Hit and false alarm show at
  once; a miss shows when the step ends.
- Round passed with at most 3 mistakes (misses + false alarms): N goes up
  by one. Otherwise a life is lost and N stays. Three lives.
- Between rounds a card says the new N and how to play it; tap to start.
- Score key `n_back`. Results: highest N reached and hits.

## Water Jugs (`lib/games/water_jugs/`)

- Jugs of set sizes. Tap a jug, then tap another to pour (until the one
  pours empty or the other is full). With a tap level, the **Fill** and
  **Empty** buttons fill or empty the chosen jug. Goal: exactly *T* litres
  in any jug.
- 20 hand-picked levels, fewest moves rising from 2 to 20, mixing three
  kinds: two jugs with a tap, three jugs with a tap, and three jugs with
  no tap starting with the big jug full. A breadth-first solver gives the
  fewest moves and the hint.
- Stars: 3 at the fewest moves, 2 within 4 extra, else 1; a hint caps the
  level at 1 star. Points `10 × level + 10 × stars`.
- Undo, Restart and Hint buttons along the bottom.
- Progress (next level and score) is saved like Tolak Kotak, and the best
  is saved as it grows. After level 20 it says so and starts again at 1.
- Score key `water_jugs`.

## Left to the builder

Colours, sounds, exact layout below the top 120 px.
