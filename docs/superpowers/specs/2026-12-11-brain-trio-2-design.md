# Brain trio 2: Shape Turn, Kira Duit, Quick Count

## Intent

Three more single-player brain games for the **Brain Puzzles** section of
the Games tab, following the first trio (Colour Trap, N-Back, Water Jugs).
Each trains something the shelf doesn't yet: spatial thinking (Shape
Turn), everyday money maths with Malaysian ringgit (Kira Duit), and
counting at a glance (Quick Count). The user asked for sensible defaults:
for all ages, easy to start, getting hard as you go.

## Goals

- Each game opens like every other: intro card, status pill, best score.
- Easy first minute for a child; a real stretch for an adult by the end.
- After a wrong answer, the game shows *why* (the right answer), so a
  child learns from mistakes instead of just losing a life.
- Rules logic kept apart from drawing so tests can drive it.

## Non-goals

- 3D shapes in Shape Turn (flat block shapes only).
- A Kira Duit shop story, characters or levels to pick from.
- Daily streaks, stats charts or a "brain age".
- Malay/English switching (the app has none yet; Kira Duit uses a few
  Malay words as Malaysian games already do).

## Anti-goals

- Anything drawn under the top bar or status pill (the top ~120 px).
- A Shape Turn shape that looks the same mirrored (the answer would be
  both SAME and MIRROR).
- A Kira Duit amount that can't be made from the money in the tray.
- Realistic copies of Malaysian banknotes or coins. Money is drawn as
  simple coloured notes and round coins with the value printed on them.
- Quick Count dots that overlap or touch, so they can't be counted.

## Approaches

1. **Flame games, one folder each (chosen).** The same as the first
   trio: `*_logic.dart` (pure rules) and `*_game.dart` (Flame +
   `MiniGame`), plus an `_Entry` in `_brainPuzzles` after Water Jugs.
   This reuses the game screen, sounds, best scores and test helpers.
2. Plain Flutter widget screens. Rejected: every Games-tab game is a Flame
   `MiniGame`, and the game screen, pause and results assume one.

## Shared rules (all three)

- **Three lives**, shown in the status pill with the score and level.
- **8 levels.** The level goes up after a set number of right answers
  (given for each game below).
- A right answer scores `10 × level + 2 × min(streak, 10)` unless the
  game says otherwise; a lost life also breaks the streak.
- On a wrong answer: an error sound, a short "show the answer" moment
  (about 1 s, described per game), then the next question.
- Results screen: score plus two game-specific lines; the best score is
  saved under the game's score key.

## Shape Turn (`lib/games/shape_turn/`)

- Shapes are **polyominoes**: 4 to 7 squares joined edge to edge on a grid,
  drawn as solid coloured blocks. Only **chiral** shapes are used: no
  turn of the shape's mirror image may equal the shape. They are generated
  at random, or picked from a built-in list, as the builder prefers.
- **Levels 1–4: SAME or MIRROR?** The original shape on the left; on the
  right, the same shape turned, or its mirror image turned. Tap **SAME**
  or **MIRROR**. Each answer comes up half the time.
- **Levels 5–8: Which one matches?** The original on top; three shapes
  below, one the original turned and two mirror images turned differently.
  Tap the match.
- Ramp:
  - Level 1: 4 squares, turned 90° only.
  - Level 2: 4 squares, turned 90°, 180° or 270°.
  - Levels 3–4: 5 squares, any turn.
  - Levels 5–6: 6 squares, three choices.
  - Levels 7–8: 7 squares, three choices, and the original is also turned
    (no shape is shown upright).
- A **timer bar** on each card: 6 s at level 1, 0.4 s shorter each level
  (3.2 s at level 8). A wrong tap, or no tap in time, loses a life.
- Level up every **5** right answers.
- Show the answer: the shape on the right (or the true match) turns
  smoothly onto the original's angle, so you can see whether it lines up.
- Score key `shape_turn`. Results: right answers and best streak.

## Quick Count (`lib/games/quick_count/`)

- Dots flash on the play area for a moment, then disappear. Pick how many
  there were from **4 answer buttons**. There is no time limit on the
  answer; the flash is the challenge.
- The other 3 buttons are distinct, within ±1 to ±3 of the answer and
  never below 1. Their order is shuffled.
- Dots never overlap: each keeps a gap of at least one dot width from the
  others, and stays inside the play area below the top 120 px.
- Ramp (count range, flash time):
  - Level 1: 1–5 dots, 1.5 s.
  - Level 2: 3–7, 1.2 s.
  - Level 3: 4–9, 1.0 s.
  - Level 4: 5–12, 0.9 s.
  - Level 5: 6–15, 0.8 s, two colours: "How many **red**?" (the colour
    asked changes each question; the asked colour has at least 1 dot).
  - Level 6: 8–18, 0.7 s, two colours.
  - Level 7: 10–20, 0.6 s, one colour.
  - Level 8: 12–25, 0.5 s, two colours.
  For two-colour questions, the range is the total dots on screen.
- Level up every **4** right answers.
- A wrong answer loses a life. Show the answer: the dots appear again for
  1 s with the right number over them.
- A "Ready…" beat of about 0.6 s before each flash, so the dots never pop
  up while you're still looking at the buttons.
- Score key `quick_count`. Results: right answers and best streak.

## Kira Duit (`lib/games/kira_duit/`)

You run a stall. Customers come one at a time; you pay or give change by
tapping money from your tray onto the counter.

- **Money in the tray** (Malaysian money in use today): coins 5, 10, 20
  and 50 sen; notes RM1, RM5, RM10, RM20, RM50 and RM100. Every amount is a
  whole number of 5 sen. Notes use roughly the real colours (RM1 blue,
  RM5 green, RM10 red, RM20 orange, RM50 teal, RM100 purple), drawn
  simply, with the value large on each.
- Tap a tray piece to put one on the counter (the tray never runs out).
  Tap a piece on the counter to take it back. A **Clear** button empties
  the counter. The counter's total is shown as you go.
- The customer is served **as soon as the counter equals the target**.
  More than the target shows the total in red ("Too much!") until you
  take some back.
- **Levels 1–3: Bayar (pay).** The price is shown; put exactly that on the
  counter.
  - Level 1: whole ringgit, RM1–RM9; the tray shows only RM1 and RM5.
  - Level 2: under RM10, in 10 sen steps; adds 10, 20 and 50 sen.
  - Level 3: under RM20, in 5 sen steps; the full tray up to RM10.
- **Levels 4–8: Baki (change).** The price and the note the customer hands
  over are shown ("RM 6.40 — paid with RM 10"); give the change. The change
  amount is **not** shown; working it out is the game.
  - Levels 4–5: one item under RM50; the customer pays with the smallest
    note that covers it.
  - Levels 6–7: two items, added up, paid with RM20, RM50 or RM100, whichever
    is the smallest that covers the total.
  - Level 8: three items, paid with RM50 or RM100, as above.
  The full tray is shown from level 4. "Covers" means strictly more than
  the price, so the change is never zero (a RM5.00 item is paid with RM10).
- A **customer timer bar**: 25 s at level 1, 1.5 s shorter each level (14.5 s
  at level 8). If it runs out, the customer walks off and you lose a life.
  Kira Duit has no wrong taps, only running out of time.
- Points per customer: `10 × level` + whole seconds left + a **5 point
  "Tepat!" bonus** when you used the fewest pieces possible (worked out
  greedily, which is exact for these coins and notes). This replaces the
  streak formula above.
- Level up every **4** customers served.
- Show the answer: when time runs out, the counter shows the fewest-pieces
  way to make the amount for about 1.5 s.
- Score key `kira_duit`. Results: customers served and "Tepat!" count.

## Tests

- Logic tests: Shape Turn shapes are chiral, and SAME/MIRROR answers are
  correct for every turn; Quick Count dots don't overlap, and the choices
  are distinct and include the answer; Kira Duit amounts are multiples of
  5 sen, every target can be made from that level's tray, and the
  fewest-pieces count is right.
- Play tests in the style of `test/brain_trio_test.dart`: each game starts,
  takes a right and a wrong answer, levels up, and ends on the last life.

## Left to the builder

Colours, sounds, shape colours, stall look and exact layout below the top
120 px, and whether shapes are generated or listed (either way they must
pass the chiral test).
