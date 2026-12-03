import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/tolak_kotak/kotak_logic.dart';

KotakBoard small() => KotakBoard.parse([
  '#######',
  '#     #',
  '# @\$ .#',
  '#  \$  #',
  '#   . #',
  '#######',
]);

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
      expect(kotakSpec(1), (size: 6, crates: 2, lo: 4, hi: 8));
      expect(kotakSpec(4), (size: 7, crates: 3, lo: 9, hi: 15));
      expect(kotakSpec(5), (size: 7, crates: 2, lo: 9, hi: 15));
      expect(kotakSpec(9), (size: 8, crates: 3, lo: 16, hi: 25));
      expect(kotakSpec(16), (size: 9, crates: 3, lo: 26, hi: 80));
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
        expect(solveKotak(b)!.length, l.fewest);
        expect(l.fewest, inInclusiveRange(spec.lo, spec.hi), reason: 'level $level');
      }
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
}
