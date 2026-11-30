# Monsoon Run, Batik Painter and Lompat Getah Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add three new Malaysian-flavoured mini games to the home screen.

**Architecture:** Each game is a pure rules class (`*_logic.dart`, no drawing,
optional `Random`) plus a Flame game (`*_game.dart`) using the `MiniGame`
mixin, registered as an `_Entry` in `_malaysianGames` in
`lib/ui/home_screen.dart`. Follow `lib/games/rope_swing/` and
`lib/games/reaction_duel/` as models.

**Tech Stack:** Flutter, Flame, flame_test, flutter_test.

**Spec:** `docs/superpowers/specs/2026-11-30-three-malaysian-games-design.md`

## Global Constraints

- Files under `lib/games/<name>/`: `<short>_logic.dart` and `<name>_game.dart`.
- Score keys: `monsoon_run`, `batik_painter`, `lompat_getah`.
- View size `Vector2(420, 760)`, camera anchored at center, like Rope Swing.
- Hold input through `MiniGame.onPress` / `onRelease`; positioned taps through
  `TapCallbacks` and `camera.globalToLocal(event.canvasPosition)`.
- Reuse `Sfx` values only; no new assets. Shared `Burst` / `FloatingText` for effects.
- Every game's update clamps `dt` with `min(dt, 1 / 30)`.
- Run all tests with `flutter test`; `flutter analyze` must report no issues.

## Review Focus

- Pressing while paused or after game over does nothing (each game test checks a press after `endGame`).
- Monsoon Run never generates an unreachable roof, even after long runs (Task 1 test over 400 roofs).
- Batik Painter: pressing on a finished section or outside every section does nothing (Task 3 test).
- Lompat Getah 2-player: everyone failing the same level replays it instead of ending with no winner (Task 5 test).
- Restart fully resets state: lives, level, water, players (each game test restarts and checks the start state).

---

### Task 1: Monsoon Run rules

**Files:**
- Create: `lib/games/monsoon_run/monsoon_logic.dart`
- Test: `test/monsoon_run_test.dart`

**Interfaces:**
- Produces:
  - `class Roof { double left; double width; double top; double get right; }` (y grows downward; `top` is the roof surface y)
  - `enum PickupKind { kuih, umbrella }`, `class Pickup { Vector2 pos; PickupKind kind; }`
  - `enum MonsoonEvent { jump, land, kuih, umbrella, saved, drowned }`
  - `class MonsoonRun({Random? rng})` with fields `position` (Vector2), `vy`, `onGround`, `roofs`, `pickups`, `waterY`, `speed`, `hasUmbrella`, `dead`, `kuihEaten`, getter `int meters` (`position.x / 100` floored), methods `void reset()`, `bool press()`, `void release()`, `List<MonsoonEvent> step(double dt)`.
  - Constants: `gravity = 2200`, `jumpSpeed = 900`, `releaseCap = 350` (on release, `vy = max(vy, -releaseCap)`), `startSpeed = 260`, `maxSpeed = 560`, `speedGain = 6` per second, `waterStart = 320`, `waterRise = 4` px/s (waterY decreases), `radius = 14`, `maxRise = 120`, `maxDrop = 170`.

Rules: the player runs right at `speed`. A roof is flooded when `top >= waterY`; flooded roofs cannot be landed on. Generated roofs: gap `60 + rng * min(40 + meters / 5, 130)`, top within `maxRise` above / `maxDrop` below the previous, and always at least 60 above `waterY` at generation time; width 140–320. Pickups: kuih over ~50% of gaps, umbrella about every 15 roofs when not held. Touching water: if `hasUmbrella`, consume it, place the player on the first unflooded roof ahead, emit `saved`; otherwise `dead = true`, emit `drowned`.

- [ ] **Step 1: Write the failing tests**

```dart
test('starts standing on the first roof above the water', () {
  final m = MonsoonRun(rng: Random(1));
  expect(m.onGround, isTrue);
  expect(m.roofs.first.top, lessThan(m.waterY));
  expect(m.dead, isFalse);
});
test('press jumps only from the ground; release cuts the jump short', () {
  final m = MonsoonRun(rng: Random(1));
  expect(m.press(), isTrue);
  expect(m.vy, -MonsoonRun.jumpSpeed);
  expect(m.press(), isFalse);
  m.release();
  expect(m.vy, -MonsoonRun.releaseCap);
});
test('roofs are always reachable and above the water when made', () {
  final m = MonsoonRun(rng: Random(3));
  // Drive generation far ahead.
  m.position.x = 60000;
  m.step(0.01);
  for (var i = 1; i < m.roofs.length && i < 400; i++) {
    final a = m.roofs[i - 1], b = m.roofs[i];
    expect(b.left - a.right, inInclusiveRange(60, 190));
    expect(a.top - b.top, lessThanOrEqualTo(MonsoonRun.maxRise));
    expect(b.top - a.top, lessThanOrEqualTo(MonsoonRun.maxDrop));
  }
});
test('water rises and the run speeds up', () { /* step 10s on ground: waterY < waterStart, speed > startSpeed, speed <= maxSpeed */ });
test('falling in the water drowns you, unless you hold an umbrella', () {
  final m = MonsoonRun(rng: Random(4));
  m.hasUmbrella = true;
  m.position.y = m.waterY + 1; m.onGround = false;
  expect(m.step(0.01), contains(MonsoonEvent.saved));
  expect(m.dead, isFalse); expect(m.hasUmbrella, isFalse);
  m.position.y = m.waterY + 1; m.onGround = false;
  expect(m.step(0.01), contains(MonsoonEvent.drowned));
  expect(m.dead, isTrue);
});
test('flooded roofs cannot be landed on', () { /* set roofs[1].top >= waterY, place player falling onto it: no land event, eventually drowned */ });
test('reset restores the start state', () { /* after dying, reset: dead false, waterY == waterStart, kuihEaten 0, speed == startSpeed */ });
```

- [ ] **Step 2: Run `flutter test test/monsoon_run_test.dart`.** Expected: FAIL (file not found).
- [ ] **Step 3: Implement `MonsoonRun` in `lib/games/monsoon_run/monsoon_logic.dart`** per the rules above.
- [ ] **Step 4: Run `flutter test test/monsoon_run_test.dart`.** Expected: all PASS.
- [ ] **Step 5: Commit** `git commit -m "Add Monsoon Run rules"`.

### Task 2: Monsoon Run game and home card

**Files:**
- Create: `lib/games/monsoon_run/monsoon_run_game.dart`
- Modify: `lib/ui/home_screen.dart` (import + `_Entry` in `_malaysianGames`)
- Test: `test/monsoon_run_test.dart`

**Interfaces:**
- Consumes: `MonsoonRun`, `MonsoonEvent` from Task 1.
- Produces: `class MonsoonRunGame extends FlameGame with MiniGame<World>`, constructor `MonsoonRunGame({Random? rng})`, field `final MonsoonRun run`.

Game: `onPress` → `run.press()` (sfx jump), `onRelease` → `run.release()`. Score = `meters + kuihEaten * 10`, added incrementally like Rope Swing. Events: kuih → `Sfx.eat` + Burst; umbrella → `Sfx.powerup`; saved → `Sfx.whoosh` + FloatingText "Saved!"; drowned → `Sfx.splash` + `endGame()`. Draw: rainy dusk sky, falling rain streaks, kampung/shophouse roofs (zinc roof tops), muddy rising water across the bottom, player with umbrella drawn over head while held. Camera follows player x (+100), y eased so water stays visible.

Card: title `Monsoon Run`, subtitle `The flood is rising! Jump across the rooftops and stay out of the water.`, icon `Icons.water`, colors `[Color(0xFF3A6EA5), Color(0xFF1B2A3A)]`, howToPlay `Tap to jump. Hold for a higher jump.`, tips: `Low roofs go under as the water rises. Aim for the high ones.`, `Grab kuih for bonus points.`, `An umbrella floats you out of the water once.`, `The run gets faster the further you go.` Results: `('Distance', '${game.run.meters} m')`, `('Kuih', '${game.run.kuihEaten}')`.

- [ ] **Step 1: Write the failing play test**

```dart
testWithGame<MonsoonRunGame>('running scores, the flood ends the run, restart resets', () => MonsoonRunGame(rng: Random(5)), (game) async {
  for (var i = 0; i < 60; i++) { game.update(1 / 60); }
  expect(game.score.value, greaterThan(0));
  for (var i = 0; i < 60 * 120 && !game.isGameOver.value; i++) { game.update(1 / 60); }
  expect(game.isGameOver.value, isTrue); // never jumping drowns you
  game.onPress(); // ignored after game over
  game.restart();
  expect(game.run.dead, isFalse);
  expect(game.run.waterY, MonsoonRun.waterStart);
});
```

- [ ] **Step 2: Run `flutter test test/monsoon_run_test.dart`.** Expected: FAIL (MonsoonRunGame missing).
- [ ] **Step 3: Implement `MonsoonRunGame` and add the home card.**
- [ ] **Step 4: Run `flutter test test/monsoon_run_test.dart && flutter analyze`.** Expected: PASS, no issues.
- [ ] **Step 5: Commit** `git commit -m "Add Monsoon Run game"`.

### Task 3: Batik Painter rules

**Files:**
- Create: `lib/games/batik_painter/batik_logic.dart`
- Test: `test/batik_painter_test.dart`

**Interfaces:**
- Produces:
  - `enum SectionResult { weak, good, perfect, bleed }`
  - `enum Motif { flower, leaf, wau }`
  - `class BatikSection { final List<Offset> outline; final Offset center; final Color color; double fill = 0; SectionResult? result; bool contains(Offset p); bool get done; }`
  - `List<BatikSection> buildCloth(int number, Random rng)`: motif cycles flower → leaf → wau by `number`; section count `min(4 + number, 10)`; all inside the square `-180..180`; sections do not overlap; `center` is inside `outline`; sections shrink as count grows.
  - `enum BatikEvent { bleed, clothDone, timeUp, gameOver }`
  - `class BatikPainter({Random? rng})` with `lives` (start 3), `cloth` (1-based), `sections`, `timeLeft`, `int? active`, `perfects`, `clothsDone`, `points` (running total), getter `double spreadRate` = `min(0.55 + 0.08 * (cloth - 1), 1.3)` fill per second, methods `void reset()`, `bool press(Offset p)`, `SectionResult? release()`, `List<BatikEvent> step(double dt)`.
  - Constants: `goodAt = 0.85`, `perfectAt = 0.95`, points `weak 20`, `good 50`, `perfect 100`, cloth bonus `timeLeft.ceil() * 5`, cloth time `4.0 + 1.8 * sections.length` seconds.

Rules: `press` starts dyeing the not-done section containing `p` (false otherwise or if already dyeing). `step` grows the active fill by `spreadRate * dt`; the moment it passes 1.0 it becomes `bleed`, `lives--`, event `bleed`. `release` grades `<goodAt` weak, `<perfectAt` good, `<=1.0` perfect. When all sections are done: add cloth bonus, `clothsDone++`, event `clothDone`, next cloth. Timer at 0: `lives--`, event `timeUp`, next cloth. Lives 0: event `gameOver`.

- [ ] **Step 1: Write the failing tests**

```dart
test('every cloth has the right number of separate sections', () {
  for (var n = 1; n <= 9; n++) {
    final s = buildCloth(n, Random(n));
    expect(s.length, min(4 + n, 10));
    for (final a in s) {
      expect(a.contains(a.center), isTrue);
      for (final b in s) { if (a != b) expect(b.contains(a.center), isFalse); }
    }
  }
});
test('releasing grades the fill', () {
  final b = BatikPainter(rng: Random(1));
  final s = b.sections.first;
  expect(b.press(s.center), isTrue);
  s.fill = 0.5; expect(b.release(), SectionResult.weak);
  // ...repeat on sections[1] with 0.9 → good, sections[2] with 0.97 → perfect
  expect(b.points, 20 + 50 + 100);
  expect(b.perfects, 1);
});
test('holding past full bleeds and costs a life', () {
  final b = BatikPainter(rng: Random(2));
  b.press(b.sections.first.center);
  final events = <BatikEvent>[];
  for (var i = 0; i < 300 && b.active != null; i++) { events.addAll(b.step(1 / 60)); }
  expect(events, contains(BatikEvent.bleed));
  expect(b.lives, 2);
  expect(b.sections.first.result, SectionResult.bleed);
});
test('pressing a done section or empty cloth does nothing', () { /* after grading sections.first, press(its center) is false; press(Offset(500, 500)) is false */ });
test('finishing every section moves to the next cloth with a time bonus', () { /* grade all good: clothDone event, cloth == 2, clothsDone == 1, points includes bonus */ });
test('running out of time costs a life; no lives ends the game', () { /* step past timeLeft: timeUp, lives 2, cloth 2; repeat until gameOver */ });
test('later cloths dye faster, capped', () { /* cloth 1 → 0.55; cloth 20 → 1.3 */ });
```

- [ ] **Step 2: Run `flutter test test/batik_painter_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement `buildCloth` and `BatikPainter`.** Build motifs from polygons: flower = petals around a round centre, leaf = a leaf shape split into strips along the spine, wau = a kite diamond split into triangles; pick colours from a batik palette (indigo, maroon, ochre, teal, soga brown).
- [ ] **Step 4: Run `flutter test test/batik_painter_test.dart`.** Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add Batik Painter rules"`.

### Task 4: Batik Painter game and home card

**Files:**
- Create: `lib/games/batik_painter/batik_painter_game.dart`
- Modify: `lib/ui/home_screen.dart`
- Test: `test/batik_painter_test.dart`

**Interfaces:**
- Consumes: Task 3 types.
- Produces: `class BatikPainterGame extends FlameGame with TapCallbacks, MiniGame<World>`, `BatikPainterGame({Random? rng})`, field `final BatikPainter batik`, `final ValueNotifier<String> status` (e.g. `Cloth 2 · ❤❤❤ · 7s`), and `void pressAt(Offset world)` / `void releaseDye()` used by tap handlers and tests.

Game: `onTapDown` → `pressAt(camera.globalToLocal(...))`; `onTapUp`/`onTapCancel` → `releaseDye()`. Score mirrors `batik.points` (add the difference). Feedback: perfect → `Sfx.star` + FloatingText "Perfect!"; good → `Sfx.pop`; weak → `Sfx.tap` + "Weak"; bleed → `Sfx.error`, `shake(8)`, dye blot drawn outside the wax; clothDone → `Sfx.success`; timeUp → `Sfx.lose`; gameOver → `endGame()`. Draw: cream cloth, dark wax outlines, each section showing its target colour as a faint tint, dye as a circle from the press point clipped to the outline growing with fill, a ring marking the 85–100% zone, a timer bar.

Card: title `Batik Painter`, subtitle `Drop the dye and stop it right at the wax line. Too long and it bleeds!`, icon `Icons.brush`, colors `[Color(0xFF8E3B46), Color(0xFF2B1B3D)]`, howToPlay `Hold on a section to spread the dye. Let go when it's full.`, tips: `Let go between 85% and full. Close to full scores a Perfect.`, `Hold too long and the dye bleeds over the wax. You lose a life.`, `Finish the cloth before the timer runs out.`, `Later cloths have more sections and faster dye.` Results: `('Cloths', '${game.batik.clothsDone}')`, `('Perfect', '${game.batik.perfects}')`.

- [ ] **Step 1: Write the failing play test**

```dart
testWithGame<BatikPainterGame>('dyeing scores, bleeding ends the game, restart resets', () => BatikPainterGame(rng: Random(3)), (game) async {
  final s = game.batik.sections.first;
  game.pressAt(s.center);
  while (s.fill < 0.96) { game.update(1 / 60); }
  game.releaseDye();
  expect(game.score.value, 100);
  for (var life = 0; life < 3; life++) {
    final next = game.batik.sections.firstWhere((x) => !x.done);
    game.pressAt(next.center);
    for (var i = 0; i < 400 && game.batik.active != null; i++) { game.update(1 / 60); }
  }
  expect(game.isGameOver.value, isTrue);
  game.pressAt(game.batik.sections.first.center); // ignored
  game.restart();
  expect(game.batik.lives, 3);
  expect(game.batik.cloth, 1);
});
```

- [ ] **Step 2: Run `flutter test test/batik_painter_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement `BatikPainterGame` and the home card.**
- [ ] **Step 4: Run `flutter test test/batik_painter_test.dart && flutter analyze`.** Expected: PASS, no issues.
- [ ] **Step 5: Commit** `git commit -m "Add Batik Painter game"`.

### Task 5: Lompat Getah rules

**Files:**
- Create: `lib/games/lompat_getah/getah_logic.dart`
- Test: `test/lompat_getah_test.dart`

**Interfaces:**
- Produces:
  - `enum GetahMode { solo, duo }`
  - `enum JumpResult { cleared, tooLow, tooEarly, tooLate }`
  - `String levelName(int level)`: `['Ankle', 'Knee', 'Waist', 'Chest', 'Shoulder', 'Head', 'Hands up']`, then `'Hands up +${level - 6}'`.
  - `double requiredPower(int level)` = `min(0.3 + 0.09 * level, 0.97)`; `double takeoffWindow(int level)` = `max(18, 60 - 5 * level)` px.
  - `class LompatGetah({GetahMode mode = GetahMode.solo})` with `mode`, `level`, `int player` (0 or 1), `List<int> tries` (per player at this level), `Set<int> out`, `int? winner`, `bool over`, `runnerX`, `power` (0..1), `charging`, `firstTryClears`, `levelsCleared`, constants `startX = -220`, `takeoffX = 0`, `runSpeed = 180`, `chargeSpeed = 1.4`; methods `void reset([GetahMode? mode])`, `void press()`, `JumpResult? release()`, `JumpResult? step(double dt)`.

Rules: while running, `runnerX += runSpeed * dt`. While charging, power ping-pongs 0→1→0 at `chargeSpeed`. `release` while charging judges: `runnerX < takeoffX - window` → tooEarly; power below required → tooLow; else cleared. If `runnerX > takeoffX + window` with no release → `step` returns tooLate. After each result the attempt resets (`runnerX = startX`, `power = 0`) and turn rules apply. Solo: clear → `levelsCleared++`, `firstTryClears++` if first try, `level++`; 2 misses → `over = true`. Duo: each player still in takes up to 2 tries per level (turn passes on clear or second miss). After both have gone: players with 2 misses are out, unless every player still in missed, in which case nobody is out and the level replays. One player left → `winner`, `over = true`; otherwise `level++`.

- [ ] **Step 1: Write the failing tests**

```dart
JumpResult jumpWith(LompatGetah g, {required double power, double atX = 0}) { /* set runnerX = atX, charging = true, power = power, return g.release()! */ }

test('level names and difficulty rise', () {
  expect(levelName(0), 'Ankle'); expect(levelName(6), 'Hands up'); expect(levelName(8), 'Hands up +2');
  expect(requiredPower(0), closeTo(0.3, 1e-9)); expect(requiredPower(20), 0.97);
  expect(takeoffWindow(0), 60); expect(takeoffWindow(20), 18);
});
test('a good jump clears; weak, early and late jumps miss', () {
  expect(jumpWith(LompatGetah(), power: 0.5), JumpResult.cleared);
  expect(jumpWith(LompatGetah(), power: 0.1), JumpResult.tooLow);
  expect(jumpWith(LompatGetah(), power: 0.5, atX: -100), JumpResult.tooEarly);
  final g = LompatGetah(); g.runnerX = 61;
  expect(g.step(0.01), JumpResult.tooLate);
});
test('power swings up and back down while held', () { /* press, step 0.5s: power ~0.7; step another 0.5s: power < 0.7 */ });
test('solo: clears climb levels, two misses end the game', () { /* clear twice: level 2, firstTryClears 2; miss, miss: over true, levelsCleared 2 */ });
test('duo: players take turns and two misses knock you out', () { /* p0 clears, player becomes 1; p1 misses twice: out {1}, winner 0, over */ });
test('duo: if everyone misses a level, it replays', () { /* p0 misses twice, p1 misses twice: out empty, level unchanged, over false, player 0 */ });
test('reset clears the match and can switch mode', () { /* after over, reset(GetahMode.duo): over false, level 0, out empty, mode duo */ });
```

- [ ] **Step 2: Run `flutter test test/lompat_getah_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement `LompatGetah` and helpers.**
- [ ] **Step 4: Run `flutter test test/lompat_getah_test.dart`.** Expected: PASS.
- [ ] **Step 5: Commit** `git commit -m "Add Lompat Getah rules"`.

### Task 6: Lompat Getah game and home card

**Files:**
- Create: `lib/games/lompat_getah/lompat_getah_game.dart`
- Modify: `lib/ui/home_screen.dart`
- Test: `test/lompat_getah_test.dart`

**Interfaces:**
- Consumes: Task 5 types.
- Produces: `class LompatGetahGame extends FlameGame with TapCallbacks, MiniGame<World>`, field `final LompatGetah getah`, `final ValueNotifier<String> status`, `bool inMenu` (true until a mode is picked), `void startMode(GetahMode mode)`, `String nameOf(int p)` (`'You'` in solo, `'Red'`/`'Blue'` in duo).

Game: starts in a menu with two buttons, `Solo` and `2 Players` (same pattern as Reaction Duel's `menuButton`). After choosing, taps go to `onPress`/`onRelease` → `getah.press()` / `getah.release()`. After each result, show it for 0.9 s (runner jumping over or snagging the band, FloatingText `Cleared!`, `Too low!`, `Too early!`, `Too late!`) before the next run; ignore input during that pause. Sounds: charge `Sfx.tick`, cleared `Sfx.jump` then `Sfx.cheer` on a new level, miss `Sfx.bounce` (the band twangs) + `buzz()`, out `Sfx.lose`. Score: solo `levelsCleared * 10 + firstTryClears * 5`; duo the winner's levels × 10. `endGame()` when `over`. Draw: kampung yard at dusk, two kids holding a band at the level height with a marker label (`Waist`), runner coloured per player, takeoff mark on the ground, power bar with the required power drawn as a line. Status: `Waist · Red's turn · try 1 of 2`.

Card: title `Lompat Getah`, subtitle `Jump the rubber band as it goes up from ankle to hands up. Play solo or take turns with a friend.`, icon `Icons.sports_gymnastics`, colors `[Color(0xFFE0A030), Color(0xFF3B2A1A)]`, howToPlay `Hold to charge, let go at the mark to jump`, tips: `Your power swings up and down. Let go when it is above the line.`, `Jump from the mark on the ground. Too early or too late and you hit the band.`, `You get 2 tries at each height.`, `2 Players: take turns. Miss both tries and you are out.` Results: `('Cleared', '${game.getah.levelsCleared}')`, `('First try', '${game.getah.firstTryClears}')` in solo and `('Winner', game.getah.winner == null ? '-' : game.nameOf(game.getah.winner!))` in duo.

- [ ] **Step 1: Write the failing play test**

```dart
testWithGame<LompatGetahGame>('menu, a cleared jump scores, misses end the game', () => LompatGetahGame(), (game) async {
  expect(game.inMenu, isTrue);
  game.startMode(GetahMode.solo);
  game.getah..runnerX = 0..charging = true..power = 0.6;
  game.onRelease();
  for (var i = 0; i < 90; i++) { game.update(1 / 60); }
  expect(game.score.value, 15);
  for (var miss = 0; miss < 2; miss++) {
    for (var i = 0; i < 60 * 5 && game.getah.tries[0] == miss; i++) { game.update(1 / 60); } // run past the mark
    for (var i = 0; i < 90; i++) { game.update(1 / 60); }
  }
  expect(game.isGameOver.value, isTrue);
  game.onPress(); // ignored
  game.restart();
  expect(game.inMenu, isTrue);
  expect(game.getah.level, 0);
});
```

- [ ] **Step 2: Run `flutter test test/lompat_getah_test.dart`.** Expected: FAIL.
- [ ] **Step 3: Implement `LompatGetahGame` and the home card.** `resetGame` returns to the menu.
- [ ] **Step 4: Run `flutter test && flutter analyze`.** Expected: whole suite PASS, no issues.
- [ ] **Step 5: Commit** `git commit -m "Add Lompat Getah game"`.
