import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/robot_pantul/pantul_logic.dart';
import 'package:minigame/games/tolak_kotak/kotak_logic.dart' show Dir;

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
  });
}
