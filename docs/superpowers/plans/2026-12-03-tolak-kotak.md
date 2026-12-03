# Tolak Kotak Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Tolak Kotak, a crate-pushing puzzle with endless generated levels, fewest-pushes stars, tap-to-walk, undo by push, restart and hint.

**Architecture:** Pure Dart rules + solver + reverse-pull generator in `kotak_logic.dart` (no Flame imports). A Flame `TolakKotakGame` with `MiniGame` draws the storeroom, takes swipes/keys/taps, and gets levels from an injectable level maker (default `compute`), copying Jalan Sesak's loading pattern (request id, look-ahead, failed-load retry, web budget). Registered in the Games tab after Jalan Sesak.

**Tech Stack:** Flutter, Flame (`TapCallbacks`, `DragCallbacks`, `KeyboardEvents`), `flutter_test` / `flame_test`.

**Spec:** `docs/superpowers/specs/2026-12-03-tolak-kotak-design.md`

## Global Constraints

- Grid cells are ints `r * width + c`; the room's outer ring is always wall.
- Rules: step onto floor/goal; stepping into a crate pushes it one square if the square beyond is floor/goal with no crate. No pulling, no double pushes.
- Solved when every crate is on a goal. Crates count == goals count.
- Stars by pushes: ≤ fewest → 3; ≤ fewest + 3 → 2; else 1. Hint used → at most 1. (Reuse `starsFor` from `lib/games/jalan_sesak/jam_logic.dart`.)
- Score per level: `10 × level + 10 × stars`; best saved under `tolak_kotak` whenever it grows. Run starts at level 1.
- Difficulty (inside-wall size, crates, fewest pushes): 1–3 → 6, 2, 4–8; 4–8 → 7, 2 on odd/3 on even levels, 9–15; 9–15 → 8, 3, 16–25; 16+ → 9, 3 on odd/4 on even levels, 26–80.
- Budgets: 3000 ms (6000 ms for 16+) native; 300 ms on web.
- Status pill: `Level 3 · Pushes 4 · Target 6`. Loading: `Stacking crates…`. Failed load: `Could not stack the crates. Tap Restart.`
- Stuck note text: `Stuck! Undo?`
- State keys: arithmetic base-128 encoding only (web-safe).

## Review Focus

1. Swipe into a wall or into two crates in a row → nothing moves, no step or push counted (Task 1 tests).
2. Tap on a wall, a crate, an unreachable square, or the porter's own square → no movement, no crash (Task 1 `pathTo` tests; Task 3 tap test).
3. Undo right after walking (no push since) → takes back the last push, not just the walk; Undo with no pushes → nothing (Task 1).
4. Input during level-clear pause or loading (swipe, key, tap, buttons) → ignored (Task 3).
5. Corner-stuck detection must not fire for a crate sitting on a goal in a corner (Task 1).

---

### Task 1: Room rules and walking

**Files:**
- Create: `lib/games/tolak_kotak/kotak_logic.dart`
- Test: `test/tolak_kotak_test.dart`

**Interfaces:**
- Produces:
  - `enum Dir { up, down, left, right }` with `int dr`, `int dc`, `Dir get opposite`.
  - `class KotakRoom { const KotakRoom({required int width, required int height, required Set<int> walls, required Set<int> goals}); int width, height; Set<int> walls, goals; bool isWall(int cell); int? neighbour(int cell, Dir d) /* null off-grid */; static KotakRoom parse(List<String> rows) }` — `parse` also returns crates/player via `KotakBoard.parse`.
  - `class KotakBoard { KotakBoard(KotakRoom room, Set<int> crates, int player); static KotakBoard parse(List<String> rows); KotakRoom room; Set<int> get crates; int get player; int get pushes; int get steps; bool get isSolved; bool get canUndo; StepResult step(Dir d); List<Dir>? pathTo(int cell); bool walkTo(int cell); void undo(); void restart(); bool get hasStuckCrate; }`
  - `enum StepResult { blocked, walked, pushed }`
  - Map characters for `parse`: `#` wall, `.` goal, `$` crate, `*` crate on goal, `@` porter, `+` porter on goal, space floor.

- [ ] **Step 1: Write the failing tests**, group `'Tolak Kotak rules'`:

```dart
KotakBoard small() => KotakBoard.parse([
  '#######',
  '#     #',
  '# @\$ .#',
  '#  \$  #',
  '#   . #',
  '#######',
]);

test('parse reads the room', () {
  final b = small();
  expect(b.room.width, 7);
  expect(b.room.height, 6);
  expect(b.player, 2 * 7 + 2);
  expect(b.crates, {2 * 7 + 3, 3 * 7 + 3});
  expect(b.room.goals, {2 * 7 + 5, 4 * 7 + 4});
});
test('walking, pushing and blocked moves', () {
  final b = small();
  expect(b.step(Dir.up), StepResult.walked);
  expect(b.step(Dir.down), StepResult.walked);
  expect(b.step(Dir.right), StepResult.pushed);       // crate to (2,4)
  expect(b.crates.contains(2 * 7 + 4), isTrue);
  expect(b.pushes, 1);
  expect(b.steps, 3);
  final two = KotakBoard.parse(['######', '#@\$\$ #', '######']);
  expect(two.step(Dir.right), StepResult.blocked);     // two crates in a row
  expect(two.steps, 0);
  final wall = KotakBoard.parse(['####', '#@\$#', '####']);
  expect(wall.step(Dir.right), StepResult.blocked);    // crate against wall
  expect(wall.step(Dir.up), StepResult.blocked);       // wall
});
test('solved when every crate is on a goal', () {
  final b = KotakBoard.parse(['#####', '#@\$.#', '#####']);
  expect(b.isSolved, isFalse);
  b.step(Dir.right);
  expect(b.isSolved, isTrue);
});
test('pathTo walks around crates and never pushes', () {
  final b = small();
  final target = 4 * 7 + 5;
  final path = b.pathTo(target)!;
  expect(path.length, 5);                              // shortest
  expect(b.walkTo(target), isTrue);
  expect(b.player, target);
  expect(b.pushes, 0);
  expect(b.pathTo(0), isNull);                         // wall
  expect(b.pathTo(2 * 7 + 3), isNull);                 // crate
  expect(b.walkTo(b.player), isFalse);                 // already there
});
test('undo takes back the last push and the walking before it', () {
  final b = small();
  b.step(Dir.up);
  expect(b.canUndo, isFalse);
  b.undo();
  expect(b.player, 1 * 7 + 2);                         // no push yet: nothing
  b.step(Dir.down);
  b.step(Dir.right);                                   // push 1
  b.step(Dir.up);                                      // walk after
  b.undo();
  expect(b.pushes, 0);
  expect(b.player, 2 * 7 + 2);                         // back to the start
  expect(b.crates, {2 * 7 + 3, 3 * 7 + 3});
  b.step(Dir.right);
  b.restart();
  expect(b.pushes, 0);
  expect(b.canUndo, isFalse);
});
test('stuck crate in a corner, but not on a goal', () {
  expect(KotakBoard.parse(['#####', '#\$  #', '# @.#', '#####']).hasStuckCrate, isTrue);
  expect(KotakBoard.parse(['#####', '#*  #', '# @ #', '#####']).hasStuckCrate, isFalse);
});
```

- [ ] **Step 2: Run** `flutter test test/tolak_kotak_test.dart` — Expected: FAIL (library not found).

- [ ] **Step 3: Implement.** Undo history = list of snapshots `(crates, player, steps)` taken *after* each push, starting with the initial position; `pushes == snapshots.length - 1`; `undo()` drops the last snapshot and restores the new last one. `hasStuckCrate`: some crate not on a goal with a wall on one vertical side and one horizontal side.

- [ ] **Step 4: Run** — Expected: PASS.

- [ ] **Step 5: Commit** `git add lib/games/tolak_kotak test/tolak_kotak_test.dart && git commit -m "Add Tolak Kotak room rules"`

---

### Task 2: Solver and level maker

**Files:**
- Modify: `lib/games/tolak_kotak/kotak_logic.dart`
- Test: `test/tolak_kotak_test.dart`

**Interfaces:**
- Consumes: Task 1 types.
- Produces:
  - `typedef KotakPush = ({int crate, Dir dir});`
  - `List<KotakPush>? solveKotak(KotakBoard board, {int maxStates = 200000})` — fewest pushes from the current position; `[]` if solved; `null` if unsolvable/over budget.
  - `({int size, int crates, int lo, int hi}) kotakSpec(int level)` — values from Global Constraints.
  - `class KotakLevel { const KotakLevel(this.board, this.fewest); final KotakBoard board; final int fewest; }`
  - `KotakLevel generateKotak(int level, Random rng, {Duration budget})`
  - `Duration kotakBudget(int level, {required bool web})`
  - `KotakLevel generateKotakIsolate((int, int, bool) args)` — (level, seed, web).

- [ ] **Step 1: Write the failing tests**, group `'Tolak Kotak levels'`:

```dart
test('solver finds the fewest pushes', () {
  expect(solveKotak(KotakBoard.parse(['#####', '#@\$.#', '#####']))!.length, 1);
  expect(solveKotak(small())!.length, 4);   // top crate right ×2; lower crate right then down
  expect(solveKotak(KotakBoard.parse(['#####', '#\$ .#', '# @ #', '#####'])), isNull);
  expect(solveKotak(small(), maxStates: 1), isNull);
});
test('specs per level', () {
  expect(kotakSpec(1), (size: 6, crates: 2, lo: 4, hi: 8));
  expect(kotakSpec(4), (size: 7, crates: 3, lo: 9, hi: 15));
  expect(kotakSpec(5), (size: 7, crates: 2, lo: 9, hi: 15));
  expect(kotakSpec(9), (size: 8, crates: 3, lo: 16, hi: 25));
  expect(kotakSpec(16), (size: 9, crates: 4, lo: 26, hi: 80));
  expect(kotakSpec(17), (size: 9, crates: 3, lo: 26, hi: 80));
});
test('budgets', () {
  expect(kotakBudget(3, web: false), const Duration(milliseconds: 3000));
  expect(kotakBudget(16, web: false), const Duration(milliseconds: 6000));
  expect(kotakBudget(16, web: true), const Duration(milliseconds: 300));
});
test('generated levels are closed, fair and in band', () {
  final rng = Random(3);
  for (final level in [1, 4, 9]) {
    final l = generateKotak(level, rng, budget: const Duration(seconds: 30));
    final b = l.board, room = b.room;
    final spec = kotakSpec(level);
    expect(room.width, spec.size + 2);
    for (var c = 0; c < room.width; c++) {
      expect(room.isWall(c), isTrue);
      expect(room.isWall((room.height - 1) * room.width + c), isTrue);
    }
    expect(b.crates.length, spec.crates);
    expect(room.goals.length, spec.crates);
    expect(b.isSolved, isFalse);
    expect(solveKotak(b)!.length, l.fewest);
    expect(l.fewest, inInclusiveRange(spec.lo, spec.hi), reason: 'level $level');
  }
});
test('a zero budget still returns a solvable level', () {
  final l = generateKotak(20, Random(1), budget: Duration.zero);
  expect(solveKotak(l.board)!.length, l.fewest);
  expect(l.fewest, greaterThan(0));
});
```

- [ ] **Step 2: Run** — Expected: FAIL (`solveKotak` undefined).

- [ ] **Step 3: Implement.**
  - State = sorted crate cells + the smallest cell the porter can reach (crates block). Key = base-128 digits (arithmetic only).
  - `solveKotak`: BFS over pushes. From a state, flood-fill the porter's reach; for each crate and each `Dir d`, if the cell at `crate - d` is reachable and `crate + d` is floor without a crate, the push gives a new state (porter now at the old crate cell).
  - `generateKotak`, loop until a level in band is found or the budget runs out (always at least one room; keep going past the budget until some level with fewest > 0 exists):

```
room: size×size floor inside a wall ring; add about size*size/8 random
  inner walls, rejecting any that disconnect the floor;
goals: `crates` random floor cells;
solved states: crates on goals, porter in each separate open area left;
backward BFS with PULLS from all solved states (cap 150000 states):
  pull = porter at q next to crate c (q = c + d), cell q + d free floor:
  porter → q + d, crate → q. Distance = fewest pushes forward;
pick a random state with distance in [lo, hi] → KotakLevel(board, dist)
  (porter placed on the state's normalised cell);
else remember the farthest state (distance > 0) as the fallback.
```

- [ ] **Step 4: Run** — Expected: PASS, file under ~30 s.

- [ ] **Step 5: Commit** `git commit -am "Add the Tolak Kotak solver and level maker"` (include the test file).

---

### Task 3: The game screen

**Files:**
- Create: `lib/games/tolak_kotak/tolak_kotak_game.dart`
- Test: `test/tolak_kotak_test.dart`

**Interfaces:**
- Consumes: Tasks 1–2; `starsFor` from `jam_logic.dart`; `TextButtonComponent` from `potion_sort_game.dart`; `HighScores`; `MiniGame`; `Burst`; `Sfx`.
- Produces: `class TolakKotakGame extends FlameGame with TapCallbacks, DragCallbacks, KeyboardEvents, MiniGame<World> { TolakKotakGame({Future<KotakLevel> Function(int level)? makeLevel}); ValueNotifier<String> status; int level; KotakLevel? current; bool hintUsed; KotakPush? hint; bool get busy; bool get showStuck; Future<void> loadLevel(); void move(Dir d); void tapCell(int cell); void undo(); void restartLevel(); void showHint(); }`

- [ ] **Step 1: Write the failing tests**, group `'Tolak Kotak game'`, with a fixed level `KotakLevel(KotakBoard.parse(['#####', '#@\$.#', '#   #', '#####']), 1)` via `TolakKotakGame(makeLevel: (l) async => fixed())` (a fresh board per call):
  - `'starts level 1 with the status pill'`: after `ready()` + `loadLevel()`, `status.value == 'Level 1 · Pushes 0 · Target 1'`.
  - `'a push that solves scores, saves the best and moves on'`: `SharedPreferences.setMockInitialValues({})`; `move(Dir.right)` → `score.value == 40`, `busy` true; `undo(); restartLevel(); showHint(); move(Dir.left)` change nothing; after a zero-delay wait `HighScores.best('tolak_kotak') == 40`; `update(2)` then `loadLevel()` → `level == 2`.
  - `'walking does not count a push'`: `move(Dir.down)` → pushes 0, status `Level 1 · Pushes 0 · Target 1`.
  - `'tapping a floor square walks there; tapping a wall does nothing'`: `tapCell(2 * 5 + 3)` → `player == 13`; `tapCell(0)` → player unchanged.
  - `'hint points at the push and caps stars'`: `showHint()` → `hint == (crate: 1 * 5 + 2, dir: Dir.right)`; `move(Dir.right)` → `score.value == 20`.
  - `'stuck note shows for a cornered crate'`: level `KotakLevel(KotakBoard.parse(['#####', '#\$ .#', '#@  #', '#####']), 1)` → after loading, `showStuck` is true; with the normal fixed level it is false.
  - `'the finished room is cleared while the next level loads'` and `'after a failed load, Restart tries the same level again'`: copy the two Jalan Sesak tests with this game's names and texts.
  - `'a second finger does not take over a swipe'`: start drags with pointer 1 and 2; only pointer 1's movement moves the porter.

- [ ] **Step 2: Run** — Expected: FAIL (game undefined).

- [ ] **Step 3: Implement.**
  - View 420×760, background `0xFF3E2C23`; board centred above the buttons, cell = `min(360 / room.width, 360 / room.height)`.
  - Loading: copy Jalan Sesak's `loadLevel` (request id, `current = null` while loading, look-ahead of `level + 1`, failed-load message, Restart retries when `current == null`). Default maker `compute(generateKotakIsolate, (level, seed, kIsWeb))`.
  - `move(d)`: ignored when busy; `step`; `Sfx.slide` on push, `Sfx.tap` on walk, `Sfx.thud` when blocked; clear hint; update status; on solved → `_levelDone` (stars, `addScore`, save best like Jalan Sesak, bursts on each crate, 1.6 s pause, next level).
  - Swipe: like Maze Runner, 26-unit threshold per step, chained while the finger keeps moving; only the first pointer id counts. Keys: arrows and WASD on `KeyDownEvent`.
  - `tapCell`: ignored when busy; `walkTo`; animate the porter along the path is optional — snapping is fine.
  - `onTapDown`: convert to a cell; call `tapCell` (buttons stop propagation already).
  - `showHint`: `hintUsed = true`; `hint = solveKotak(board)?.first`; outline that crate and draw the arrow for 1.5 s.
  - Draw: plank floor, brick walls, goal circles, crates (glow when on a goal), round-head porter, `Stuck! Undo?` under the board when `showStuck` (= `board.hasStuckCrate`), stars during the clear pause, `Swipe to walk · tap a square to go there` otherwise.

- [ ] **Step 4: Run** `flutter test test/tolak_kotak_test.dart` — Expected: PASS.

- [ ] **Step 5: Commit** `git add lib/games/tolak_kotak test/tolak_kotak_test.dart && git commit -m "Add the Tolak Kotak game screen"`

---

### Task 4: Put it on the Games tab

**Files:**
- Modify: `lib/ui/home_screen.dart` (import; new `_Entry` right after Jalan Sesak's)
- Test: `test/tolak_kotak_test.dart`

- [ ] **Step 1: Write the failing test** `'Tolak Kotak is on the Games tab'` — same as Jalan Sesak's, finding `'Tolak Kotak'`.
- [ ] **Step 2: Run** — Expected: FAIL (`Bad state: No element`).
- [ ] **Step 3: Add the entry:** title `'Tolak Kotak'`, subtitle `'Push every crate onto a marked spot. You can push but never pull, so think ahead!'`, icon `Icons.inventory_2`, colors `[Color(0xFFC68B59), Color(0xFF3E2C23)]`, scoreKey `'tolak_kotak'`, howToPlay `'Swipe to walk, or tap where to go'`, tips `['Walk into a crate to push it.', 'A crate in a corner is stuck for good: undo!', 'Fewest pushes earns 3 stars.']`, build with `StatusPill(game.status)`.
- [ ] **Step 4: Run** `flutter test test/tolak_kotak_test.dart && flutter analyze && flutter test` — Expected: all pass; analyzer shows only the 3 known infos.
- [ ] **Step 5: Commit** `git add lib/ui/home_screen.dart test/tolak_kotak_test.dart && git commit -m "Add Tolak Kotak to the Games tab"`
