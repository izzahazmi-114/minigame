# Robot Pantul Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Robot Pantul, a sliding-robot puzzle with endless generated, tricky levels, fewest-moves stars, undo, restart, hint and saved progress.

**Architecture:** Pure Dart rules, solver, trickiness score and generator in `pantul_logic.dart` (no Flame imports). A Flame `RobotPantulGame` with `MiniGame` draws the board, takes swipes/taps/keys and gets levels from an injectable level maker (default `compute`), copying Tolak Kotak's loading, look-ahead, failed-load and saved-progress code. Registered on the Games tab after Tolak Kotak.

**Tech Stack:** Flutter, Flame (`TapCallbacks`, `DragCallbacks`, `KeyboardEvents`), `flutter_test` / `flame_test`, `shared_preferences`.

**Spec:** `docs/superpowers/specs/2026-12-04-robot-pantul-design.md`

## Global Constraints

- Reuse `Dir` from `lib/games/tolak_kotak/kotak_logic.dart` (import it; don't redefine).
- Cells are ints `r * size + c` on a square board, size 6–8. No outer wall ring: the board edge stops robots.
- Edge walls are stored per cell as a set of blocked directions and always added on both sides (`(cell, right)` also blocks `(cell + 1, left)`). Blocks are whole cells no robot can enter.
- Robots are a `List<int>` of cells; index 0 is the target robot. Robots never share a cell.
- A move slides one robot until the next step would cross an edge wall, enter a block, leave the board or hit a robot. Zero distance = not a move (no count, no undo entry).
- Win only when robot 0 *stops* on the goal.
- Stars: moves ≤ fewest → 3; ≤ fewest + 2 → 2; else 1. Hint used → 1.
- Score per level: `10 × level + 10 × stars`; best saved under `robot_pantul` whenever it grows.
- Progress keys: `robot_pantul_progress_level`, `robot_pantul_progress_score`; the pause menu's Restart (`resetGame`) forgets them and starts at level 1.
- State keys: arithmetic base-64 (`sum robots[i] * 64^i`), web-safe (no bit shifts past 32 bits).
- Budgets: 2000 ms native (4000 ms for level 16+), 300 ms on web.
- Status pill: `Level 3 · Moves 4 · Target 6`. Loading: `Building the board…`. Failed load: `Could not build the board. Tap Restart.`
- Prompt under the board: `Swipe a robot · tap to pick one`.

## Review Focus

1. Swiping a robot straight into an adjacent wall, block, edge or robot → nothing moves, Moves unchanged, Undo has nothing new (Task 1 + Task 3 tests).
2. Target slides *over* the goal without stopping → not solved (Task 1).
3. A helper stopping on the goal → not solved, and the target can still later stop on it after the helper leaves (Task 1).
4. Any input (swipe, tap, key, buttons) while a robot is sliding, during the level-clear pause, or while loading → ignored (Task 3).
5. Hint when the solver hits its cap or the level is already being cleared → `hint` null, `hintUsed` stays false, no star loss (Task 3).

---

### Task 1: Board rules

**Files:**
- Create: `lib/games/robot_pantul/pantul_logic.dart`
- Test: `test/robot_pantul_test.dart`

**Interfaces:**
- Consumes: `Dir` from `kotak_logic.dart`.
- Produces:
  - `class PantulGrid { PantulGrid({required int size, required Set<int> blocks, required Map<int, Set<Dir>> walls, required int goal}); final int size; final Set<int> blocks; final int goal; bool blocked(int cell, Dir d); int? neighbour(int cell, Dir d); }` — `blocked` is true for an edge wall on that side or the board edge.
  - `typedef PantulMove = ({int robot, Dir dir});`
  - `int slideEnd(PantulGrid grid, List<int> robots, int robot, Dir d)` — returns the stop cell (equal to the start cell when it can't move).
  - `class PantulBoard { PantulBoard(PantulGrid grid, List<int> robots); factory PantulBoard.parse(List<String> rows, {Set<(int, Dir)> walls = const {}}); final PantulGrid grid; List<int> get robots; int get moves; bool get solved; bool move(int robot, Dir d); bool undo(); void restart(); }` — `move` returns false (and changes nothing) for a zero-distance slide.
  - `int pantulKey(List<int> robots)`.
  - `int pantulStars(int moves, int fewest, {required bool hintUsed})`.
- Parse format: one string per row, all the same length (= size, must be square). `.` floor, `#` block, `*` goal, `0` target robot, `1`–`3` helpers, `@` target robot already on the goal. `walls` lists `(cell, dir)`; each is added on both sides.

- [ ] **Step 1: Write the failing tests**, group `'Robot Pantul rules'`:
  - `'a robot slides to the board edge'`: `parse(['0...', '....', '....', '...*'])`; `move(0, Dir.right)` → true, `robots[0] == 3`, `moves == 1`.
  - `'a robot stops before a block and before another robot'`: `parse(['0.#.', '....', '1...', '...*'])`; `move(0, Dir.right)` → `robots[0] == 1`; `move(0, Dir.left)` → 0; `move(0, Dir.down)` → `robots[0] == 4` (stops above robot 1 at 8).
  - `'an edge wall stops a robot from both sides'`: `parse(['0...', '....', '....', '1..*'], walls: {(1, Dir.right)})`; `move(0, Dir.right)` → `robots[0] == 1`. `parse(['...0', '....', '....', '1..*'], walls: {(1, Dir.right)})`; `move(0, Dir.left)` → `robots[0] == 2`.
  - `'a move that goes nowhere is not counted'`: robot against the left edge, `move(0, Dir.left)` → false, `moves == 0`, `undo()` → false.
  - `'sliding over the goal does not win; stopping on it does'`: `parse(['0.*.', '....', '....', '....'])`; `move(0, Dir.right)` → `robots[0] == 3`, `solved` false; `parse(['0.*#', ...])` → stops on 2, `solved` true.
  - `'a helper on the goal does not win'`: `parse(['1.*#', '0...', '....', '....'])`; `move(1, Dir.right)` → `robots[1] == 2`, `solved` false.
  - `'undo and restart'`: two moves, `undo()` → back one, `moves == 1`; `restart()` → start robots, `moves == 0`.
  - `'stars'`: `pantulStars(5, 5, hintUsed: false) == 3`; `(7, 5) == 2`; `(8, 5) == 1`; `(5, 5, hintUsed: true) == 1`.
  - `'keys are unique per position'`: `pantulKey([0, 1]) != pantulKey([1, 0])`.

- [ ] **Step 2: Run** `flutter test test/robot_pantul_test.dart` — Expected: FAIL (file/types undefined).
- [ ] **Step 3: Implement** the interfaces above in `pantul_logic.dart`. History for undo is a list of robot-list snapshots.
- [ ] **Step 4: Run** `flutter test test/robot_pantul_test.dart` — Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/games/robot_pantul test/robot_pantul_test.dart && git commit -m "Add Robot Pantul rules"`

---

### Task 2: Solver, trickiness and level maker

**Files:**
- Modify: `lib/games/robot_pantul/pantul_logic.dart`
- Test: `test/robot_pantul_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `List<PantulMove>? solvePantul(PantulGrid grid, List<int> robots, {int maxStates = 300000, int maxDepth = 14})` — BFS forward; returns one shortest solution (empty list if already solved), null if unsolvable or a cap is hit. When expanding a state, try the robot that made the last move first, so ties prefer fewer robot switches.
  - `bool targetAloneCanWin(PantulGrid grid, List<int> robots)` — BFS over robot 0's cell only, helpers fixed.
  - `typedef Trickiness = ({int helperMoves, int switches, int nearMisses});`
  - `Trickiness pantulTrickiness(PantulGrid grid, List<int> robots, List<PantulMove> solution)` — near misses: single moves of robot 0 from the start that end in the goal's row or column (not on it) where `solvePantul` from there is null or not shorter than `solution.length - 1`.
  - `int pantulTrickScore(Trickiness t) => 4 * t.helperMoves + 2 * t.switches + t.nearMisses;`
  - `({int size, int robots, int blocks, int walls, int minMoves, int maxMoves, int target, bool needHelper}) pantulSpec(int level)` with: 1–3 → 6, 2 robots, 2–4 moves, target 0, no helper rule; 4–8 → 7, 3, 4–6, target `8 + 2 × (level − 4)`, helper; 9–15 → 8, 3, 5–8, target `14 + 2 × (level − 9)`, helper; 16+ → 8, 4, 6–10, target `min(26 + 2 × (level − 16), 40)`, helper. Blocks `size ~/ 3`, edge walls `size * size ~/ 5`.
  - `Duration pantulBudget(int level, {required bool web})` per Global Constraints.
  - `class PantulLevel { const PantulLevel(this.grid, this.robots, this.fewest, [this.tricky = 0]); final PantulGrid grid; final List<int> robots; final int fewest; final int tricky; PantulBoard board(); }` — `board()` returns a fresh board each call.
  - `PantulLevel generatePantul(int level, Random rng, {required Duration budget})` and `PantulLevel generatePantulIsolate((int, int, bool) args)` (level, seed, web).
- Generator: random grid per spec (no walls on the outside of the board; don't wall off a cell on all four sides), goal on a floor cell, robots on distinct floor cells not on the goal; solve; keep candidates with `minMoves ≤ fewest ≤ maxMoves` and (when `needHelper`) `!targetAloneCanWin`; score; stop as soon as one reaches `target`; otherwise return the best scored when the budget ends. If nothing valid was found by then, keep trying past the budget until one valid candidate exists, preferring band + helper rule, then any solvable, not-already-solved board.

- [ ] **Step 1: Write the failing tests**, group `'Robot Pantul solver and levels'`:
  - `'solves a target-only board in the fewest moves'`: `parse(['0..#', '....', '....', '..*.'])` → `solvePantul` is `[(robot: 0, dir: right), (robot: 0, dir: down)]` (right stops at 2 before the block, down slides to 14 = goal); `targetAloneCanWin` true.
  - `'needs a helper as a stopper'`: `parse(['..0..', '.....', '..*..', '1..#.', '.....'])`: `targetAloneCanWin` false; `solvePantul` == `[(robot: 1, dir: right), (robot: 0, dir: down)]` (helper stops at 17 before the block; target stops on 12 above it). *(Checked by brute force.)*
  - `'already solved returns an empty list; unsolvable returns null'`: `parse(['@...', '....', '....', '....'])` → `[]`; `parse(['0.#.', '.#*#', '..#.', '....'])` (goal boxed in by blocks) → null.
  - `'trickiness counts helper moves, switches and near misses'`: on the helper board, `(helperMoves: 1, switches: 1, nearMisses: 1)` (the near miss: target down slides past the goal to 22).
  - `'generated levels follow the rules'`: for levels `[1, 2, 5, 10, 16]`, with `Random(level)` and a 4 s budget: board size matches spec, robots distinct and not on blocks, robot 0 not on the goal, `solvePantul` length == `fewest`, `fewest` within the band, and for level ≥ 4 `targetAloneCanWin` false.
  - `'later levels are trickier on average'`: mean `tricky` of 4 seeds at level 16 > mean at level 4.
- [ ] **Step 2: Run** `flutter test test/robot_pantul_test.dart` — Expected: FAIL (functions undefined).
- [ ] **Step 3: Implement** the interfaces above. Use `pantulKey` for the visited set; parent map for path recovery.
- [ ] **Step 4: Run** `flutter test test/robot_pantul_test.dart` — Expected: PASS (generator tests within ~30 s total).
- [ ] **Step 5: Commit** `git add lib/games/robot_pantul test/robot_pantul_test.dart && git commit -m "Add Robot Pantul solver and level maker"`

---

### Task 3: The game screen

**Files:**
- Create: `lib/games/robot_pantul/robot_pantul_game.dart`
- Test: `test/robot_pantul_test.dart`

**Interfaces:**
- Consumes: Tasks 1–2; `TextButtonComponent` (from `potion_sort_game.dart`, as Tolak Kotak does); `HighScores`; `MiniGame`; `Burst`; `Sfx`; Tolak Kotak's `testWithGame` test setup.
- Produces: `class RobotPantulGame extends FlameGame with TapCallbacks, DragCallbacks, KeyboardEvents, MiniGame<World> { RobotPantulGame({Future<PantulLevel> Function(int level)? makeLevel}); ValueNotifier<String> status; int level; PantulLevel? current; PantulBoard? board; int selected; bool hintUsed; PantulMove? hint; bool get busy; Future<void> loadLevel(); void select(int robot); void move(Dir d); void moveRobot(int robot, Dir d); void tapCell(int cell); void undo(); void restartLevel(); void showHint(); void resetGame(); }`

- [ ] **Step 1: Write the failing tests**, group `'Robot Pantul game'`, fixed level `PantulLevel(grid, robots, 1)` from `parse(['0.*#', '....', '1...', '....'])` (one move: target right), injected with `makeLevel: (l) async => fixed()`; `SharedPreferences.setMockInitialValues({})` per test:
  - `'starts level 1 with the status pill and the target selected'`: `status.value == 'Level 1 · Moves 0 · Target 1'`, `selected == 0`.
  - `'a solving move scores, saves best and progress, and moves on'`: `move(Dir.right)` → `score.value == 40`, `busy` true; `undo(); restartLevel(); showHint(); move(Dir.left); select(1)` change nothing; after a zero-delay wait best `robot_pantul == 40`, `robot_pantul_progress_level == 2`, `_score == 40`; `update(3)` then `loadLevel()` → `level == 2`.
  - `'a blocked swipe is not a move'`: `moveRobot(0, Dir.left)` → status still `Moves 0`, `busy` false.
  - `'input is ignored while a robot slides'`: `select(1); move(Dir.right)` → `busy` true; `move(Dir.down)` ignored; `update(1)` → `busy` false; `robots[1] == 11`.
  - `'tapping a robot selects it; tapping floor does not'`: `tapCell(8)` → `selected == 1`; `tapCell(5)` → `selected == 1`.
  - `'hint points at the move and caps stars'`: `showHint()` → `hint == (robot: 0, dir: Dir.right)`; `move(Dir.right)` → `score.value == 20`.
  - `'hint with no solution changes nothing'`: level where `solvePantul` is null (cap hit or unsolvable fixture) → `hint` null, `hintUsed` false.
  - `'resumes saved progress; pause-menu restart forgets it'`: copy Tolak Kotak's two progress tests with these keys and level 12 / score 500.
  - `'the finished board is cleared while the next level loads'`, `'after a failed load, Restart tries the same level again'`, `'a second finger does not take over a swipe'`: copy Tolak Kotak's with this game's names and texts.
  - `'swiping on a robot moves that robot'`: drag starting on robot 1's cell going right → `selected == 1`, `robots[1] == 11`.
- [ ] **Step 2: Run** `flutter test test/robot_pantul_test.dart` — Expected: FAIL (game undefined).
- [ ] **Step 3: Implement.**
  - View 420×760, background `0xFF2E3440`; board centred above the buttons, cell = `360 / grid.size`. Buttons Undo / Restart / Hint at y 320 like Tolak Kotak.
  - Loading, look-ahead, failed load, progress save/resume and `resetGame`: copy Tolak Kotak's, with this game's keys and texts. Default maker `compute(generatePantulIsolate, (level, seed, kIsWeb))`.
  - `moveRobot`: ignored when busy; `board.move`; on false → `Sfx.thud` + small bump, nothing else; on true → selected = robot, clear hint, start slide animation (≈0.15 s per tile, max 0.6 s; `busy` while sliding), `Sfx.slide`, status update; if solved → stars via `pantulStars`, `addScore(10 × level + 10 × stars)`, save best and progress (next level), spin the target + bursts, 1.6 s pause, next level. `move(d)` = `moveRobot(selected, d)`.
  - Swipe: on drag start record the pointer id and the cell under it; the first drag over 26 units picks the direction (larger axis); if the start cell has a robot, move that robot, else the selected one. One move per swipe. Only the first pointer counts. Keys on `KeyDownEvent`: arrows/WASD → `move`; `1`–`4` → `select(n − 1)` if that robot exists; Tab → next robot.
  - `tapCell`: robot there → `select`; otherwise nothing. `select` ignored when busy. Selection resets to 0 on each level load and restart.
  - `showHint`: ignored when busy; `solvePantul` from current robots; null → nothing; else `hintUsed = true`, `hint = first`, ring that robot and draw the arrow for 1.5 s.
  - Draw: light tiles, dark blocks, thick bars on edge walls, goal as a star square in the target's colour; robots as round toys (red target with a star, then blue, green, yellow) with their number on top; selected robot gets a glowing ring; stars during the clear pause, otherwise the prompt text.
- [ ] **Step 4: Run** `flutter test test/robot_pantul_test.dart` — Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/games/robot_pantul test/robot_pantul_test.dart && git commit -m "Add the Robot Pantul game screen"`

---

### Task 4: Put it on the Games tab

**Files:**
- Modify: `lib/ui/home_screen.dart` (import; new `_Entry` right after Tolak Kotak's)
- Test: `test/robot_pantul_test.dart`

- [ ] **Step 1: Write the failing test** `'Robot Pantul is on the Games tab'` — same as Tolak Kotak's, finding `'Robot Pantul'`.
- [ ] **Step 2: Run** — Expected: FAIL (`Bad state: No element`).
- [ ] **Step 3: Add the entry:** title `'Robot Pantul'`, subtitle `'Robots slide until they hit something. Get the star robot onto the star. Use the others as stoppers!'`, icon `Icons.smart_toy`, colors `[Color(0xFFE57373), Color(0xFF2E3440)]`, scoreKey `'robot_pantul'`, howToPlay `'Swipe a robot to send it sliding'`, tips `['Robots only stop at walls or other robots.', 'Park a helper robot to make a stopper.', 'Fewest moves earns 3 stars.']`, build with `StatusPill(game.status)`.
- [ ] **Step 4: Run** `flutter test test/robot_pantul_test.dart && flutter analyze && flutter test` — Expected: all pass; analyzer shows no new issues.
- [ ] **Step 5: Commit** `git add lib/ui/home_screen.dart test/robot_pantul_test.dart && git commit -m "Add Robot Pantul to the Games tab"`
