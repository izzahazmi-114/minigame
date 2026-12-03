# Pattern Recall Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Pattern Recall, a memory game with two modes (Count, Pattern), 3 lives, a flash that starts at 3 s and shortens to 1 s.

**Architecture:** Pure Dart rules in `recall_logic.dart` (rounds, sizes, flash time, answers, lives). A Flame `PatternRecallGame` with `MiniGame` runs the phases (choose → ready → flash → answer → feedback), draws the grid / boxes / number pad, and uses a mode-dependent `scoreKey`. Registered in the Games tab after Tolak Kotak.

**Tech Stack:** Flutter, Flame (`TapCallbacks`), `flutter_test` / `flame_test`.

**Spec:** `docs/superpowers/specs/2026-12-03-pattern-recall-design.md`

## Global Constraints

- Flash time for round `r` (1-based): `max(1.0, 3.0 - 0.1 * (r - 1))` seconds, both modes.
- 3 lives; 0 lives → `endGame()`.
- After a miss: show the right answer, then a new round at the same round number.
- Count: count range for round `r` is `r + 2 .. r + 4` (round 1 → 3–5), capped at 30; boxes drawn in distinct cells of a 6×6 area. Score += count on a right answer.
- Pattern: lit = `min(r + 2, cells ~/ 2)`; grid side = 3 while `r + 2 <= 4`, else the smallest side in 4, 5, 6 with `side * side ~/ 2 >= r + 2`, capped at 6. Score += lit when a pattern is finished.
- Score keys: `pattern_recall_count`, `pattern_recall_pattern`; Games tab card uses `pattern_recall_pattern`.
- Texts: `Ready…`, `Remember!`, `How many?`, `Tap the squares`, mode buttons `Count` / `Pattern`, in-game `Mode`.

## Review Focus

1. Taps or number presses during Ready/flash/feedback → ignored (Task 2 test).
2. Tapping the same correct square twice → not counted twice, no life lost (Task 1 test).
3. Count answer with no digits typed (OK on empty) → ignored, no life lost (Task 1 test).
4. Switching mode mid-run → run ends without saving the other mode's best under the wrong key (Task 2 test).
5. Last life lost → `endGame` once; Play again → back to the mode choice (Task 2 test).

---

### Task 1: Rules

**Files:**
- Create: `lib/games/pattern_recall/recall_logic.dart`
- Test: `test/pattern_recall_test.dart`

**Interfaces:**
- Produces:
  - `enum RecallMode { count, pattern }`
  - `double flashSeconds(int round)`
  - `(int, int) countRange(int round)`; `int gridSide(int round)`; `int litCount(int round)`
  - `class RecallRun { RecallRun(RecallMode mode, {Random? rng}); RecallMode mode; int round; int lives; int score; bool get over; Set<int> shown; int get side /* 6 in count mode */; void newRound(); TapResult tap(int cell); AnswerResult answer(int? number); }`
  - `enum TapResult { right, done, wrong, ignored }`; `enum AnswerResult { right, wrong, ignored }`
  - `shown` = the lit/box cells of this round; `tapped` = right cells tapped so far (`Set<int> get tapped`).

- [ ] **Step 1: Write the failing tests**, group `'Pattern Recall rules'`:
  - `'flash time shortens from 3 s to 1 s'`: `flashSeconds(1) == 3.0`, `flashSeconds(11)` ≈ 2.0, `flashSeconds(21) == 1.0`, `flashSeconds(50) == 1.0`.
  - `'sizes per round'`: `countRange(1) == (3, 5)`, `countRange(40) == (30, 30)` (cap); `gridSide(1) == 3`, `gridSide(2) == 3`, `gridSide(3) == 4`, `litCount(1) == 3`, `litCount(3) == 5`, `gridSide(10) == 5` (12 lit needs 25 cells), `gridSide(30) == 6`, `litCount(30) == 18`.
  - `'count rounds pick a number in range, in distinct cells'`: over 50 seeded runs at round 1, `shown.length` in 3..5, all cells < 36.
  - `'right count scores and moves on; wrong costs a life and repeats the round'`: `answer(shown.length)` → right, score += it, round 2; `answer(shown.length + 1)` → wrong, lives 2, round stays; `answer(null)` → ignored.
  - `'pattern taps in any order; a repeat tap is ignored; a wrong tap costs a life'`: tap the shown cells in reverse order → `right` … last → `done`, score += lit, round 2; tapping an already-tapped cell → `ignored`; tapping an unlit cell → `wrong`, lives − 1, round unchanged.
  - `'losing the third life ends the run'`: three wrong answers → `over` true; further `tap`/`answer` → ignored.
- [ ] **Step 2: Run** `flutter test test/pattern_recall_test.dart` — Expected: FAIL (library not found).
- [ ] **Step 3: Implement.** `newRound()` picks `shown` for the current `round` and clears `tapped`; a wrong answer/tap lowers `lives` and sets a `needsRepeat` state the game uses to call `newRound()` without advancing; a right finish increments `round` before the game calls `newRound()`.
- [ ] **Step 4: Run** — Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/games/pattern_recall test/pattern_recall_test.dart && git commit -m "Add Pattern Recall rules"`

---

### Task 2: The game screen

**Files:**
- Create: `lib/games/pattern_recall/pattern_recall_game.dart`
- Test: `test/pattern_recall_test.dart`

**Interfaces:**
- Consumes: Task 1; `MiniGame`, `HighScores`, `Sfx`, `Burst`.
- Produces: `class PatternRecallGame extends FlameGame with TapCallbacks, MiniGame<World> { PatternRecallGame({Random? rng}); ValueNotifier<String> status; RecallMode? mode; RecallRun? run; RecallPhase phase; String typed; void chooseMode(RecallMode m); void tapCell(int cell); void pressDigit(int d); void pressDelete(); void pressOk(); void backToModes(); }` and `enum RecallPhase { choosing, ready, flash, answer, feedback }`.

- [ ] **Step 1: Write the failing tests**, group `'Pattern Recall game'` (`setUp` clears SharedPreferences):
  - `'starts on the mode choice'`: phase `choosing`, status `Choose a mode`.
  - `'a round goes ready → flash → answer'`: `chooseMode(pattern)`; phase `ready`; `update(0.8)` → `flash`, status `Remember!`; `update(3.0)` → `answer`, status `Tap the squares`.
  - `'taps during ready and flash are ignored'`: tap a shown cell during flash → `run.tapped` empty, lives 3.
  - `'finishing a pattern scores and starts the next round'`: tap all shown → score == lit, then after `update(1.0)` round 2 and phase `ready`.
  - `'count mode: type the number and press OK'`: digits of `shown.length` then `pressOk()` → score increases; `pressOk()` with nothing typed → ignored.
  - `'the last life ends the game; Play again returns to the mode choice'`: three wrong answers (with feedback updates between) → `isGameOver` true; `restart()` → phase `choosing`.
  - `'each mode keeps its own best'`: finish a Count run with score S → `HighScores.best('pattern_recall_count') == S`, `HighScores.best('pattern_recall_pattern') == 0`.
  - `'switching mode mid-run ends it without saving'`: `backToModes()` mid-run → phase `choosing`, no best saved.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement.** View 420×760. Ready 0.8 s, flash `flashSeconds(round)`, feedback 1.2 s (shows the right answer after a miss; green burst after a right one). `scoreKey` returns the mode's key (`pattern_recall_pattern` when no mode yet); call `loadBest()` after choosing. `restart()` → `resetGame()` → phase `choosing`. Draw: two big mode buttons; the grid (Pattern) or 6×6 box area (Count) centred at the top; a 3×4 number pad (1–9, ⌫, 0, OK) under the area in Count mode with the typed number above it; hearts for lives; a small `Mode` button top-right during play. Input goes through `onTapUp` hit-testing of the drawn rects.
- [ ] **Step 4: Run** — Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/games/pattern_recall test/pattern_recall_test.dart && git commit -m "Add the Pattern Recall game screen"`

---

### Task 3: Put it on the Games tab

**Files:**
- Modify: `lib/ui/home_screen.dart` (import; new `_Entry` after Tolak Kotak)
- Test: `test/pattern_recall_test.dart`

- [ ] **Step 1: Write the failing test** `'Pattern Recall is on the Games tab'` (scroll and find, like Tolak Kotak's).
- [ ] **Step 2: Run** — Expected: FAIL (`Bad state: No element`).
- [ ] **Step 3: Add the entry:** title `'Pattern Recall'`, subtitle `'Squares flash for a moment. Count them, or tap them back. How much can you remember?'`, icon `Icons.grid_view_rounded`, colors `[Color(0xFF26C6DA), Color(0xFF283593)]`, scoreKey `'pattern_recall_pattern'`, howToPlay `'Watch the flash, then answer'`, tips `['Count: type how many boxes flashed.', 'Pattern: tap the lit squares, any order.', 'The flash gets shorter each round.']`, build with `StatusPill(game.status)`.
- [ ] **Step 4: Run** `flutter test test/pattern_recall_test.dart && flutter analyze && flutter test` — Expected: all pass; only the 3 known analyzer infos.
- [ ] **Step 5: Commit** `git add lib/ui/home_screen.dart test/pattern_recall_test.dart && git commit -m "Add Pattern Recall to the Games tab"`
