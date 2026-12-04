import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/permaisuri/queens_level.dart';
import 'package:minigame/games/permaisuri/queens_logic.dart';
import 'package:minigame/games/permaisuri/queens_solver.dart';

/// One answer (checked by brute force): queens on 1, 8, 10, 19, 22.
QueensPuzzle fixture() => QueensPuzzle.parse(['babdd', 'bbbbd', 'cbddd', 'cccdd', 'cceed']);

const List<int> fixtureAnswer = [1, 8, 10, 19, 22];

QueensBoard withQueens(List<int> cells) {
  final b = QueensBoard(fixture());
  for (final c in cells) {
    b.tap(c);
    b.tap(c);
  }
  return b;
}

void main() {
  group('Permaisuri rules', () {
    test('parse numbers regions by first appearance', () {
      final p = fixture();
      expect(p.size, 5);
      expect(p.regions[0], 0);
      expect(p.regions[1], 1);
      expect(p.regionCells[1], [1]);
      expect(p.regionCells.length, 5);
    });

    test('tap cycles empty, cross, queen, empty', () {
      final b = QueensBoard(fixture());
      b.tap(4);
      expect(b.marks[4], Mark.cross);
      b.tap(4);
      expect(b.marks[4], Mark.queen);
      b.tap(4);
      expect(b.marks[4], Mark.empty);
    });

    test('queens in a row, column or region clash', () {
      expect(withQueens([0, 2]).clashes, {0, 2});
      expect(withQueens([0, 10]).clashes, {0, 10});
      expect(withQueens([0, 7]).clashes, {0, 7});
    });

    test('touching queens clash, even across a region border', () {
      expect(withQueens([3, 7]).clashes, {3, 7});
    });

    test('the answer solves it; four queens do not', () {
      final b = withQueens([1, 8, 10, 19]);
      expect(b.solved, isFalse);
      b.tap(22);
      b.tap(22);
      expect(b.solved, isTrue);
      expect(b.clashes, isEmpty);
    });

    test('a stroke paints crosses, never touches queens, and undoes in one go', () {
      final b = withQueens([2]);
      b.strokeStart(0);
      b.strokeOver(1);
      b.strokeOver(2);
      b.strokeOver(1);
      b.strokeOver(3);
      b.strokeEnd();
      expect(b.crosses, {0, 1, 3});
      expect(b.queens, {2});
      expect(b.undo(), isTrue);
      expect(b.crosses, isEmpty);
      expect(b.queens, {2});
    });

    test('a stroke from a cross clears crosses; from a queen does nothing', () {
      final b = QueensBoard(fixture());
      b.tap(0);
      b.tap(1);
      b.strokeStart(0);
      b.strokeOver(1);
      b.strokeEnd();
      expect(b.crosses, isEmpty);
      b.tap(2);
      b.tap(2);
      b.strokeStart(2);
      b.strokeOver(3);
      b.strokeEnd();
      expect(b.marks[3], Mark.empty);
      b.undo(); // the queen's second tap
      b.undo(); // the queen's first tap
      b.undo(); // the clearing stroke
      expect(b.crosses, {0, 1});
    });

    test('undo and restart clear clashes', () {
      final b = withQueens([0, 2]);
      b.undo();
      expect(b.clashes, isEmpty);
      b.tap(2);
      expect(b.clashes, {0, 2});
      b.restart();
      expect(b.marks.every((m) => m == Mark.empty), isTrue);
      expect(b.clashes, isEmpty);
      expect(b.undo(), isFalse);
    });
  });

  group('Permaisuri solver', () {
    QueensPuzzle twoAnswers() => QueensPuzzle.parse(['aaaaa', 'bbaad', 'cccad', 'ecedd', 'eeeee']);

    test('counts answers', () {
      expect(countSolutions(fixture()), 1);
      expect(solveExact(fixture()), fixtureAnswer);
      expect(countSolutions(twoAnswers()), 2);
    });

    test('last square: a one-square colour is a queen', () {
      final step = nextStep(fixture(), {}, {})!;
      expect(step.tier, 1);
      expect(step.queens, {1});
      expect(step.crosses, isEmpty);
      expect(step.reason, contains('orange'));
    });

    test('a placed queen rules out its row, column, colour and neighbours', () {
      final step = stepQueenRules(fixture(), {1}, {})!;
      expect(step.tier, 1);
      expect(step.crosses, {0, 2, 3, 4, 6, 11, 16, 21, 5, 7});
    });

    test('line lock', () {
      final p = twoAnswers();
      expect(nextStep(p, {}, {}, maxTier: 1), isNull);
      final step = stepLineLock(p, {}, {})!;
      expect(step.tier, 2);
      expect(step.crosses, {7, 8, 9});
      expect(step.reason, contains('orange'));
      expect(step.reason, contains('row 2'));
    });

    test('touch-out', () {
      final p = QueensPuzzle.parse(['aabb', 'cabb', 'ccdd', 'ccdd']);
      expect(nextStep(p, {}, {}, maxTier: 2), isNull);
      final step = stepTouchOut(p, {}, {})!;
      expect(step.tier, 3);
      expect(step.crosses, {2});
    });

    test('groups', () {
      final step = stepGroups(QueensPuzzle.parse(['aabc', 'abbc', 'cccd', 'cddd']), {}, {})!;
      expect(step.tier, 4);
      expect(step.crosses, {3, 7});
    });

    test('what-if only rules out squares that cannot hold a queen', () {
      final p = fixture();
      final crosses = <int>{};
      var found = 0;
      for (var step = stepWhatIf(p, {}, crosses); step != null; step = stepWhatIf(p, {}, crosses)) {
        expect(step.tier, 5);
        expect(step.crosses.length, 1);
        expect(fixtureAnswer, isNot(contains(step.crosses.first)));
        crosses.addAll(step.crosses);
        found++;
      }
      expect(found, greaterThan(0));
    });

    test('every step is sound on the fixture, and rating finishes it', () {
      final p = fixture();
      final queens = <int>{}, crosses = <int>{};
      for (var step = nextStep(p, queens, crosses); step != null; step = nextStep(p, queens, crosses)) {
        expect(fixtureAnswer, containsAll(step.queens));
        for (final c in step.crosses) {
          expect(fixtureAnswer, isNot(contains(c)));
        }
        queens.addAll(step.queens);
        crosses.addAll(step.crosses);
      }
      expect(queens, fixtureAnswer.toSet());
      expect(rateQueens(p).solved, isTrue);
    });

    test('hint: wrong queen first, then a cross over the answer, then the next step', () {
      final p = fixture();
      List<Mark> marks(Map<int, Mark> set) => [for (var c = 0; c < 25; c++) set[c] ?? Mark.empty];
      final wrong = queensHint(p, fixtureAnswer, marks({0: Mark.queen, 1: Mark.cross}))!;
      expect(wrong.kind, QueensHintKind.wrongQueen);
      expect(wrong.cells, {0});
      expect(wrong.text, "This queen can't be right. Undo it?");
      final hidden = queensHint(p, fixtureAnswer, marks({1: Mark.cross}))!;
      expect(hidden.kind, QueensHintKind.hiddenQueen);
      expect(hidden.cells, {1});
      expect(hidden.text, 'There must be a queen under this ✕.');
      final step = queensHint(p, fixtureAnswer, marks({}))!;
      expect(step.kind, QueensHintKind.step);
      expect(step.cells, {1});
      expect(queensHint(p, fixtureAnswer, marks({for (final c in fixtureAnswer) c: Mark.queen})), isNull);
    });
  });

  group('Permaisuri levels', () {
    bool connected(QueensPuzzle p, List<int> cells) {
      final seen = {cells.first};
      final todo = [cells.first];
      while (todo.isNotEmpty) {
        final c = todo.removeLast();
        for (final n in [c - p.size, c + p.size, if (p.col(c) > 0) c - 1, if (p.col(c) < p.size - 1) c + 1]) {
          if (n >= 0 && n < p.cellCount && p.regions[n] == p.regions[c] && seen.add(n)) todo.add(n);
        }
      }
      return seen.length == cells.length;
    }

    test('stars by hints', () {
      expect(queensStars(0), 3);
      expect(queensStars(1), 2);
      expect(queensStars(2), 1);
    });

    test('generated levels follow the rules', () {
      for (final level in [1, 4, 9, 16, 26]) {
        final spec = queensSpec(level);
        final l = generateQueens(level, Random(level), budget: const Duration(seconds: 4));
        final p = l.puzzle;
        expect(p.size, spec.size, reason: 'level $level size');
        expect(p.regionCells.length, spec.size);
        for (final cells in p.regionCells) {
          expect(connected(p, cells), isTrue, reason: 'level $level region connected');
        }
        expect(countSolutions(p), 1);
        expect(l.solution, solveExact(p));
        final rating = rateQueens(p);
        expect(rating.solved, isTrue);
        expect(rating.hardest, l.hardest);
        expect(l.hardest, inInclusiveRange(spec.minTier, spec.maxTier), reason: 'level $level tier');
        expect(l.board().marks.every((m) => m == Mark.empty), isTrue);
        final queens = <int>{}, crosses = <int>{};
        for (var step = nextStep(p, queens, crosses); step != null; step = nextStep(p, queens, crosses)) {
          expect(l.solution, containsAll(step.queens));
          expect(step.crosses.any(l.solution.contains), isFalse);
          queens.addAll(step.queens);
          crosses.addAll(step.crosses);
        }
      }
    });

    test('later levels need harder steps', () {
      double mean(int level) {
        var sum = 0;
        for (var s = 0; s < 3; s++) {
          sum += generateQueens(level, Random(50 + s), budget: const Duration(seconds: 2)).hardest;
        }
        return sum / 3;
      }

      expect(mean(26), greaterThan(mean(4)));
    });

    test('8×8 levels need what-if only sometimes', () {
      for (var seed = 0; seed < 3; seed++) {
        expect(generateQueens(17, Random(seed), budget: const Duration(seconds: 2)).hardest, 4, reason: 'odd');
        expect(generateQueens(18, Random(seed), budget: const Duration(seconds: 2)).hardest, 5, reason: 'even');
      }
    });

    test('past its deadline it still returns a one-answer board', () {
      for (var seed = 0; seed < 5; seed++) {
        final l = generateQueens(9, Random(seed), budget: Duration.zero, elapsed: () => const Duration(hours: 1));
        expect(countSolutions(l.puzzle), 1);
        expect(rateQueens(l.puzzle).solved, isTrue);
      }
    });
  });
}
