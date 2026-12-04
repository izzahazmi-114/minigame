# Permaisuri Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Permaisuri, a queens logic puzzle with endless generated one-answer boards rated by a human-style solver, clash highlighting, explained hints, stars and saved progress.

**Architecture:** Three pure Dart files with no Flame imports — `queens_logic.dart` (puzzle, marks, clashes), `queens_solver.dart` (exact solver, human-style steps, rating, hints), `queens_level.dart` (spec, generator). A Flame `PermaisuriGame` with `MiniGame` copies Robot Pantul's loading, look-ahead, stale-result, failed-load and saved-progress code. Registered on the Games tab after Robot Pantul.

**Tech Stack:** Flutter, Flame (`TapCallbacks`, `DragCallbacks`), `flutter_test` / `flame_test`, `shared_preferences`.

**Spec:** `docs/superpowers/specs/2026-12-04-permaisuri-design.md`

## Global Constraints

- Cells are ints `r * size + c`. Regions are numbered 0..N−1 by first appearance in reading order.
- Region colour names (for hint sentences and drawing), by region number: `red, orange, yellow, green, teal, blue, purple, pink, brown`. Rows and columns are 1-based in sentences.
- Clash: two queens in the same row, column or region, or touching (8 neighbours). Both are clashing. Nothing else is judged.
- Solved: exactly N queens and no clashes.
- Tap cycles empty → cross → queen → empty. A stroke (drag) paints cross on empty squares when it starts on an empty square, clears crosses when it starts on a cross, does nothing when it starts on a queen; it never touches queens. One tap or one stroke = one undo entry (none if nothing changed).
- Stars by step-hints used on the level: 0 → 3, 1 → 2, more → 1. Wrong-mark hints and empty hints are free. Restart does not reset the count.
- Score per level: `10 × level + 10 × stars`; best saved under `permaisuri` whenever it grows. Progress keys `permaisuri_progress_level`, `permaisuri_progress_score`; pause-menu Restart (`resetGame`) forgets them.
- Difficulty (size, hardest tier band): 1–3 → 5, 1–2; 4–8 → 6, 2–3; 9–15 → 7, 3–4; 16–25 → 8, 4–5; 26+ → 9, 4–5.
- Budgets: 2000 ms native (4000 ms for level 16+), 300 ms web.
- Status pill: `Level 3 · 6×6 · Hints 0`. Loading: `Laying out the board…`. Failed load: `Could not lay out the board. Tap Restart.` Prompt under the board: `Tap: ✕ then queen · drag to ✕`.
- Wrong-mark hint texts: `This queen can't be right. Undo it?` and `There must be a queen under this ✕.`

## Review Focus

1. Input (tap, drag, buttons) during loading or the level-clear pause → ignored (Task 4 test).
2. A drag that starts on a queen, or passes over queens, never changes a queen; passing back over a square already painted in this stroke changes nothing (Task 1 test).
3. Clashes clear after undo and restart (Task 1 test).
4. Hint on a solved board or while busy → nothing; a wrong-mark hint leaves the hint count unchanged (Task 2 + Task 4 tests).
5. Queens touching diagonally across a region border → both red (Task 1 test).

---

### Task 1: Puzzle, marks and clashes

**Files:**
- Create: `lib/games/permaisuri/queens_logic.dart`
- Test: `test/permaisuri_test.dart`

**Interfaces:**
- Produces:
  - `class QueensPuzzle { QueensPuzzle(int size, List<int> regions); factory QueensPuzzle.parse(List<String> rows); final int size; final List<int> regions; int get cellCount; List<List<int>> get regionCells; int row(int cell); int col(int cell); bool touching(int a, int b); }` — `parse` takes one letter per cell; letters become region numbers by first appearance.
  - `enum Mark { empty, cross, queen }`
  - `class QueensBoard { QueensBoard(QueensPuzzle puzzle); final QueensPuzzle puzzle; List<Mark> get marks; Set<int> get queens; Set<int> get crosses; Set<int> get clashes; bool get solved; void tap(int cell); void strokeStart(int cell); void strokeOver(int cell); void strokeEnd(); bool undo(); void restart(); }`
  - `const List<String> regionNames = ['red', 'orange', 'yellow', 'green', 'teal', 'blue', 'purple', 'pink', 'brown'];`
- Fixture used by later tasks (one answer, checked by brute force): `QueensPuzzle.parse(['babdd', 'bbbbd', 'cbddd', 'cccdd', 'cceed'])`, answer queens `{1, 8, 10, 19, 22}`.

- [ ] **Step 1: Write the failing tests**, group `'Permaisuri rules'`:
  - `'parse numbers regions by first appearance'`: fixture → `regions[0] == 0` (b), `regions[1] == 1` (a), `regionCells[1] == [1]`, `size == 5`.
  - `'tap cycles empty, cross, queen, empty'`.
  - `'queens in a row, column or region clash'`: queens 0 & 2 → `clashes == {0, 2}`; fresh board queens 0 & 10 (column 0) → `{0, 10}`; fresh board queens 0 & 7 (both region b, not touching) → `{0, 7}`.
  - `'touching queens clash, even across a region border'`: queens 3 (d) & 7 (b) (r0c3, r1c2) → `{3, 7}`.
  - `'the answer solves it; four queens do not'`: place queens 1, 8, 10, 19 → `solved` false; add 22 → `solved` true, `clashes` empty.
  - `'a stroke paints crosses, never touches queens, and undoes in one go'`: queen at 2; `strokeStart(0); strokeOver(1); strokeOver(2); strokeOver(1); strokeOver(3); strokeEnd()` → crosses `{0, 1, 3}`, queen still at 2; `undo()` → crosses empty, queen at 2.
  - `'a stroke from a cross clears crosses; from a queen does nothing'`: crosses at 0,1 (tap each once); `strokeStart(0); strokeOver(1); strokeEnd()` → no crosses; queen at 2: `strokeStart(2); strokeOver(3); strokeEnd()` → cell 3 empty, `undo()` returns the earlier clear (crosses back at 0, 1).
  - `'undo and restart clear clashes'`: queens 0 & 2; `undo()` → `clashes` empty; queen at 2 again then `restart()` → all empty, `undo()` false.
- [ ] **Step 2: Run** `flutter test test/permaisuri_test.dart` — Expected: FAIL (types undefined).
- [ ] **Step 3: Implement** the interfaces in `queens_logic.dart`. Undo history = list of mark-list snapshots.
- [ ] **Step 4: Run** `flutter test test/permaisuri_test.dart` — Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/games/permaisuri test/permaisuri_test.dart && git commit -m "Add Permaisuri rules"`

---

### Task 2: Exact solver, human-style solver and hints

**Files:**
- Create: `lib/games/permaisuri/queens_solver.dart`
- Test: `test/permaisuri_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `int countSolutions(QueensPuzzle p, {int limit = 2})`; `List<int>? solveExact(QueensPuzzle p)` (queen cells, ascending).
  - `typedef HumanStep = ({int tier, Set<int> queens, Set<int> crosses, String reason});`
  - One function per step kind, each `HumanStep? f(QueensPuzzle p, Set<int> queens, Set<int> crosses)`, returning the first instance in the scan order given, settling only squares that are still open (not a queen, not crossed):
    - `stepQueenRules` (tier 1): first queen (ascending) whose row, column, region or neighbours still have open squares → crosses = those squares. Reason e.g. `The queen in row 2 rules out its row, column, colour and neighbours.`
    - `stepLastSquare` (tier 1): rows, then columns, then regions (each ascending) with no queen and exactly one open square → queens = {that square}. Reason names the line or colour.
    - `stepLineLock` (tier 2): regions confined to one row, then regions confined to one column, then rows whose open squares lie in one region, then columns likewise (each ascending; only lines/regions without a queen) → crosses = the other open squares of that row/column/region. Reason e.g. `The orange region fits only in row 3, so no other square in row 3 can hold a queen.`
    - `stepTouchOut` (tier 3): first open square (reading order) where a queen would leave some queen-less row, column or region with no open square → crosses = {that square}.
    - `stepGroups` (tier 4): for k = 2..N−1, k queen-less regions whose open squares lie within the same k rows (then columns), then k rows (then columns) whose open squares lie within the same k regions; combinations in ascending order → crosses = the other open squares in those rows/columns (or regions). Skip if it would settle nothing.
    - `stepWhatIf` (tier 5): first open square (reading order) such that adding a queen there and repeatedly applying tiers 1–4 reaches a clash or a queen-less row/column/region with no open square → crosses = {that square}.
  - `HumanStep? nextStep(QueensPuzzle p, Set<int> queens, Set<int> crosses, {int maxTier = 5})` — tries the functions in the order above, skipping tiers above `maxTier`.
  - `({bool solved, int hardest, int hardSteps}) rateQueens(QueensPuzzle p, {int maxTier = 5})` — applies `nextStep` from empty until solved or stuck; `hardest` = highest tier used, `hardSteps` = steps of that tier.
  - `enum QueensHintKind { wrongQueen, hiddenQueen, step }`; `typedef QueensHint = ({QueensHintKind kind, Set<int> cells, String text});`
  - `QueensHint? queensHint(QueensPuzzle p, List<int> solution, List<Mark> marks)` — first wrong queen (reading order), else first cross on an answer square, else `nextStep` from the marks (cells = queens ∪ crosses of the step, text = reason), else null.

- [ ] **Step 1: Write the failing tests**, group `'Permaisuri solver'` (boards checked by brute force):
  - `'counts answers'`: fixture → 1, `solveExact == [1, 8, 10, 19, 22]`; `QueensPuzzle.parse(['aaaaa', 'bbaad', 'cccad', 'ecedd', 'eeeee'])` → 2.
  - `'last square: a one-square colour is a queen'`: fixture, empty knowledge → `nextStep` is tier 1, `queens == {1}`, reason contains `orange`.
  - `'a placed queen rules out its row, column, colour and neighbours'`: fixture, queens `{1}` → `stepQueenRules` crosses `== {0, 2, 3, 4, 6, 11, 16, 21, 5, 7}` (row 1, column 2, the 8 neighbours; region orange has only cell 1).
  - `'line lock'`: two-answer board, empty knowledge → `stepLineLock` crosses `== {7, 8, 9}` (orange = region 1 lies only in row 2); `nextStep(maxTier: 1)` is null.
  - `'touch-out'`: `QueensPuzzle.parse(['aabb', 'cabb', 'ccdd', 'ccdd'])` → `nextStep(maxTier: 2)` null; `stepTouchOut` crosses `== {2}` (a queen at 2 empties region a).
  - `'groups'`: `QueensPuzzle.parse(['aabc', 'abbc', 'cccd', 'cddd'])` → `stepGroups` crosses `== {3, 7}` (regions a and b fill rows 1–2).
  - `'what-if only rules out squares that cannot hold a queen'`: on the fixture, repeatedly call `stepWhatIf` (adding each returned square to the crosses) until null; no returned square is in `[1, 8, 10, 19, 22]`, and at least one square was returned. The same property is checked on generated boards in Task 3's "generated levels" test (every replayed step is sound against `solution`).
  - `'every step is sound on the fixture, and rating finishes it'`: replay `nextStep` from empty: every queen is in the answer, every cross is not; `rateQueens(fixture).solved` true.
  - `'hint: wrong queen first, then a cross over the answer, then the next step'`: marks with a queen on 0 and a cross on 1 → `wrongQueen`, cells `{0}`, text `This queen can't be right. Undo it?`; only the cross on 1 → `hiddenQueen`, cells `{1}`; empty marks → `step`, cells `{1}`; all five answer queens placed → null.
- [ ] **Step 2: Run** `flutter test test/permaisuri_test.dart` — Expected: FAIL (functions undefined).
- [ ] **Step 3: Implement** in `queens_solver.dart`. Exact solver: row-by-row backtracking with column/region/neighbour checks, stopping at `limit`.
- [ ] **Step 4: Run** — Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/games/permaisuri test/permaisuri_test.dart && git commit -m "Add Permaisuri solvers and hints"`

---

### Task 3: Level maker

**Files:**
- Create: `lib/games/permaisuri/queens_level.dart`
- Test: `test/permaisuri_test.dart`

**Interfaces:**
- Consumes: Tasks 1–2.
- Produces:
  - `({int size, int minTier, int maxTier}) queensSpec(int level)` per Global Constraints.
  - `Duration queensBudget(int level, {required bool web})`.
  - `class QueensLevel { const QueensLevel(this.puzzle, this.solution, this.hardest, this.hardSteps); final QueensPuzzle puzzle; final List<int> solution; final int hardest; final int hardSteps; QueensBoard board(); }`
  - `QueensLevel generateQueens(int level, Random rng, {required Duration budget, Duration Function()? elapsed})`; `QueensLevel generateQueensIsolate((int, int, bool) args)` (level, seed, web).
  - `int queensStars(int hintsUsed)`.
- Generator: random non-touching permutation of queens; grow regions from them by random flood fill (each step: a random unassigned square next to a region joins it); if `countSolutions != 1`, up to 30 times move one random non-queen border square to a neighbouring region (keeping both regions connected) and recheck, else start over; rate with `rateQueens`; keep if `solved`. Prefer tier in band, then higher `hardest`, then more `hardSteps`; return as soon as `hardest == maxTier` and in band, else best in band when the budget ends; if none in band by 4× budget, the best solved board of the right size.

- [ ] **Step 1: Write the failing tests**, group `'Permaisuri levels'`:
  - `'stars by hints'`: `queensStars(0) == 3`, `(1) == 2`, `(2) == 1`.
  - `'generated levels follow the rules'`: levels `[1, 4, 9, 16, 26]` with `Random(level)` and a 4 s budget: size per spec; exactly N regions, each connected (flood fill in the test); `countSolutions == 1`; `solution` == `solveExact`; `rateQueens` solved; `hardest` within `[minTier, maxTier]`; `board().marks` all empty; replaying `nextStep` from empty, every queen is in `solution` and every cross is not.
  - `'later levels need harder steps'`: mean `hardest` over 3 seeds at level 26 > at level 4.
  - `'past its deadline it still returns a one-answer board'`: level 9, budget zero, `elapsed: () => Duration(hours: 1)`, 5 seeds → `countSolutions == 1` and rating solved.
- [ ] **Step 2: Run** — Expected: FAIL (undefined).
- [ ] **Step 3: Implement** in `queens_level.dart`.
- [ ] **Step 4: Run** — Expected: PASS; then time `generateQueensIsolate((level, seed, true))` for levels 16 and 26 over 10 seeds in a throwaway test and keep the worst under ~400 ms (cap the what-if tier's work on web if not), and record the numbers in the ledger.
- [ ] **Step 5: Commit** `git add lib/games/permaisuri test/permaisuri_test.dart && git commit -m "Add Permaisuri level maker"`

---

### Task 4: The game screen

**Files:**
- Create: `lib/games/permaisuri/permaisuri_game.dart`
- Test: `test/permaisuri_test.dart`

**Interfaces:**
- Consumes: Tasks 1–3; `TextButtonComponent` (potion_sort), `HighScores`, `MiniGame`, `Burst`, `Sfx`.
- Produces: `class PermaisuriGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> { PermaisuriGame({Future<QueensLevel> Function(int level)? makeLevel}); ValueNotifier<String> status; int level; QueensLevel? current; QueensBoard? board; int hintsUsed; QueensHint? hint; bool get busy; Vector2 cellCenter(int cell); Future<void> loadLevel(); void tapCell(int cell); void undo(); void restartLevel(); void showHint(); void resetGame(); }`

- [ ] **Step 1: Write the failing tests**, group `'Permaisuri game'`, fixed level `QueensLevel(fixture, [1, 8, 10, 19, 22], 1, 1)`, `SharedPreferences.setMockInitialValues({})` per test:
  - `'starts with the status pill'`: `Level 1 · 5×5 · Hints 0`.
  - `'placing the answer scores, saves, and moves on'`: tap each answer cell twice → `score.value == 40`, `busy` true; `tapCell(0); undo(); restartLevel(); showHint()` change nothing; best `permaisuri == 40`, progress level 2 / score 40; `update(2)` + `loadLevel()` → level 2.
  - `'clashing queens are listed'`: tap 0 twice and 6 twice → `board!.clashes == {0, 6}`.
  - `'a step hint counts and costs a star; a wrong-mark hint is free'`: queen on 0 → `showHint()` → `hint!.kind == wrongQueen`, `hintsUsed == 0`, status `Hints 0`; `undo()`; `showHint()` → `step`, `hintsUsed == 1`, status `Level 1 · 5×5 · Hints 1`; `restartLevel()` keeps `hintsUsed == 1`; solve → `score.value == 30`.
  - `'a drag paints crosses in one undo'`: drag from cell 0 across to cell 3 (start event at `cellCenter(0)`, update by 3 cells right) → crosses `{0, 1, 2, 3}`; `undo()` → none. Second finger ignored (as Robot Pantul's test).
  - `'input is ignored while loading or clearing'`: solve, then `tapCell(5)`, a drag, `showHint()` → marks unchanged; during the `Completer`-held next load the same.
  - Copy Robot Pantul's resume, pause-menu restart, cleared-while-loading, failed-load-retry and stale-result tests with this game's keys and texts.
- [ ] **Step 2: Run** — Expected: FAIL (game undefined).
- [ ] **Step 3: Implement.**
  - View 420×760, background `0xFF1F1B2E`; board 360 wide centred, top −250; cell = `360 / size`. Buttons Undo / Restart / Hint at y 320.
  - Loading, look-ahead, failed load, progress, `resetGame`: copy Robot Pantul's. Default maker `compute(generateQueensIsolate, (level, seed, kIsWeb))`.
  - `tapCell`: ignored when busy; `board.tap`; clear hint; `Sfx.tap`; if solved → `_levelDone` (stars `queensStars(hintsUsed)`, score, best, progress, crowns glow + bursts, 1.6 s pause). `Sfx.error` when the tap creates a new clash.
  - Drag: first pointer only; on start record the cell; when the finger enters a different cell, `board.strokeStart(first)` then `strokeOver` for each new cell; `strokeEnd` on end/cancel. A drag that never leaves its cell does nothing (the tap handles it). `onTapUp` → `tapCell` unless a stroke happened.
  - `showHint`: ignored when busy or solved; `queensHint(...)`; null → `Sfx.error`; `step` → `hintsUsed++`; show for 4 s or until the next mark; text replaces the prompt; outline `cells` (red outline for wrong marks, yellow for steps).
  - Draw: regions in `regionColors` (9 soft colours matching `regionNames`), thick dark borders where neighbouring cells differ in region, thin lines otherwise; crosses as grey ✕; queens as a gold crown, red when in `clashes`; prompt/hint text under the board; stars during the clear pause.
- [ ] **Step 4: Run** `flutter test test/permaisuri_test.dart` — Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/games/permaisuri test/permaisuri_test.dart && git commit -m "Add the Permaisuri game screen"`

---

### Task 5: Put it on the Games tab

**Files:**
- Modify: `lib/ui/home_screen.dart` (import; new `_Entry` right after Robot Pantul's)
- Test: `test/permaisuri_test.dart`

- [ ] **Step 1: Write the failing test** `'Permaisuri is on the Games tab'` — same as Robot Pantul's.
- [ ] **Step 2: Run** — Expected: FAIL (`Bad state: No element`).
- [ ] **Step 3: Add the entry:** title `'Permaisuri'`, subtitle `'One queen in every row, column and colour. No two may touch. Pure logic, no guessing!'`, icon `Icons.workspace_premium`, colors `[Color(0xFFFFB300), Color(0xFF1F1B2E)]`, scoreKey `'permaisuri'`, howToPlay `'Tap a square for ✕, tap again for a queen'`, tips `['Mark ✕ where a queen can't go.', 'A colour stuck in one row owns that row.', 'No hints earns 3 stars.']`, build with `StatusPill(game.status)`.
- [ ] **Step 4: Run** `flutter test test/permaisuri_test.dart && flutter analyze && flutter test` — Expected: all pass; analyzer shows only the 3 known infos.
- [ ] **Step 5: Commit** `git add lib/ui/home_screen.dart test/permaisuri_test.dart && git commit -m "Add Permaisuri to the Games tab"`
