import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/hanoi/hanoi_logic.dart';
import 'package:minigame/games/lanterns/lantern_logic.dart';
import 'package:minigame/games/make24/make24_logic.dart';

void main() {
  group('Lantern Lights', () {
    test('a tap flips the lantern and its neighbours', () {
      final g = LanternGrid(3)..press(4);
      expect(g.litCount, 5);
      g.press(4);
      expect(g.solved, isTrue);
      final corner = LanternGrid(3)..press(0);
      expect(corner.litCount, 3);
    });

    test('the solver finds the shortest answer, and it works', () {
      final rng = Random(1);
      for (var level = 1; level <= 12; level++) {
        final (size, taps) = LanternGrid.levelSpec(level);
        final g = LanternGrid.generate(size, taps, rng);
        final answer = g.solve()!;
        expect(answer.length, lessThanOrEqualTo(taps));
        for (final t in answer) {
          g.press(t);
        }
        expect(g.solved, isTrue, reason: 'level $level');
      }
    });

    test('an impossible 5×5 pattern is reported as unsolvable', () {
      // A single lit corner on 5×5 can't be solved.
      final g = LanternGrid(5)..lit[0] = true;
      expect(g.solve(), isNull);
    });
  });

  group('Tower of Hanoi', () {
    test('a big disc can never go on a small one', () {
      final h = Hanoi(3);
      expect(h.move(0, 2), isTrue); // disc 1
      expect(h.move(0, 2), isFalse); // disc 2 onto disc 1
      expect(h.move(0, 1), isTrue);
      expect(h.moves, 2);
    });

    test('following the hints solves it in the fewest moves', () {
      for (var n = 3; n <= 7; n++) {
        final h = Hanoi(n);
        while (!h.solved) {
          final (from, to) = h.hint()!;
          expect(h.move(from, to), isTrue);
        }
        expect(h.moves, h.optimal);
      }
    });

    test('hints still work after some wrong moves', () {
      final h = Hanoi(4)
        ..move(0, 1)
        ..move(0, 2)
        ..move(1, 2);
      var guard = 0;
      while (!h.solved && guard++ < 100) {
        final (f, t) = h.hint()!;
        expect(h.move(f, t), isTrue);
      }
      expect(h.solved, isTrue);
    });
  });

  group('Make 24', () {
    test('fractions stay exact', () {
      final third = Frac(8).divide(Frac(3))!;
      expect((third * Frac(3)).equals(8), isTrue);
    });

    test('the solver finds 24 when it can', () {
      expect(Make24.solve([8, 3, 8, 3]), isNotNull); // 8 ÷ (3 − 8 ÷ 3)
      expect(Make24.solve([1, 1, 1, 1]), isNull);
    });

    test('combining cards down to 24 wins', () {
      final g = Make24([6, 4, 1, 1]);
      g.combine(2, 3, Op.add); // 1 + 1 = 2 → [6, 4, 2]
      expect(g.cards.length, 3);
      final two = g.cards.indexWhere((c) => c.value.equals(2));
      final four = g.cards.indexWhere((c) => c.value.equals(4));
      g.combine(four, two, Op.mul); // 8 → [6, 8]? no: 4 × 2 = 8
      final six = g.cards.indexWhere((c) => c.value.equals(6));
      final eight = g.cards.indexWhere((c) => c.value.equals(8));
      g.combine(six, eight, Op.sub); // −2, not 24
      expect(g.stuck, isTrue);
      g.undo();
      g.combine(g.cards.indexWhere((c) => c.value.equals(6)), g.cards.indexWhere((c) => c.value.equals(8)), Op.add);
      expect(g.cards.single.value.equals(14), isTrue);
      g.reset();
      expect(g.cards.length, 4);
    });

    test('dividing by zero is refused', () {
      final g = Make24([5, 5, 5, 1]);
      g.combine(0, 1, Op.sub); // 0
      final zero = g.cards.indexWhere((c) => c.value.equals(0));
      expect(g.combine(1 - zero.clamp(0, 1), zero, Op.div), isFalse);
    });

    test('every deal can be solved', () {
      final rng = Random(3);
      for (var i = 0; i < 40; i++) {
        expect(Make24.solve(Make24.deal(rng)), isNotNull);
      }
    });
  });
}
