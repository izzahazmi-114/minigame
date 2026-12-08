import 'dart:async';
import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/tolak_kotak/tolak_kotak_game.dart';
import 'package:minigame/main.dart';
import 'package:minigame/services/high_scores.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:minigame/games/tolak_kotak/kotak_logic.dart';

KotakBoard small() => KotakBoard.parse([
  '#######',
  '#     #',
  '# @\$ .#',
  '#  \$  #',
  '#   . #',
  '#######',
]);

Future<void> pumpUntilLoaded(WidgetTester tester, TolakKotakGame g) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(MaterialApp(home: GameWidget(game: g)));
  for (var i = 0; i < 50 && g.current == null; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(g.current, isNotNull);
  // A few more frames so the game widget attaches its tap and drag handlers.
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  group('Tolak Kotak rules', () {
    test('parse reads the room', () {
      final b = small();
      expect(b.room.width, 7);
      expect(b.room.height, 6);
      expect(b.player, 2 * 7 + 2);
      expect(b.crates, {2 * 7 + 3, 3 * 7 + 3});
      expect(b.room.goals, {2 * 7 + 5, 4 * 7 + 4});
      expect(b.room.isWall(0), isTrue);
      expect(b.room.isWall(8), isFalse);
    });

    test('walking, pushing and blocked moves', () {
      final b = small();
      expect(b.step(Dir.up), StepResult.walked);
      expect(b.step(Dir.down), StepResult.walked);
      expect(b.step(Dir.right), StepResult.pushed);
      expect(b.crates.contains(2 * 7 + 4), isTrue);
      expect(b.player, 2 * 7 + 3);
      expect(b.pushes, 1);
      expect(b.steps, 3);
      final two = KotakBoard.parse(['######', '#@\$\$ #', '######']);
      expect(two.step(Dir.right), StepResult.blocked);
      expect(two.steps, 0);
      final wall = KotakBoard.parse(['####', '#@\$#', '####']);
      expect(wall.step(Dir.right), StepResult.blocked);
      expect(wall.step(Dir.up), StepResult.blocked);
      expect(wall.steps, 0);
    });

    test('solved when every crate is on a goal', () {
      final b = KotakBoard.parse(['#####', '#@\$.#', '#####']);
      expect(b.isSolved, isFalse);
      b.step(Dir.right);
      expect(b.isSolved, isTrue);
    });

    test('pathTo walks around crates and never pushes', () {
      final b = small();
      const target = 4 * 7 + 5;
      expect(b.pathTo(target)!.length, 5);
      expect(b.walkTo(target), isTrue);
      expect(b.player, target);
      expect(b.pushes, 0);
      expect(b.steps, 5);
      expect(b.pathTo(0), isNull);
      expect(b.pathTo(2 * 7 + 3), isNull);
      expect(b.walkTo(b.player), isFalse);
      final boxed = KotakBoard.parse(['#######', '#@\$   #', '#######']);
      expect(boxed.pathTo(1 * 7 + 4), isNull);
      expect(boxed.walkTo(1 * 7 + 4), isFalse);
    });

    test('undo takes back the last push and the walking before it', () {
      final b = small();
      b.step(Dir.up);
      expect(b.canUndo, isFalse);
      b.undo();
      expect(b.player, 1 * 7 + 2);
      b.step(Dir.down);
      b.step(Dir.right);
      b.step(Dir.up);
      b.undo();
      expect(b.pushes, 0);
      expect(b.player, 2 * 7 + 2);
      expect(b.crates, {2 * 7 + 3, 3 * 7 + 3});
      b.step(Dir.right);
      b.restart();
      expect(b.pushes, 0);
      expect(b.steps, 0);
      expect(b.canUndo, isFalse);
      expect(b.crates, {2 * 7 + 3, 3 * 7 + 3});
    });

    test('stuck crate in a corner, but not on a goal', () {
      expect(KotakBoard.parse(['#####', '#\$  #', '# @.#', '#####']).hasStuckCrate, isTrue);
      expect(KotakBoard.parse(['#####', '#*  #', '# @ #', '#####']).hasStuckCrate, isFalse);
      expect(small().hasStuckCrate, isFalse);
    });
  });

  group('Tolak Kotak levels', () {
    test('solver finds the fewest pushes', () {
      expect(solveKotak(KotakBoard.parse(['#####', '#@\$.#', '#####']))!.length, 1);
      expect(solveKotak(small())!.length, 4);
      expect(solveKotak(KotakBoard.parse(['#####', '#\$ .#', '# @ #', '#####'])), isNull);
      expect(solveKotak(small(), maxStates: 1), isNull);
      final done = KotakBoard.parse(['#####', '#@* #', '#####']);
      expect(solveKotak(done), isEmpty);
    });

    test('the first push the solver gives is a real push', () {
      final b = small();
      final first = solveKotak(b)!.first;
      expect(b.crates, contains(first.crate));
      expect(b.walkTo(first.crate - first.dir.dr * 7 - first.dir.dc) || b.player == first.crate - first.dir.dr * 7 - first.dir.dc, isTrue);
      expect(b.step(first.dir), StepResult.pushed);
    });

    test('specs per level', () {
      expect(kotakSpec(1), (size: 6, crates: 2, walls: 9, minPushes: 8, target: 20));
      expect(kotakSpec(3), (size: 6, crates: 2, walls: 9, minPushes: 8, target: 32));
      expect(kotakSpec(4), (size: 7, crates: 3, walls: 12, minPushes: 8, target: 38));
      expect(kotakSpec(9), (size: 7, crates: 3, walls: 12, minPushes: 8, target: 68));
      expect(kotakSpec(10), (size: 8, crates: 4, walls: 16, minPushes: 8, target: 74));
      expect(kotakSpec(30), (size: 8, crates: 4, walls: 16, minPushes: 8, target: 90));
    });

    test('budgets', () {
      expect(kotakBudget(3, web: false), const Duration(milliseconds: 3000));
      expect(kotakBudget(16, web: false), const Duration(milliseconds: 6000));
      expect(kotakBudget(16, web: true), const Duration(milliseconds: 300));
    });

    test('generated levels are closed, fair and tricky', () {
      final rng = Random(3);
      for (final level in [1, 4, 10]) {
        final l = generateKotak(level, rng, budget: const Duration(seconds: 30));
        final b = l.board, room = b.room;
        final spec = kotakSpec(level);
        expect(room.width, spec.size + 2);
        expect(room.height, spec.size + 2);
        for (var c = 0; c < room.width; c++) {
          expect(room.isWall(c), isTrue);
          expect(room.isWall((room.height - 1) * room.width + c), isTrue);
        }
        for (var r = 0; r < room.height; r++) {
          expect(room.isWall(r * room.width), isTrue);
          expect(room.isWall(r * room.width + room.width - 1), isTrue);
        }
        expect(b.crates.length, spec.crates);
        expect(room.goals.length, spec.crates);
        expect(room.isWall(b.player), isFalse);
        expect(b.crates.contains(b.player), isFalse);
        expect(b.isSolved, isFalse);
        expect(l.fewest, greaterThanOrEqualTo(spec.minPushes), reason: 'level $level');
        expect(l.tricky, greaterThanOrEqualTo(spec.target), reason: 'level $level');
        // Re-measure with a full search (the level's own table is trimmed).
        final full = kotakDistances(room, spec.crates);
        expect(full.distances[positionKey(b)], l.fewest);
        expect(trickScore(trickiness(b, full.distances, complete: full.complete)), l.tricky);
        // Hints solve it in exactly the fewest pushes.
        while (!b.isSolved) {
          final push = hintFor(b, l.distances)!;
          final behind = push.crate - push.dir.dr * room.width - push.dir.dc;
          if (b.player != behind) expect(b.walkTo(behind), isTrue);
          expect(b.step(push.dir), StepResult.pushed);
        }
        expect(b.pushes, l.fewest);
      }
    });

    test('later levels are trickier', () {
      double average(int level) {
        var sum = 0;
        for (var seed = 0; seed < 4; seed++) {
          // A long budget so a busy machine still searches every room fully.
          sum += generateKotak(level, Random(seed), budget: const Duration(seconds: 30)).tricky;
        }
        return sum / 4;
      }

      expect(average(2), lessThan(average(12)));
    });

    test('a zero budget still returns a solvable level, and hints solve it in the fewest pushes', () {
      final l = generateKotak(20, Random(1), budget: Duration.zero);
      expect(l.fewest, greaterThan(0));
      final b = l.board;
      while (!b.isSolved) {
        final push = hintFor(b, l.distances)!;
        final behind = push.crate - push.dir.dr * b.room.width - push.dir.dc;
        if (b.player != behind) expect(b.walkTo(behind), isTrue);
        expect(b.step(push.dir), StepResult.pushed);
        expect(b.pushes, lessThanOrEqualTo(l.fewest));
      }
      expect(b.pushes, l.fewest);
    });

    test('hintFor falls back to searching when the table has no answer', () {
      final b = small();
      final push = hintFor(b, const {})!;
      expect(b.crates, contains(push.crate));
      expect(hintFor(KotakBoard.parse(['#####', '#\$ .#', '# @ #', '#####']), const {}), isNull);
    });
  });

  group('Tolak Kotak trickiness', () {
    Trickiness measure(KotakBoard b, {bool? complete}) {
      final d = kotakDistances(b.room, b.crates.length);
      return trickiness(b, d.distances, complete: complete ?? d.complete);
    }

    test('a straight corridor is not tricky', () {
      final b = KotakBoard.parse(['#######', '#@\$  .#', '#######']);
      expect(kotakDistances(b.room, 1).complete, isTrue);
      expect(measure(b), (traps: 0, switches: 0, wrongWay: 0));
    });

    // Crate in the middle, goal two to the right. Pushing it up, down or
    // left puts it against a wall it can never leave.
    KotakBoard trapRoom() => KotakBoard.parse(['######', '#    #', '# \$ .#', '#  @ #', '######']);

    test('a push into a dead spot is a trap', () {
      expect(solveKotak(trapRoom())!.length, 2);
      expect(measure(trapRoom()).traps, greaterThanOrEqualTo(1));
    });

    // The only bad push sends the crate into the top-left corner: anyone can
    // see that, so it isn't a trap worth counting.
    test('pushing a crate straight into a corner is not counted as a trap', () {
      final b = KotakBoard.parse(['######', '# \$@.#', '#    #', '######']);
      expect(solveKotak(b)!.length, 2);
      expect(measure(b).traps, 0);
    });

    test('an unfinished search counts no traps', () {
      expect(measure(trapRoom(), complete: false).traps, 0);
    });

    test('two crates solved one after the other count exactly one switch', () {
      final b = KotakBoard.parse(['#######', '#@\$  .#', '#     #', '#  \$ .#', '#######']);
      expect(solveKotak(b)!.length, 5);
      expect(measure(b).switches, 1);
    });

    // Goal left of the crate, but a wall blocks the push: the crate must go
    // down first (away from the goal), then left, then up.
    test('a crate that must first go the wrong way counts it', () {
      final b = KotakBoard.parse(['######', '#    #', '#.\$# #', '#    #', '#  @ #', '######']);
      expect(solveKotak(b)!.length, 3);
      expect(measure(b).wrongWay, greaterThanOrEqualTo(1));
    });

    test('trickScore weights', () {
      expect(trickScore((traps: 1, switches: 1, wrongWay: 1)), 8);
      expect(trickScore((traps: 4, switches: 0, wrongWay: 0)), 4);
    });
  });

  group('Tolak Kotak game', () {
    // Each test starts with nothing saved (progress, best score).
    setUp(() => SharedPreferences.setMockInitialValues({}));

    // Porter at 6, crate at 7, goal at 8 (width 5). One push solves it.
    KotakLevel fixed([int _ = 0]) => KotakLevel(KotakBoard.parse(['#####', '#@\$.#', '#   #', '#####']), 1);
    TolakKotakGame make() => TolakKotakGame(makeLevel: (l) async => fixed(l));

    testWithGame<TolakKotakGame>('starts level 1 with the status pill', make, (g) async {
      await g.ready();
      await g.loadLevel();
      expect(g.level, 1);
      expect(g.status.value, 'Level 1 · Pushes 0 · Target 1');
      expect(g.showStuck, isFalse);
    });

    testWithGame<TolakKotakGame>('a push that solves scores, saves the best and moves on', make, (g) async {
      SharedPreferences.setMockInitialValues({});
      await g.ready();
      await g.loadLevel();
      g.move(Dir.right);
      expect(g.score.value, 40);
      expect(g.busy, isTrue);
      final player = g.current!.board.player;
      g.undo();
      g.restartLevel();
      g.showHint();
      g.move(Dir.left);
      g.tapCell(2 * 5 + 1);
      expect(g.current!.board.player, player);
      expect(g.current!.board.isSolved, isTrue);
      expect(g.hintUsed, isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('tolak_kotak'), 40);
      g.update(2);
      await g.loadLevel();
      expect(g.level, 2);
      expect(g.busy, isFalse);
    });

    testWithGame<TolakKotakGame>('walking does not count a push', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.move(Dir.down);
      expect(g.current!.board.player, 2 * 5 + 1);
      expect(g.status.value, 'Level 1 · Pushes 0 · Target 1');
      g.move(Dir.left); // wall
      expect(g.current!.board.player, 2 * 5 + 1);
    });

    testWithGame<TolakKotakGame>('tapping a floor square walks there; a wall or crate does nothing', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.tapCell(2 * 5 + 3);
      expect(g.current!.board.player, 13);
      g.tapCell(0);
      g.tapCell(7);
      expect(g.current!.board.player, 13);
      expect(g.current!.board.pushes, 0);
    });

    testWithGame<TolakKotakGame>('hint points at the push and caps stars', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.showHint();
      expect(g.hint, (crate: 7, dir: Dir.right));
      g.move(Dir.right);
      expect(g.score.value, 20);
    });

    testWithGame<TolakKotakGame>('a push into a wall is blocked', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.move(Dir.down);
      g.move(Dir.right);
      g.move(Dir.up); // the crate is above, against the top wall
      expect(g.current!.board.pushes, 0);
      g.tapCell(2 * 5 + 1);
      g.move(Dir.up);
      g.move(Dir.right);
      expect(g.current!.board.isSolved, isTrue);
    });

    testWithGame<TolakKotakGame>('undo takes back a push', () {
      return TolakKotakGame(makeLevel: (l) async => KotakLevel(small(), 4));
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.move(Dir.right);
      expect(g.status.value, 'Level 1 · Pushes 1 · Target 4');
      g.undo();
      expect(g.current!.board.pushes, 0);
      expect(g.current!.board.player, 2 * 7 + 2);
      expect(g.status.value, 'Level 1 · Pushes 0 · Target 4');
    });

    testWithGame<TolakKotakGame>('stuck note shows for a cornered crate', () {
      return TolakKotakGame(makeLevel: (l) async => KotakLevel(KotakBoard.parse(['#####', '#\$ .#', '#@  #', '#####']), 1));
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      expect(g.showStuck, isTrue);
    });

    testWithGame<TolakKotakGame>('clearing a level saves where the run is up to', make, (g) async {
      SharedPreferences.setMockInitialValues({});
      await g.ready();
      await g.loadLevel();
      g.move(Dir.right);
      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('tolak_kotak_progress_level'), 2);
      expect(prefs.getInt('tolak_kotak_progress_score'), 40);
    });

    testWithGame<TolakKotakGame>('opening the game continues at the saved level and score', () {
      SharedPreferences.setMockInitialValues({'tolak_kotak_progress_level': 12, 'tolak_kotak_progress_score': 500});
      return make();
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      expect(g.level, 12);
      expect(g.score.value, 500);
      expect(g.status.value, 'Level 12 · Pushes 0 · Target 1');
    });

    testWithGame<TolakKotakGame>('restarting from the pause menu starts over and forgets the progress', () {
      SharedPreferences.setMockInitialValues({'tolak_kotak_progress_level': 12, 'tolak_kotak_progress_score': 500});
      return make();
    }, (g) async {
      await g.ready();
      g.restart();
      await g.loadLevel();
      expect(g.level, 1);
      expect(g.score.value, 0);
      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('tolak_kotak_progress_level'), isNull);
      expect(prefs.getInt('tolak_kotak_progress_score'), isNull);
    });

    final slow = Completer<KotakLevel>();
    testWithGame<TolakKotakGame>('the finished room is cleared while the next level loads', () {
      return TolakKotakGame(makeLevel: (l) => l == 1 ? Future.value(fixed()) : slow.future);
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.move(Dir.right);
      g.update(2);
      expect(g.level, 2);
      expect(g.current, isNull);
      expect(g.status.value, 'Stacking crates…');
      slow.complete(fixed());
      await Future<void>.delayed(Duration.zero);
      expect(g.current, isNotNull);
    });

    var levelTwoWorks = false;
    testWithGame<TolakKotakGame>('after a failed load, Restart tries the same level again', () {
      return TolakKotakGame(makeLevel: (l) {
        if (l == 2 && !levelTwoWorks) return Future.error(StateError('isolate died'));
        return Future.value(fixed());
      });
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.move(Dir.right);
      g.update(2);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(g.current, isNull);
      expect(g.status.value, 'Could not stack the crates. Tap Restart.');
      levelTwoWorks = true;
      g.restartLevel();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(g.level, 2);
      expect(g.current!.board.isSolved, isFalse);
    });

    final gate = Completer<KotakLevel>();
    testWithGame<TolakKotakGame>('a stale level result is dropped', () {
      var calls = 0;
      return TolakKotakGame(makeLevel: (l) => ++calls == 1 ? gate.future : Future.value(fixed()));
    }, (g) async {
      await g.ready();
      g.resetGame();
      await g.loadLevel();
      gate.complete(KotakLevel(KotakBoard.parse(['#####', '#@*.#', '#####']), 9));
      await Future<void>.delayed(Duration.zero);
      expect(g.current!.fewest, 1);
    });

    testWithGame<TolakKotakGame>('a swipe steps; a second finger is ignored', make, (g) async {
      await g.ready();
      await g.loadLevel();
      final at = g.camera.localToGlobal(Vector2.zero()).toOffset();
      g.onDragStart(DragStartEvent(1, g, DragStartDetails(globalPosition: at, localPosition: at)));
      g.onDragStart(DragStartEvent(2, g, DragStartDetails(globalPosition: at, localPosition: at)));
      final down = g.camera.localToGlobal(Vector2(0, 40)).toOffset() - at;
      // Finger 2 swipes down: ignored.
      g.onDragUpdate(DragUpdateEvent(2, g, DragUpdateDetails(globalPosition: at, delta: down)));
      expect(g.current!.board.player, 6);
      // Finger 1 swipes down: one step.
      g.onDragUpdate(DragUpdateEvent(1, g, DragUpdateDetails(globalPosition: at, delta: down)));
      expect(g.current!.board.player, 11);
      g.onDragEnd(DragEndEvent(1, DragEndDetails()));
      g.onDragEnd(DragEndEvent(2, DragEndDetails()));
    });

    testWithGame<TolakKotakGame>('a long phone swipe takes one step, not one per bit of travel', () {
      return TolakKotakGame(makeLevel: (l) async => KotakLevel(KotakBoard.parse(['#######', '#@    #', '#######']), 1));
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      expect(g.current!.board.player, 8);
      final at = g.camera.localToGlobal(Vector2.zero()).toOffset();
      final bit = g.camera.localToGlobal(Vector2(30, 0)).toOffset() - at;
      g.onDragStart(DragStartEvent(1, g, DragStartDetails(globalPosition: at, localPosition: at)));
      // A phone reports a swipe as many small movements.
      for (var i = 0; i < 6; i++) {
        g.onDragUpdate(DragUpdateEvent(1, g, DragUpdateDetails(globalPosition: at, delta: bit)));
      }
      g.onDragEnd(DragEndEvent(1, DragEndDetails()));
      expect(g.current!.board.player, 9);
      // The next swipe takes the next step.
      g.onDragStart(DragStartEvent(1, g, DragStartDetails(globalPosition: at, localPosition: at)));
      g.onDragUpdate(DragUpdateEvent(1, g, DragUpdateDetails(globalPosition: at, delta: bit)));
      g.onDragEnd(DragEndEvent(1, DragEndDetails()));
      expect(g.current!.board.player, 10);
    });
  });

  testWidgets('a real swipe that starts on the floor pushes from where the porter stands', (tester) async {
    final g = TolakKotakGame(makeLevel: (l) async => KotakLevel(KotakBoard.parse(['#####', '#@\$.#', '#   #', '#####']), 1));
    await pumpUntilLoaded(tester, g);
    // Start the swipe on floor square 11, away from the porter on 6.
    final start = g.camera.localToGlobal(g.cellCenter(11)).toOffset();
    await tester.dragFrom(start, const Offset(80, 0));
    // Let the tap recogniser's long-press timer run out.
    await tester.pump(const Duration(seconds: 1));
    expect(g.current!.board.isSolved, isTrue);
  });

  testWidgets('a real tap on the floor still walks there', (tester) async {
    final g = TolakKotakGame(makeLevel: (l) async => KotakLevel(KotakBoard.parse(['#####', '#@\$.#', '#   #', '#####']), 1));
    await pumpUntilLoaded(tester, g);
    await tester.tapAt(g.camera.localToGlobal(g.cellCenter(13)).toOffset());
    // Let the tap recogniser's long-press timer run out.
    await tester.pump(const Duration(seconds: 1));
    expect(g.current!.board.player, 13);
  });

  test('a level maker past its deadline stops searching each room early', () {
    final l = generateKotak(16, Random(1), budget: Duration.zero, elapsed: () => const Duration(hours: 1));
    expect(l.fewest, greaterThan(0));
    expect(l.distances.length, lessThan(5000));
  });

  testWithGame<TolakKotakGame>('a hint with no answer does not cost stars', () {
    return TolakKotakGame(makeLevel: (l) async => KotakLevel(KotakBoard.parse(['#####', '#\$ .#', '#@  #', '#####']), 1));
  }, (g) async {
    await g.ready();
    await g.loadLevel();
    g.showHint();
    expect(g.hint, isNull);
    expect(g.hintUsed, isFalse);
  });

  testWidgets('Tolak Kotak is on the Games tab', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MiniGamesApp());
    await tester.scrollUntilVisible(find.text('Tolak Kotak'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Tolak Kotak'), findsOneWidget);
  });
}
