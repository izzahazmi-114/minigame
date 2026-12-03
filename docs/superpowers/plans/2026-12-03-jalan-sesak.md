# Jalan Sesak Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Jalan Sesak, a 6×6 sliding-block car-park puzzle with endless generated levels, a fewest-moves star rating, undo, restart and hint.

**Architecture:** Pure Dart rules + solver + generator in `jam_logic.dart` (no Flame imports, fully unit-tested). A Flame `JalanSesakGame` with the `MiniGame` mixin draws the car park, handles dragging, and gets levels from an injectable level maker (default: `compute` off the main thread). Registered in the Games tab `_Entry` list next to Potion Sort.

**Tech Stack:** Flutter, Flame (`DragCallbacks`), `flutter_test` / `flame_test`.

**Spec:** `docs/superpowers/specs/2026-12-03-jalan-sesak-design.md`

## Global Constraints

- Board 6×6; exit on the right wall of row index 2 (third row).
- Your car: `vehicles[0]`, horizontal, length 2, on row 2. Solved when its left column is 4.
- Cars are length 2, lorries length 3; each horizontal or vertical.
- One move = one vehicle slid any distance. Sliding back to its start is not a move.
- Stars: moves ≤ fewest → 3; ≤ fewest + 3 → 2; otherwise 1. Hint used → at most 1.
- Score per level: `10 × level + 10 × stars`. scoreKey `jalan_sesak`. Run starts at level 1.
- Difficulty bands (fewest moves): levels 1–3 → 3–6; 4–8 → 7–11; 9–15 → 12–17; 16+ → 18+ (upper bound 60).
- Status pill text: `Level 4 · Moves 3 · Target 7`.
- Loading text while a level is made: `Parking cars…`.
- State keys must not use bitwise ops on >32 bits (app builds for web): encode positions in base 6 with arithmetic.

## Review Focus

1. Dragging a vehicle past another vehicle → it stops against the blocker, never jumps over it (test in Task 1: `slideRange` stops at first blocker; Task 3: drag far past a blocker).
2. Tap with no real drag, or drag back to start → no move counted, no history entry (Task 1: `move(i, 0)` returns false; Task 3).
3. Undo/Restart/Hint pressed during the level-clear pause or while a level is loading → ignored, no crash (Task 3).
4. A level-maker result arriving after the player already restarted the run → stale result is dropped (Task 3).
5. Hint on a position the solver can't finish within its budget → shows nothing, no crash, still caps stars (Task 1: `solve` returns null on budget; Task 3).

---

### Task 1: Board rules and solver

**Files:**
- Create: `lib/games/jalan_sesak/jam_logic.dart`
- Test: `test/jalan_sesak_test.dart`

**Interfaces:**
- Produces:
  - `class Vehicle { const Vehicle({required int row, required int col, required int length, required bool horizontal}); final int row, col, length; final bool horizontal; Vehicle movedBy(int delta); bool covers(int r, int c); }`
  - `class JamBoard { JamBoard(List<Vehicle> vehicles); static const int size = 6; static const int exitRow = 2; List<Vehicle> get vehicles; int get moves; bool get isSolved; (int, int) slideRange(int i); bool move(int i, int delta); bool get canUndo; void undo(); void restart(); int? vehicleAt(int row, int col); JamBoard copy(); }`
  - `typedef JamMove = ({int vehicle, int delta});`
  - `List<JamMove>? solve(JamBoard board, {int maxStates = 200000})` — shortest move list from the current position; `[]` if already solved; `null` if unsolvable or budget exceeded.
  - `int starsFor(int moves, int fewest, {required bool hintUsed})`

- [ ] **Step 1: Write the failing tests** in `test/jalan_sesak_test.dart`, group `'Jalan Sesak rules'`:

```dart
// Helper: your car at (2,0) and a vertical lorry at col 3 rows 1-3 blocking it.
JamBoard blocked() => JamBoard([
  const Vehicle(row: 2, col: 0, length: 2, horizontal: true),
  const Vehicle(row: 1, col: 3, length: 3, horizontal: false),
]);

test('slideRange stops at walls and the first blocker', () {
  final b = blocked();
  expect(b.slideRange(0), (0, 1));   // can move right 1, then hits lorry
  expect(b.slideRange(1), (-1, 2));  // lorry: up 1 to wall, down 2 to wall
});
test('move rejects zero and out-of-range deltas and counts real moves', () {
  final b = blocked();
  expect(b.move(0, 0), isFalse);
  expect(b.move(0, 3), isFalse);     // would pass through the lorry
  expect(b.moves, 0);
  expect(b.move(1, 2), isTrue);
  expect(b.moves, 1);
});
test('solved when your car reaches column 4; undo and restart', () {
  final b = blocked();
  b.move(1, 2); b.move(0, 4);
  expect(b.isSolved, isTrue);
  b.undo();
  expect(b.isSolved, isFalse);
  expect(b.moves, 1);
  b.restart();
  expect(b.moves, 0);
  expect(b.vehicles[1].row, 1);
  expect(b.canUndo, isFalse);
});
test('solve finds the fewest moves', () {
  expect(solve(blocked())!.length, 2);
  final open = JamBoard([const Vehicle(row: 2, col: 0, length: 2, horizontal: true)]);
  expect(solve(open)!.length, 1);
  open.move(0, 4);
  expect(solve(open), isEmpty);
});
test('solve returns null when boxed in or over budget', () {
  // Two vertical lorries at col 3 rows 0-2 and rows 3-5: the column is full, never solvable.
  final stuck = JamBoard([
    const Vehicle(row: 2, col: 0, length: 2, horizontal: true),
    const Vehicle(row: 0, col: 3, length: 3, horizontal: false),
    const Vehicle(row: 3, col: 3, length: 3, horizontal: false),
  ]);
  expect(solve(stuck), isNull);
  expect(solve(blocked(), maxStates: 1), isNull);
});
test('stars', () {
  expect(starsFor(7, 7, hintUsed: false), 3);
  expect(starsFor(10, 7, hintUsed: false), 2);
  expect(starsFor(11, 7, hintUsed: false), 1);
  expect(starsFor(7, 7, hintUsed: true), 1);
});
```

- [ ] **Step 2: Run** `flutter test test/jalan_sesak_test.dart` — Expected: FAIL (file/library not found).

- [ ] **Step 3: Implement `jam_logic.dart`.** History stores vehicle lists like `PotionBoard._history`. `solve` is BFS over states keyed by each vehicle's moving coordinate (`col` if horizontal else `row`) encoded `key = key * 6 + pos`; neighbours = every vehicle × every non-zero delta in `slideRange`; keep parent pointers to rebuild the path; count visited states against `maxStates`.

- [ ] **Step 4: Run** `flutter test test/jalan_sesak_test.dart` — Expected: PASS.

- [ ] **Step 5: Commit** `git add lib/games/jalan_sesak/jam_logic.dart test/jalan_sesak_test.dart && git commit -m "Add Jalan Sesak board rules and solver"`

---

### Task 2: Level generator

**Files:**
- Modify: `lib/games/jalan_sesak/jam_logic.dart`
- Test: `test/jalan_sesak_test.dart`

**Interfaces:**
- Consumes: `JamBoard`, `Vehicle`, `solve` from Task 1.
- Produces:
  - `(int, int) targetBand(int level)` — values from Global Constraints.
  - `class JamLevel { const JamLevel(this.board, this.fewest); final JamBoard board; final int fewest; }`
  - `JamLevel generateLevel(int level, Random rng, {Duration budget = const Duration(milliseconds: 1500)})`
  - `JamLevel generateLevelIsolate((int level, int seed) args)` — top-level wrapper for `compute`, uses `Random(seed)`.

- [ ] **Step 1: Write the failing tests**, group `'Jalan Sesak levels'`:

```dart
test('target bands', () {
  expect(targetBand(1), (3, 6));
  expect(targetBand(3), (3, 6));
  expect(targetBand(4), (7, 11));
  expect(targetBand(9), (12, 17));
  expect(targetBand(16), (18, 60));
  expect(targetBand(40), (18, 60));
});
test('generated levels are valid, unsolved and their fewest moves are right', () {
  final rng = Random(7);
  for (final level in [1, 4, 9]) {
    final l = generateLevel(level, rng);
    final b = l.board;
    expect(b.isSolved, isFalse);
    expect(b.vehicles.first, isA<Vehicle>()
        .having((v) => v.row, 'row', JamBoard.exitRow)
        .having((v) => v.horizontal, 'horizontal', true)
        .having((v) => v.length, 'length', 2));
    // no overlaps, all on the board
    final cells = <(int, int)>{};
    for (final v in b.vehicles) {
      for (var k = 0; k < v.length; k++) {
        final c = v.horizontal ? (v.row, v.col + k) : (v.row + k, v.col);
        expect(c.$1 >= 0 && c.$1 < 6 && c.$2 >= 0 && c.$2 < 6, isTrue);
        expect(cells.add(c), isTrue);
      }
    }
    expect(solve(b)!.length, l.fewest);
    final (lo, hi) = targetBand(level);
    expect(l.fewest, inInclusiveRange(lo, hi));
  }
});
test('a tiny budget still returns a solvable level', () {
  final l = generateLevel(20, Random(1), budget: Duration.zero);
  expect(solve(l.board)!.length, l.fewest);
  expect(l.fewest, greaterThan(0));
});
```

- [ ] **Step 2: Run** `flutter test test/jalan_sesak_test.dart` — Expected: FAIL (`targetBand` undefined).

- [ ] **Step 3: Implement the generator.** Random solve-then-check is too slow for 18+ boards, so pick the start from the whole state graph. Moves are reversible, so the graph is undirected:

```
loop until budget spent (always run at least one attempt):
  place your car on row 2 at a random col 0..3, then add vehicles
  (count = min(6 + level ~/ 3, 13); about 1 in 4 a lorry; random
  orientation/position; skip a placement that overlaps or puts a
  horizontal vehicle on row 2 right of your car's start); 
  BFS the whole reachable component from it (cap 200000 states);
  multi-source BFS from every solved state in the component gives
  distance-to-goal for each state;
  candidates = states with distance in targetBand(level);
  if any: return a random candidate as JamLevel(board, distance);
  remember the state with the largest distance seen so far (> 0);
return the remembered hardest state (if none yet, keep trying —
  the open-board case always gives distance ≥ 1).
```

- [ ] **Step 4: Run** `flutter test test/jalan_sesak_test.dart` — Expected: PASS, whole file under ~20 s.

- [ ] **Step 5: Commit** `git commit -am "Generate Jalan Sesak levels by difficulty"` (add the test file too).

---

### Task 3: The game screen

**Files:**
- Create: `lib/games/jalan_sesak/jalan_sesak_game.dart`
- Test: `test/jalan_sesak_test.dart`

**Interfaces:**
- Consumes: everything from Tasks 1–2; `MiniGame`, `Burst`, `Sfx`; `TextButtonComponent` from `lib/games/potion_sort/potion_sort_game.dart`.
- Produces:
  - `class JalanSesakGame extends FlameGame with DragCallbacks, MiniGame<World> { JalanSesakGame({Future<JamLevel> Function(int level)? makeLevel}); ValueNotifier<String> status; int level; JamLevel? current; bool hintUsed; JamMove? hint; bool get busy; Future<void> loadLevel(); void dragVehicle(int i, int delta); void undo(); void restartLevel(); void showHint(); }`
  - `dragVehicle` is the testable seam the drag handlers call after snapping.

- [ ] **Step 1: Write the failing tests**, group `'Jalan Sesak game'`, using `testWithGame` with a fixed level maker:

```dart
JamLevel fixed(int _) => JamLevel(JamBoard([
  const Vehicle(row: 2, col: 0, length: 2, horizontal: true),
  const Vehicle(row: 1, col: 3, length: 3, horizontal: false),
]), 2);
JalanSesakGame make() => JalanSesakGame(makeLevel: (l) async => fixed(l));

testWithGame<JalanSesakGame>('starts level 1 with the status pill', make, (g) async {
  await g.ready(); await g.loadLevel();
  expect(g.level, 1);
  expect(g.status.value, 'Level 1 · Moves 0 · Target 2');
});
testWithGame<JalanSesakGame>('drag past a blocker stops at it', make, (g) async {
  await g.ready(); await g.loadLevel();
  g.dragVehicle(0, 4);
  expect(g.current!.board.vehicles[0].col, 1);
  expect(g.current!.board.moves, 1);
  g.dragVehicle(0, 0);
  expect(g.current!.board.moves, 1);
});
testWithGame<JalanSesakGame>('solving scores 3 stars and moves on', make, (g) async {
  await g.ready(); await g.loadLevel();
  g.dragVehicle(1, 2); g.dragVehicle(0, 4);
  expect(g.score.value, 10 * 1 + 10 * 3);
  expect(g.busy, isTrue);
  g.undo(); g.restartLevel(); g.showHint();   // ignored during clear pause
  expect(g.current!.board.isSolved, isTrue);
  g.update(2); await g.loadLevel();
  expect(g.level, 2);
});
testWithGame<JalanSesakGame>('hint points at a first move and caps stars', make, (g) async {
  await g.ready(); await g.loadLevel();
  g.showHint();
  expect(g.hint, (vehicle: 1, delta: 2));
  g.dragVehicle(1, 2); g.dragVehicle(0, 4);
  expect(g.score.value, 10 * 1 + 10 * 1);
});
testWithGame<JalanSesakGame>('a stale level result is dropped', () {
  final gate = Completer<JamLevel>();
  var calls = 0;
  return JalanSesakGame(makeLevel: (l) => ++calls == 1 ? gate.future : Future.value(fixed(l)));
}, (g) async {
  await g.ready();
  g.resetGame(); await g.loadLevel();         // second request finishes first
  gate.complete(JamLevel(JamBoard([const Vehicle(row: 2, col: 3, length: 2, horizontal: true)]), 1));
  await Future<void>.delayed(Duration.zero);
  expect(g.current!.fewest, 2);
});
```

- [ ] **Step 2: Run** `flutter test test/jalan_sesak_test.dart` — Expected: FAIL (game class undefined).

- [ ] **Step 3: Implement `jalan_sesak_game.dart`.**
  - `viewSize = Vector2(420, 760)`, board 360×360 centred slightly above middle, cell 60; background `0xFF2E3440`.
  - Default level maker: `compute(generateLevelIsolate, (level, Random().nextInt(1 << 30)))`.
  - `loadLevel()` increments a request id, sets `busy`, status `Parking cars…`; ignores the result if the id changed; then sets `current`, `hintUsed = false`, `hint = null`, status pill.
  - `onLoad`: camera like Potion Sort, add the board view, buttons `Undo` (-120, 320), `Restart` (0, 320), `Hint` (120, 320); `loadBest(); resetGame();`.
  - `resetGame()`: `level = 1; loadLevel();`.
  - Drag: on start find `vehicleAt` under the finger; track offset along the vehicle's axis clamped to `slideRange × cell`; on end `dragVehicle(i, (offset / cell).round())`. Draw the dragged vehicle at its live offset.
  - `dragVehicle`: ignore when `busy`; on success `Sfx.slide`, update status, clear `hint`; when solved → `addScore(10 * level + 10 * starsFor(...))`, `Sfx.success`, burst at the exit, your car animates out through the exit, `busy = true`, a 1.6 s pause in `update`, then `level++` and `loadLevel()`. Not solved and illegal → `Sfx.error`.
  - `showHint()`: ignored when busy; `hintUsed = true`; `hint = solve(board)?.first`; the view outlines that vehicle and draws an arrow its way for 1.5 s.
  - Look: asphalt board, dashed white bay lines, exit gap with a red/white boom gate, cars as rounded rects with a darker windscreen, lorries with a lighter cargo box; your car `0xFFE5404F`; others from a fixed bright palette (reuse the colour list style of `potionColors`).

- [ ] **Step 4: Run** `flutter test test/jalan_sesak_test.dart` — Expected: PASS.

- [ ] **Step 5: Commit** `git add lib/games/jalan_sesak test/jalan_sesak_test.dart && git commit -m "Add the Jalan Sesak game screen"`

---

### Task 4: Put it on the Games tab

**Files:**
- Modify: `lib/ui/home_screen.dart` (import near line 70; new `_Entry` right after Potion Sort, ~line 236)
- Test: `test/jalan_sesak_test.dart`

**Interfaces:**
- Consumes: `JalanSesakGame` from Task 3.

- [ ] **Step 1: Write the failing test**, using the scroll pattern from `test/widget_test.dart`:

```dart
testWidgets('Jalan Sesak is on the Games tab', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const MiniGamesApp());
  await tester.scrollUntilVisible(find.text('Jalan Sesak'), 200, scrollable: find.byType(Scrollable).first);
  expect(find.text('Jalan Sesak'), findsOneWidget);
});
```

- [ ] **Step 2: Run** — Expected: FAIL (text not found).

- [ ] **Step 3: Add the entry:**

```dart
_Entry(
  title: 'Jalan Sesak',
  subtitle: 'The car park is jammed! Slide cars and lorries aside to drive your red car out.',
  icon: Icons.directions_car,
  colors: const [Color(0xFFE5404F), Color(0xFF2E3440)],
  scoreKey: 'jalan_sesak',
  howToPlay: 'Drag a car or lorry along its lane',
  tips: const ['Cars only slide forward or back.', 'Solve in the fewest moves for 3 stars.', 'A hint costs your stars for that level.'],
  build: (e) {
    final game = JalanSesakGame();
    return e.screen(game, hud: StatusPill(game.status));
  },
),
```

- [ ] **Step 4: Run** `flutter test test/jalan_sesak_test.dart && flutter test && flutter analyze` — Expected: all PASS, no analyzer issues.

- [ ] **Step 5: Commit** `git add lib/ui/home_screen.dart test/jalan_sesak_test.dart && git commit -m "Add Jalan Sesak to the Games tab"`
