import 'dart:async';
import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flame/events.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/jalan_sesak/jalan_sesak_game.dart';
import 'package:minigame/games/jalan_sesak/jam_logic.dart';
import 'package:minigame/main.dart';
import 'package:minigame/services/high_scores.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Your car at (2,0) and a vertical lorry at col 3 rows 1-3 blocking it.
JamBoard blocked() => JamBoard([
  const Vehicle(row: 2, col: 0, length: 2, horizontal: true),
  const Vehicle(row: 1, col: 3, length: 3, horizontal: false),
]);

void main() {
  group('Jalan Sesak rules', () {
    test('slideRange stops at walls and the first blocker', () {
      final b = blocked();
      expect(b.slideRange(0), (0, 1));
      expect(b.slideRange(1), (-1, 2));
    });

    test('move rejects zero and out-of-range deltas and counts real moves', () {
      final b = blocked();
      expect(b.move(0, 0), isFalse);
      expect(b.move(0, 3), isFalse);
      expect(b.moves, 0);
      expect(b.canUndo, isFalse);
      expect(b.move(1, 2), isTrue);
      expect(b.moves, 1);
    });

    test('solved when your car reaches column 4; undo and restart', () {
      final b = blocked();
      b.move(1, 2);
      b.move(0, 4);
      expect(b.isSolved, isTrue);
      b.undo();
      expect(b.isSolved, isFalse);
      expect(b.moves, 1);
      b.restart();
      expect(b.moves, 0);
      expect(b.vehicles[1].row, 1);
      expect(b.canUndo, isFalse);
    });

    test('vehicleAt finds the vehicle covering a cell', () {
      final b = blocked();
      expect(b.vehicleAt(2, 1), 0);
      expect(b.vehicleAt(3, 3), 1);
      expect(b.vehicleAt(0, 0), isNull);
    });

    test('solve finds the fewest moves', () {
      expect(solve(blocked())!.length, 2);
      expect(solve(blocked())!.first, (vehicle: 1, delta: 2));
      final open = JamBoard([const Vehicle(row: 2, col: 0, length: 2, horizontal: true)]);
      expect(solve(open)!.length, 1);
      open.move(0, 4);
      expect(solve(open), isEmpty);
    });

    test('solve returns null when boxed in or over budget', () {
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
  });

  group('Jalan Sesak levels', () {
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
        // A long budget so a busy machine still reaches the band.
        final l = generateLevel(level, rng, budget: const Duration(seconds: 30));
        final b = l.board;
        expect(b.isSolved, isFalse);
        final car = b.vehicles.first;
        expect(car.row, JamBoard.exitRow);
        expect(car.horizontal, isTrue);
        expect(car.length, 2);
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
        expect(l.fewest, inInclusiveRange(lo, hi), reason: 'level $level');
      }
    });

    test('a tiny budget still returns a solvable level', () {
      final l = generateLevel(20, Random(1), budget: Duration.zero);
      expect(solve(l.board)!.length, l.fewest);
      expect(l.fewest, greaterThan(0));
    });
  });

  group('Jalan Sesak game', () {
    final asked = <int>[];
    JamLevel fixed(int _) => JamLevel(blocked(), 2);
    JalanSesakGame make() => JalanSesakGame(makeLevel: (l) async => fixed(l));

    testWithGame<JalanSesakGame>('starts level 1 with the status pill', make, (g) async {
      await g.ready();
      await g.loadLevel();
      expect(g.level, 1);
      expect(g.status.value, 'Level 1 · Moves 0 · Target 2');
    });

    testWithGame<JalanSesakGame>('drag past a blocker stops at it; no-move drags are not counted', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.dragVehicle(0, 4);
      expect(g.current!.board.vehicles[0].col, 1);
      expect(g.current!.board.moves, 1);
      g.dragVehicle(0, 0);
      g.dragVehicle(0, 5); // already against the lorry: nothing happens
      g.dragVehicle(0, -1);
      g.dragVehicle(0, -1); // against the wall
      expect(g.current!.board.vehicles[0].col, 0);
      expect(g.current!.board.moves, 2);
      expect(g.status.value, 'Level 1 · Moves 2 · Target 2');
    });

    testWithGame<JalanSesakGame>('solving scores 3 stars and moves on', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.dragVehicle(1, 2);
      g.dragVehicle(0, 4);
      expect(g.score.value, 10 * 1 + 10 * 3);
      expect(g.busy, isTrue);
      g.undo();
      g.restartLevel();
      g.showHint();
      expect(g.current!.board.isSolved, isTrue);
      expect(g.hintUsed, isFalse);
      g.update(2);
      await g.loadLevel();
      expect(g.level, 2);
      expect(g.busy, isFalse);
    });

    testWithGame<JalanSesakGame>('undo and restart put vehicles back', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.dragVehicle(1, 2);
      g.undo();
      expect(g.current!.board.moves, 0);
      g.dragVehicle(1, 2);
      g.dragVehicle(1, -3);
      g.restartLevel();
      expect(g.current!.board.vehicles[1].row, 1);
    });

    testWithGame<JalanSesakGame>('hint points at a first move and caps stars', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.showHint();
      expect(g.hint, (vehicle: 1, delta: 2));
      g.dragVehicle(1, 2);
      g.dragVehicle(0, 4);
      expect(g.score.value, 10 * 1 + 10 * 1);
    });

    testWithGame<JalanSesakGame>('a hint with no answer shows nothing but still caps stars', () {
      return JalanSesakGame(makeLevel: (l) async => JamLevel(JamBoard([
        const Vehicle(row: 2, col: 0, length: 2, horizontal: true),
        const Vehicle(row: 0, col: 3, length: 3, horizontal: false),
        const Vehicle(row: 3, col: 3, length: 3, horizontal: false),
      ]), 1));
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.showHint();
      expect(g.hint, isNull);
      expect(g.hintUsed, isTrue);
    });

    testWithGame<JalanSesakGame>('a solved level saves the best score', make, (g) async {
      SharedPreferences.setMockInitialValues({});
      await g.ready();
      await g.loadLevel();
      g.dragVehicle(1, 2);
      g.dragVehicle(0, 4);
      expect(g.best.value, 40);
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('jalan_sesak'), 40);
    });

    test('on the web the level maker keeps to its time, so the screen never freezes for long', () {
      // Levels and seeds that took 1.5 to 3 seconds when one search could
      // run on past the budget.
      const slow = [(5, 3), (5, 7), (6, 6), (6, 10), (9, 1), (10, 7), (10, 11), (11, 0), (11, 4), (12, 6), (12, 10), (13, 1), (18, 0), (18, 9)];
      for (final (level, s) in slow) {
        final clock = Stopwatch()..start();
        final l = generateLevelIsolate((level, s * 997 + level, true));
        expect(clock.elapsedMilliseconds, lessThan(1000), reason: 'level $level seed $s');
        expect(solve(l.board)!.length, l.fewest);
        expect(l.fewest, greaterThan(0));
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('level makers get a short budget on the web, where they share the screen thread', () {
      expect(levelBudget(3, web: false), const Duration(milliseconds: 3000));
      expect(levelBudget(16, web: false), const Duration(milliseconds: 6000));
      expect(levelBudget(3, web: true), const Duration(milliseconds: 300));
      expect(levelBudget(16, web: true), const Duration(milliseconds: 300));
    });

    testWithGame<JalanSesakGame>('the level after next is only made once the new level has been on screen a moment', () {
      return JalanSesakGame(makeLevel: (l) {
        asked.add(l);
        return Future.value(fixed(l));
      });
    }, (g) async {
      await g.ready();
      asked.clear();
      await g.loadLevel();
      expect(asked, [1]);
      // On the web the level maker runs on the screen's thread: starting it
      // straight away froze the last picture (your car at the exit).
      g.update(JalanSesakGame.prefetchDelay - 0.1);
      expect(asked, [1]);
      g.update(0.2);
      expect(asked, [1, 2]);
      g.update(5);
      expect(asked, [1, 2], reason: 'asked once');
      g.dragVehicle(1, 2);
      g.dragVehicle(0, 4);
      g.update(2);
      await Future<void>.delayed(Duration.zero);
      expect(g.level, 2);
      expect(asked, [1, 2], reason: 'level 2 came from the one made ahead');
      g.update(JalanSesakGame.prefetchDelay + 0.1);
      expect(asked, [1, 2, 3]);
    });

    final slow = Completer<JamLevel>();
    testWithGame<JalanSesakGame>('the finished board is cleared while the next level loads', () {
      return JalanSesakGame(makeLevel: (l) => l == 1 ? Future.value(fixed(l)) : slow.future);
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.dragVehicle(1, 2);
      g.dragVehicle(0, 4);
      g.update(2);
      expect(g.level, 2);
      expect(g.current, isNull);
      slow.complete(fixed(2));
      await Future<void>.delayed(Duration.zero);
      expect(g.current, isNotNull);
    });

    var levelTwoWorks = false;
    testWithGame<JalanSesakGame>('after a failed load, Restart tries the same level again', () {
      return JalanSesakGame(makeLevel: (l) {
        if (l == 2 && !levelTwoWorks) return Future.error(StateError('isolate died'));
        return Future.value(fixed(l));
      });
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.dragVehicle(1, 2);
      g.dragVehicle(0, 4);
      g.update(2);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(g.current, isNull);
      expect(g.status.value, 'Could not park the cars. Tap Restart.');
      levelTwoWorks = true;
      g.restartLevel();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(g.level, 2);
      expect(g.current!.board.isSolved, isFalse);
    });

    testWithGame<JalanSesakGame>('a second finger does not take over the first drag', make, (g) async {
      await g.ready();
      await g.loadLevel();
      Offset screen(int row, int col) {
        final w = JalanSesakGame.boardOrigin + Vector2((col + 0.5) * 60, (row + 0.5) * 60);
        return g.camera.localToGlobal(w).toOffset();
      }

      // Finger 1 on the lorry, finger 2 lands on your car.
      g.onDragStart(DragStartEvent(1, g, DragStartDetails(globalPosition: screen(1, 3), localPosition: screen(1, 3))));
      g.onDragStart(DragStartEvent(2, g, DragStartDetails(globalPosition: screen(2, 1), localPosition: screen(2, 1))));
      expect(g.dragging, 1);
      // Finger 2 moving or lifting does nothing.
      g.onDragUpdate(DragUpdateEvent(2, g, DragUpdateDetails(globalPosition: screen(2, 1), delta: const Offset(200, 0))));
      g.onDragEnd(DragEndEvent(2, DragEndDetails()));
      expect(g.current!.board.moves, 0);
      // Finger 1 slides the lorry down two cells.
      final down = screen(3, 3) - screen(1, 3);
      g.onDragUpdate(DragUpdateEvent(1, g, DragUpdateDetails(globalPosition: screen(1, 3), delta: down)));
      g.onDragEnd(DragEndEvent(1, DragEndDetails()));
      expect(g.current!.board.vehicles[1].row, 3);
      expect(g.current!.board.vehicles[0].col, 0);
    });

    final gate = Completer<JamLevel>();
    testWithGame<JalanSesakGame>('a stale level result is dropped', () {
      var calls = 0;
      return JalanSesakGame(makeLevel: (l) => ++calls == 1 ? gate.future : Future.value(fixed(l)));
    }, (g) async {
      await g.ready();
      g.resetGame();
      await g.loadLevel();
      // The first request (from loading the game) finishes last.
      gate.complete(JamLevel(JamBoard([const Vehicle(row: 2, col: 3, length: 2, horizontal: true)]), 1));
      await Future<void>.delayed(Duration.zero);
      expect(g.current!.fewest, 2);
      expect(g.busy, isFalse);
    });
  });

  testWidgets('Jalan Sesak is on the Games tab', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MiniGamesApp());
    await tester.scrollUntilVisible(find.text('Jalan Sesak'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Jalan Sesak'), findsOneWidget);
  });
}
