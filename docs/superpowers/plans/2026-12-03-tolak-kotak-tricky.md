# Tolak Kotak Tricky Levels Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Tolak Kotak's generated levels tricky (traps, crate switches, wrong-way pushes) instead of merely long.

**Architecture:** All changes in `lib/games/tolak_kotak/kotak_logic.dart`. Pull the backward pull-search out of `_tryRoom` into a public `kotakDistances`, add a `trickiness` measure that follows a shortest solution through that table, and change `generateKotak` to keep the trickiest candidate per level. The game screen does not change.

**Tech Stack:** Dart, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-03-tolak-kotak-tricky-design.md`

## Global Constraints

- Tricky score = traps + 2 × switches + 3 × wrong-way pushes.
- Traps counted only when the room's search was complete.
- Every level's fewest pushes ≥ 8 (fallback: the farthest position with fewest > 0).
- Rooms 6×6 → 8×8, more inner walls than now (about size²/4), crates 2 → 3 → 4.
- `KotakLevel.fewest` stays the fewest pushes; the game, stars, hint and web budget don't change.

## Review Focus

1. A room whose search hit the state cap must report 0 traps, never count unexplored positions as traps (Task 1 test).
2. Ties between equally short pushes prefer the same crate, so switches aren't inflated (Task 1 test).
3. The generator must still always return a level, even with a zero budget (Task 2 test).
4. `hintFor` still reaches the solution in `fewest` pushes on the new, denser rooms (Task 2 test).

---

### Task 1: Distances and the trickiness measure

**Files:**
- Modify: `lib/games/tolak_kotak/kotak_logic.dart`
- Test: `test/tolak_kotak_test.dart`

**Interfaces:**
- Produces:
  - `({Map<int, int> distances, bool complete}) kotakDistances(KotakRoom room, int crateCount, {int maxStates = 150000, bool Function()? timeUp, int minStates = 2000})` — the backward pull search now inside `_tryRoom` (solved states → pulls), returned with whether it finished.
  - `typedef Trickiness = ({int traps, int switches, int wrongWay});`
  - `Trickiness trickiness(KotakBoard board, Map<int, int> distances, {required bool complete})` — follows a shortest solution from the board's current position.
  - `int trickScore(Trickiness t)` — `traps + 2 * switches + 3 * wrongWay`.

- [ ] **Step 1: Write the failing tests**, group `'Tolak Kotak trickiness'`. Use small hand-made rooms; for each, get `kotakDistances(board.room, board.crates.length)` and call `trickiness(board, d.distances, complete: d.complete)`:
  - `'a straight corridor is not tricky'`: `['#######', '#@\$  .#', '#######']` → `(traps: 0, switches: 0, wrongWay: 0)`, complete true.
  - `'a push into a corner is a trap'`: a 1-crate room where, at the start, one available push sends the crate into a non-goal corner (design it when writing; assert `traps >= 1`).
  - `'two crates that must take turns count a switch'`: a 2-crate room whose only shortest solution alternates crates (assert `switches >= 1`), and a room where two crates can be solved one after the other (assert `switches == 1` exactly — one change of crate, not more).
  - `'a crate that must first go the wrong way counts it'`: a 1-crate room where the crate must be pushed away from its goal before it can reach it (assert `wrongWay >= 1`).
  - `'an unfinished search counts no traps'`: the trap room with `complete: false` → `traps == 0`.
  - `'trickScore weights'`: `trickScore((traps: 1, switches: 1, wrongWay: 1)) == 6`.
  - Verify each hand-made room's claims with `solveKotak` in the test where it helps (e.g. fewest pushes) so the room really has the property.

- [ ] **Step 2: Run** `flutter test test/tolak_kotak_test.dart` — Expected: FAIL (`kotakDistances` undefined).

- [ ] **Step 3: Implement.**
  - Move the pull search out of `_tryRoom` into `kotakDistances` unchanged in behaviour (`complete` = queue emptied before the cap or deadline); `_tryRoom` calls it.
  - `trickiness`: start at the board's position key `k` with distance `d`. Repeat until `d == 0`: list every legal push from here; a push whose next key is missing from `distances` is a trap (only when `complete`); among pushes whose next key has distance `d - 1`, prefer one moving the same crate as the previous push (the crate is then at the previous push's `ahead` cell), else the first; count a switch when the chosen crate differs from the previous one; count wrong-way when the crate's Manhattan distance to its nearest goal grows. Positions not in the table at the start → `(0, 0, 0)`.

- [ ] **Step 4: Run** — Expected: PASS, including all earlier Tolak Kotak tests.

- [ ] **Step 5: Commit** `git commit -am "Measure how tricky a Tolak Kotak level is"` (include the test file).

---

### Task 2: Keep the trickiest levels

**Files:**
- Modify: `lib/games/tolak_kotak/kotak_logic.dart`
- Test: `test/tolak_kotak_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `({int size, int crates, int walls, int minPushes, int target}) kotakSpec(int level)` — replaces the old record. Values: size 6 (levels 1–3), 7 (4–9), 8 (10+); crates 2 (1–3), 3 (4–9), 4 (10+); walls `size * size ~/ 4`; minPushes 8; target `min(6 + 3 * (level - 1), 45)`.
  - `KotakLevel` gains `final int tricky;` (the score), as a named constructor parameter with default 0 so existing call sites and tests keep working.

- [ ] **Step 1: Update the failing tests.**
  - `'specs per level'` → assert the new records for levels 1, 3, 4, 9, 10 and 30 (target 45 at the cap).
  - `'generated levels are closed, fair and in band'` → rename `'generated levels are closed, fair and tricky'`: for levels 1, 4 and 10 with `budget: Duration(seconds: 30)`, keep the closed-room / crates / not-solved checks, plus `l.fewest >= 8`, `l.tricky >= kotakSpec(level).target`, `l.tricky == trickScore(trickiness(l.board, l.distances, complete: true))` (re-measure on a fresh copy of the start), and hints solve it in exactly `l.fewest` pushes.
  - `'later levels are trickier'`: average `tricky` over 4 seeds at level 2 < average at level 12.
  - Keep `'a zero budget still returns a solvable level…'` as is (level 20).

- [ ] **Step 2: Run** — Expected: FAIL (old spec record shape / no `tricky`).

- [ ] **Step 3: Implement.**
  - `_randomRoom` takes the wall count from the spec (keeping the floor connected as now).
  - `_tryRoom`: `kotakDistances` for the room; candidates = positions with distance ≥ `minPushes` (sample up to 200, preferring larger distances); score each with `trickiness` (on a board built from the key); return the best candidate as `KotakLevel(board, fewest, distances, tricky: score)`. If no candidate reaches `minPushes`, fall back to the farthest position (> 0) with its score.
  - `generateKotak`: keep the trickiest level across rooms; return as soon as one reaches `target`, else the trickiest when the budget runs out (unchanged budget rules).
  - Prune the returned distance table as now (`<= fewest + 4`) *after* scoring.

- [ ] **Step 4: Run** `flutter test test/tolak_kotak_test.dart && flutter analyze && flutter test` — Expected: all pass; analyzer shows only the 3 known infos.

- [ ] **Step 5: Commit** `git commit -am "Keep the trickiest Tolak Kotak levels"` (include the test file).
