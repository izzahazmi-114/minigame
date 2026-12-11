import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/shape_turn/shape_turn_logic.dart';

/// True when every cell of [s] can be reached from the first by edge steps.
bool joined(Shape s) {
  final cells = s.cells.toSet();
  final seen = {s.cells.first};
  final todo = [s.cells.first];
  while (todo.isNotEmpty) {
    final (x, y) = todo.removeLast();
    for (final n in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
      if (cells.contains(n) && seen.add(n)) todo.add(n);
    }
  }
  return seen.length == cells.length;
}

void main() {
  group('Shape Turn rules', () {
    test('L is chiral; the straight line and T are not', () {
      expect(Shape([(0, 0), (0, 1), (0, 2), (1, 2)]).isChiral, isTrue);
      expect(Shape([(0, 0), (1, 0), (2, 0), (3, 0)]).isChiral, isFalse);
      expect(Shape([(0, 0), (1, 0), (2, 0), (1, 1)]).isChiral, isFalse);
    });

    test('four turns come back; a turn matches, a mirror does not', () {
      final l = Shape([(0, 0), (0, 1), (0, 2), (1, 2)]);
      expect(l.turned(4).sameAs(l), isTrue);
      expect(l.turned(1).sameAs(l), isFalse);
      expect(l.matchesTurned(l.turned(3)), isTrue);
      expect(l.matchesTurned(l.mirrored().turned(1)), isFalse);
    });

    test('random shapes have the right size, are joined and chiral', () {
      final rng = Random(1);
      for (var n = 4; n <= 7; n++) {
        for (var i = 0; i < 50; i++) {
          final s = Shape.random(n, rng);
          expect(s.cells.length, n);
          expect(s.cells.toSet().length, n);
          expect(joined(s), isTrue);
          expect(s.isChiral, isTrue);
        }
      }
    });

    test('questions: SAME/MIRROR to level 4, three choices from 5, right answer is right', () {
      final t = ShapeTurn(rng: Random(2));
      for (var level = 1; level <= 8; level++) {
        var turnedOriginal = false;
        for (var i = 0; i < 40; i++) {
          final q = t.make(level);
          expect(q.shown.length, level >= 5 ? 3 : 1);
          expect(q.original.cells.length, ShapeTurn.squaresFor(level));
          if (q.shown.length == 1) {
            expect(q.correctChoice, q.original.matchesTurned(q.shown[0]) ? 0 : 1);
          } else {
            final matches = [for (var k = 0; k < 3; k++) if (q.original.matchesTurned(q.shown[k])) k];
            expect(matches, [q.correctChoice]);
          }
          for (var k = 0; k < q.shown.length; k++) {
            expect(q.shown[k].sameAs(q.originalShown), isFalse, reason: 'level $level');
            for (var m = k + 1; m < q.shown.length; m++) {
              expect(q.shown[k].sameAs(q.shown[m]), isFalse);
            }
            if (level == 1) expect([1, 3], contains((q.shownTurns[k] - q.originalTurn) % 4));
          }
          if (level < 7) expect(q.originalTurn, 0);
          if (q.originalTurn != 0) turnedOriginal = true;
        }
        if (level >= 7) expect(turnedOriginal, isTrue);
      }
    });

    test('SAME and MIRROR come up about half the time each', () {
      final t = ShapeTurn(rng: Random(3));
      var same = 0;
      for (var i = 0; i < 200; i++) {
        if (t.make(1).correctChoice == 0) same++;
      }
      expect(same, inInclusiveRange(70, 130));
    });

    test('scoring, streak, lives and timeout', () {
      final t = ShapeTurn(rng: Random(4));
      expect(t.points, 10);
      expect(t.answer(t.question.correctChoice), TurnResult.correct);
      expect(t.correct, 1);
      expect(t.streak, 1);
      t.next();
      expect(t.answer(1 - t.question.correctChoice), TurnResult.wrong);
      expect(t.lives, 2);
      expect(t.streak, 0);
      t.next();
      expect(t.timeout(), TurnResult.timeout);
      expect(t.lives, 1);
      expect(t.over, isFalse);
      t.timeout();
      expect(t.over, isTrue);

      final u = ShapeTurn(rng: Random(5));
      for (var i = 0; i < 5; i++) {
        u.answer(u.question.correctChoice);
        u.next();
      }
      expect(u.level, 2);
      for (var i = 0; i < 40; i++) {
        u.answer(u.question.correctChoice);
        u.next();
      }
      expect(u.level, 8);
    });

    test('card time runs from 6 s down to 3.2 s', () {
      expect(ShapeTurn.cardTime(1), 6.0);
      expect(ShapeTurn.cardTime(8), closeTo(3.2, 1e-9));
    });
  });
}
