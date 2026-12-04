import 'dart:async';
import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/extensions.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/robot_pantul/pantul_logic.dart';
import 'package:minigame/games/robot_pantul/robot_pantul_game.dart';
import 'package:minigame/main.dart';
import 'package:minigame/services/high_scores.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Robot Pantul rules', () {
    test('a robot slides to the board edge', () {
      final b = PantulBoard.parse(['0...', '....', '....', '...*']);
      expect(b.move(0, Dir.right), isTrue);
      expect(b.robots[0], 3);
      expect(b.moves, 1);
    });

    test('a robot stops before a block and before another robot', () {
      final b = PantulBoard.parse(['0.#.', '....', '1...', '...*']);
      b.move(0, Dir.right);
      expect(b.robots[0], 1);
      b.move(0, Dir.left);
      expect(b.robots[0], 0);
      b.move(0, Dir.down);
      expect(b.robots[0], 4);
    });

    test('an edge wall stops a robot from both sides', () {
      final a = PantulBoard.parse(['0...', '....', '....', '1..*'], walls: {(1, Dir.right)});
      a.move(0, Dir.right);
      expect(a.robots[0], 1);
      final b = PantulBoard.parse(['...0', '....', '....', '1..*'], walls: {(1, Dir.right)});
      b.move(0, Dir.left);
      expect(b.robots[0], 2);
    });

    test('a move that goes nowhere is not counted', () {
      final b = PantulBoard.parse(['0...', '....', '....', '...*']);
      expect(b.move(0, Dir.left), isFalse);
      expect(b.moves, 0);
      expect(b.undo(), isFalse);
    });

    test('sliding over the goal does not win; stopping on it does', () {
      final a = PantulBoard.parse(['0.*.', '....', '....', '....']);
      a.move(0, Dir.right);
      expect(a.robots[0], 3);
      expect(a.solved, isFalse);
      final b = PantulBoard.parse(['0.*#', '....', '....', '....']);
      b.move(0, Dir.right);
      expect(b.robots[0], 2);
      expect(b.solved, isTrue);
    });

    test('a helper on the goal does not win', () {
      final b = PantulBoard.parse(['1.*#', '0...', '....', '....']);
      b.move(1, Dir.right);
      expect(b.robots[1], 2);
      expect(b.solved, isFalse);
    });

    test('undo and restart', () {
      final b = PantulBoard.parse(['0...', '....', '....', '...*']);
      b.move(0, Dir.right);
      b.move(0, Dir.down);
      expect(b.undo(), isTrue);
      expect(b.robots[0], 3);
      expect(b.moves, 1);
      b.restart();
      expect(b.robots, [0]);
      expect(b.moves, 0);
    });

    test('stars', () {
      expect(pantulStars(5, 5, hintUsed: false), 3);
      expect(pantulStars(7, 5, hintUsed: false), 2);
      expect(pantulStars(8, 5, hintUsed: false), 1);
      expect(pantulStars(5, 5, hintUsed: true), 1);
    });

    test('keys are unique per position', () {
      expect(pantulKey([0, 1]), isNot(pantulKey([1, 0])));
    });
  });

  group('Robot Pantul solver and levels', () {
    PantulBoard helperBoard() => PantulBoard.parse(['..0..', '.....', '..*..', '1..#.', '.....']);

    test('solves a target-only board in the fewest moves', () {
      final b = PantulBoard.parse(['0..#', '....', '....', '..*.']);
      expect(solvePantul(b.grid, b.robots), [(robot: 0, dir: Dir.right), (robot: 0, dir: Dir.down)]);
      expect(targetAloneCanWin(b.grid, b.robots), isTrue);
    });

    test('needs a helper as a stopper', () {
      final b = helperBoard();
      expect(targetAloneCanWin(b.grid, b.robots), isFalse);
      final path = solvePantul(b.grid, b.robots)!;
      expect(path, [(robot: 1, dir: Dir.right), (robot: 0, dir: Dir.down)]);
      for (final m in path) {
        b.move(m.robot, m.dir);
      }
      expect(b.solved, isTrue);
    });

    test('already solved returns an empty list; unsolvable returns null', () {
      final a = PantulBoard.parse(['@...', '....', '....', '....']);
      expect(solvePantul(a.grid, a.robots), isEmpty);
      final b = PantulBoard.parse(['0.#.', '.#*#', '..#.', '....']);
      expect(solvePantul(b.grid, b.robots), isNull);
    });

    test('trickiness counts helper moves, switches and near misses', () {
      final b = helperBoard();
      final t = pantulTrickiness(b.grid, b.robots, solvePantul(b.grid, b.robots)!);
      expect(t, (helperMoves: 1, switches: 1, nearMisses: 1));
      expect(pantulTrickScore(t), 7);
    });

    test('generated levels follow the rules', () {
      for (final level in [1, 2, 5, 10, 16]) {
        final spec = pantulSpec(level);
        final l = generatePantul(level, Random(level), budget: const Duration(seconds: 4));
        final g = l.grid;
        expect(g.size, spec.size, reason: 'level $level size');
        expect(l.robots.length, spec.robots);
        expect(l.robots.toSet().length, l.robots.length);
        expect(l.robots.any(g.blocks.contains), isFalse);
        expect(g.blocks.contains(g.goal), isFalse);
        expect(l.robots[0], isNot(g.goal));
        expect(solvePantul(g, l.robots)!.length, l.fewest);
        expect(l.fewest, inInclusiveRange(spec.minMoves, spec.maxMoves), reason: 'level $level fewest');
        if (level >= 4) expect(targetAloneCanWin(g, l.robots), isFalse, reason: 'level $level helper');
        expect(l.board().moves, 0);
      }
    });

    test('later levels are trickier on average', () {
      double mean(int level) {
        var sum = 0;
        for (var s = 0; s < 4; s++) {
          sum += generatePantul(level, Random(100 + s), budget: const Duration(seconds: 2)).tricky;
        }
        return sum / 4;
      }

      expect(mean(16), greaterThan(mean(4)));
    });

    test('past its deadline, a level 4+ board still needs a helper', () {
      for (var seed = 0; seed < 10; seed++) {
        final l = generatePantul(5, Random(seed), budget: Duration.zero, elapsed: () => const Duration(hours: 1));
        expect(targetAloneCanWin(l.grid, l.robots), isFalse, reason: 'seed $seed');
        expect(solvePantul(l.grid, l.robots)!.length, l.fewest);
      }
    });
  });

  group('Robot Pantul game', () {
    // Each test starts with nothing saved (progress, best score).
    setUp(() => SharedPreferences.setMockInitialValues({}));

    // Target at 0, goal at 2 (a block at 3 stops it there), helper at 8.
    // One move solves it: target right.
    PantulLevel fixed([int _ = 0]) {
      final b = PantulBoard.parse(['0.*#', '....', '1...', '....']);
      return PantulLevel(b.grid, b.robots, 1);
    }

    RobotPantulGame make() => RobotPantulGame(makeLevel: (l) async => fixed(l));

    testWithGame<RobotPantulGame>('starts level 1 with the status pill and the target selected', make, (g) async {
      await g.ready();
      await g.loadLevel();
      expect(g.level, 1);
      expect(g.status.value, 'Level 1 · Moves 0 · Target 1');
      expect(g.selected, 0);
    });

    testWithGame<RobotPantulGame>('a solving move scores, saves best and progress, and moves on', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.move(Dir.right);
      expect(g.score.value, 40);
      expect(g.busy, isTrue);
      g.undo();
      g.restartLevel();
      g.showHint();
      g.move(Dir.left);
      g.select(1);
      expect(g.board!.solved, isTrue);
      expect(g.board!.moves, 1);
      expect(g.selected, 0);
      expect(g.hintUsed, isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('robot_pantul'), 40);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('robot_pantul_progress_level'), 2);
      expect(prefs.getInt('robot_pantul_progress_score'), 40);
      g.update(3);
      await g.loadLevel();
      expect(g.level, 2);
      expect(g.busy, isFalse);
    });

    testWithGame<RobotPantulGame>('a blocked swipe is not a move', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.moveRobot(0, Dir.left);
      expect(g.status.value, 'Level 1 · Moves 0 · Target 1');
      expect(g.busy, isFalse);
      expect(g.board!.moves, 0);
    });

    testWithGame<RobotPantulGame>('input is ignored while a robot slides', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.select(1);
      g.move(Dir.right);
      expect(g.busy, isTrue);
      g.move(Dir.down);
      g.select(0);
      g.undo();
      expect(g.board!.moves, 1);
      expect(g.selected, 1);
      g.update(1);
      expect(g.busy, isFalse);
      expect(g.board!.robots[1], 11);
      expect(g.status.value, 'Level 1 · Moves 1 · Target 1');
    });

    testWithGame<RobotPantulGame>('tapping a robot selects it; tapping floor does not', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.tapCell(8);
      expect(g.selected, 1);
      g.tapCell(5);
      expect(g.selected, 1);
    });

    testWithGame<RobotPantulGame>('undo and restart put robots back and keep the level going', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.moveRobot(1, Dir.right);
      g.update(1);
      g.undo();
      expect(g.board!.robots, [0, 8]);
      expect(g.status.value, 'Level 1 · Moves 0 · Target 1');
      g.moveRobot(1, Dir.up);
      g.update(1);
      g.restartLevel();
      expect(g.board!.robots, [0, 8]);
      expect(g.selected, 0);
    });

    testWithGame<RobotPantulGame>('hint points at the move and caps stars', make, (g) async {
      await g.ready();
      await g.loadLevel();
      g.showHint();
      expect(g.hint, (robot: 0, dir: Dir.right));
      expect(g.hintUsed, isTrue);
      g.move(Dir.right);
      expect(g.score.value, 20);
    });

    testWithGame<RobotPantulGame>('hint follows the level\'s own solution while the board is still on it', () {
      return RobotPantulGame(makeLevel: (l) async {
        final f = fixed();
        // A made-up stored solution, to show where the hint comes from.
        return PantulLevel(f.grid, f.robots, 1, 0, const [(robot: 1, dir: Dir.up)]);
      });
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.showHint();
      expect(g.hint, (robot: 1, dir: Dir.up));
      // Off the stored path: the hint comes from solving.
      g.moveRobot(1, Dir.right);
      g.update(1);
      g.showHint();
      expect(g.hint, (robot: 0, dir: Dir.right));
    });

    testWithGame<RobotPantulGame>('hint with no solution changes nothing', () {
      return RobotPantulGame(makeLevel: (l) async {
        final b = PantulBoard.parse(['0.#.', '.#*#', '..#.', '....']);
        return PantulLevel(b.grid, b.robots, 1);
      });
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.showHint();
      expect(g.hint, isNull);
      expect(g.hintUsed, isFalse);
      expect(g.status.value, 'No quick hint here. Try Restart.');
    });

    testWithGame<RobotPantulGame>('opening the game continues at the saved level and score', () {
      SharedPreferences.setMockInitialValues({'robot_pantul_progress_level': 12, 'robot_pantul_progress_score': 500});
      return make();
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      expect(g.level, 12);
      expect(g.score.value, 500);
      expect(g.status.value, 'Level 12 · Moves 0 · Target 1');
    });

    testWithGame<RobotPantulGame>('restarting from the pause menu starts over and forgets the progress', () {
      SharedPreferences.setMockInitialValues({'robot_pantul_progress_level': 12, 'robot_pantul_progress_score': 500});
      return make();
    }, (g) async {
      await g.ready();
      g.restart();
      await g.loadLevel();
      expect(g.level, 1);
      expect(g.score.value, 0);
      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('robot_pantul_progress_level'), isNull);
      expect(prefs.getInt('robot_pantul_progress_score'), isNull);
    });

    final slow = Completer<PantulLevel>();
    testWithGame<RobotPantulGame>('the finished board is cleared while the next level loads', () {
      return RobotPantulGame(makeLevel: (l) => l == 1 ? Future.value(fixed()) : slow.future);
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.move(Dir.right);
      g.update(3);
      expect(g.level, 2);
      expect(g.current, isNull);
      expect(g.status.value, 'Building the board…');
      g.move(Dir.down);
      g.tapCell(8);
      g.showHint();
      slow.complete(fixed());
      await Future<void>.delayed(Duration.zero);
      expect(g.current, isNotNull);
      expect(g.board!.moves, 0);
    });

    var levelTwoWorks = false;
    testWithGame<RobotPantulGame>('after a failed load, Restart tries the same level again', () {
      return RobotPantulGame(makeLevel: (l) {
        if (l == 2 && !levelTwoWorks) return Future.error(StateError('isolate died'));
        return Future.value(fixed());
      });
    }, (g) async {
      await g.ready();
      await g.loadLevel();
      g.move(Dir.right);
      g.update(3);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(g.current, isNull);
      expect(g.status.value, 'Could not build the board. Tap Restart.');
      levelTwoWorks = true;
      g.restartLevel();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(g.level, 2);
      expect(g.board!.solved, isFalse);
    });

    final gate = Completer<PantulLevel>();
    testWithGame<RobotPantulGame>('a stale level result is dropped', () {
      var calls = 0;
      return RobotPantulGame(makeLevel: (l) => ++calls == 1 ? gate.future : Future.value(fixed()));
    }, (g) async {
      await g.ready();
      g.resetGame();
      await g.loadLevel();
      final other = PantulBoard.parse(['0..*', '....', '....', '....']);
      gate.complete(PantulLevel(other.grid, other.robots, 9));
      await Future<void>.delayed(Duration.zero);
      expect(g.current!.fewest, 1);
    });

    testWithGame<RobotPantulGame>('swiping on a robot moves that robot; a second finger is ignored', make, (g) async {
      await g.ready();
      await g.loadLevel();
      final at = g.camera.localToGlobal(g.cellCenter(8)).toOffset();
      g.onDragStart(DragStartEvent(1, g, DragStartDetails(globalPosition: at, localPosition: at)));
      g.onDragStart(DragStartEvent(2, g, DragStartDetails(globalPosition: at, localPosition: at)));
      final right = g.camera.localToGlobal(g.cellCenter(8) + Vector2(40, 0)).toOffset() - at;
      // Finger 2 swipes: ignored.
      g.onDragUpdate(DragUpdateEvent(2, g, DragUpdateDetails(globalPosition: at, delta: right)));
      expect(g.board!.moves, 0);
      // Finger 1 swipes right from robot 1: robot 1 slides.
      g.onDragUpdate(DragUpdateEvent(1, g, DragUpdateDetails(globalPosition: at, delta: right)));
      expect(g.selected, 1);
      expect(g.board!.robots[1], 11);
      // Keeping the finger moving does not make a second move.
      g.update(1);
      g.onDragUpdate(DragUpdateEvent(1, g, DragUpdateDetails(globalPosition: at, delta: right)));
      expect(g.board!.moves, 1);
      g.onDragEnd(DragEndEvent(1, DragEndDetails()));
      g.onDragEnd(DragEndEvent(2, DragEndDetails()));
    });

    testWithGame<RobotPantulGame>('a swipe on empty floor moves the selected robot', make, (g) async {
      await g.ready();
      await g.loadLevel();
      final at = g.camera.localToGlobal(g.cellCenter(13)).toOffset();
      g.onDragStart(DragStartEvent(1, g, DragStartDetails(globalPosition: at, localPosition: at)));
      final right = g.camera.localToGlobal(g.cellCenter(13) + Vector2(40, 0)).toOffset() - at;
      g.onDragUpdate(DragUpdateEvent(1, g, DragUpdateDetails(globalPosition: at, delta: right)));
      expect(g.board!.solved, isTrue);
    });
  });

  testWidgets('Robot Pantul is on the Games tab', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MiniGamesApp());
    await tester.scrollUntilVisible(find.text('Robot Pantul'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Robot Pantul'), findsOneWidget);
  });
}
