import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/fold_punch/fold_logic.dart';
import 'package:minigame/games/fold_punch/fold_punch_game.dart';

void main() {
  test('a square has four mirror lines, a half has two, a triangle one', () {
    expect(FoldPuzzles.symmetryLines(FoldPuzzles.square).length, 4);
    const half = [Offset(0.5, 0), Offset(1, 0), Offset(1, 1), Offset(0.5, 1)];
    expect(FoldPuzzles.symmetryLines(half).length, 2);
    const triangle = [Offset(0, 0), Offset(1, 0), Offset(1, 1)];
    expect(FoldPuzzles.symmetryLines(triangle).length, 1);
  });

  test('folding in half keeps half the paper', () {
    const fold = FoldLine(Offset(0.5, 0.5), Offset(0.5, 1.5), 1);
    final kept = FoldPuzzles.clipKeep(FoldPuzzles.square, fold);
    final area = _area(kept);
    expect(area, closeTo(0.5, 1e-9));
  });

  test('one fold doubles the holes, mirrored across the fold', () {
    const fold = FoldLine(Offset(0.5, 0), Offset(0.5, 1), 1);
    final holes = FoldPuzzles.unfold([const Offset(0.7, 0.3)], [fold]);
    expect(holes.length, 2);
    expect(FoldPuzzles.samePattern(holes, [const Offset(0.7, 0.3), const Offset(0.3, 0.3)]), isTrue);
  });

  test('a diagonal fold mirrors across the diagonal', () {
    const fold = FoldLine(Offset(0, 0), Offset(1, 1), 1);
    final holes = FoldPuzzles.unfold([const Offset(0.8, 0.2)], [fold]);
    expect(FoldPuzzles.samePattern(holes, [const Offset(0.8, 0.2), const Offset(0.2, 0.8)]), isTrue);
  });

  test('every puzzle has one right answer among four different choices', () {
    final maker = FoldPuzzles(rng: Random(3));
    for (var round = 1; round <= 12; round++) {
      for (var k = 0; k < 10; k++) {
        final p = maker.make(round);
        expect(p.folds.length, FoldPuzzles.foldsFor(round));
        expect(p.answer.length, FoldPuzzles.punchesFor(round) << p.folds.length);
        expect(p.options.length, 4);
        expect(FoldPuzzles.samePattern(p.options[p.correct], p.answer), isTrue);
        var matches = 0;
        for (var i = 0; i < 4; i++) {
          if (FoldPuzzles.samePattern(p.options[i], p.answer)) matches++;
          for (var j = i + 1; j < 4; j++) {
            expect(FoldPuzzles.samePattern(p.options[i], p.options[j]), isFalse);
          }
        }
        expect(matches, 1);
        // Every punch sits inside the folded paper, and holes stay on the page.
        for (final h in p.punches) {
          expect(FoldPuzzles.contains(p.shapes.last, h), isTrue);
        }
        for (final h in p.answer) {
          expect(h.dx, inInclusiveRange(0, 1));
          expect(h.dy, inInclusiveRange(0, 1));
        }
      }
    }
  });

  testWithGame<FoldPunchGame>('the folds play, then a right answer scores and a wrong one costs a life', () => FoldPunchGame(rng: Random(1)), (game) async {
    await game.ready();
    expect(game.phase, FoldPhase.folding);
    _run(game, game.foldingDuration + FoldPunchGame.punchTime + 0.2);
    expect(game.phase, FoldPhase.choosing);
    _answer(game, game.puzzle.correct);
    expect(game.score.value, greaterThan(0));
    _run(game, game.unfoldDuration + 2);
    expect(game.round, 2);
    _run(game, game.foldingDuration + FoldPunchGame.punchTime + 0.2);
    for (var k = 0; k < 3; k++) {
      final wrong = (game.puzzle.correct + 1) % 4;
      _answer(game, wrong);
      _run(game, game.unfoldDuration + 2);
      if (!game.isGameOver.value) _run(game, game.foldingDuration + FoldPunchGame.punchTime + 0.2);
    }
    expect(game.lives, 0);
    expect(game.isGameOver.value, isTrue);
  });

  test('folds shrink the paper each time', () {
    final p = FoldPuzzles(rng: Random(5)).make(9);
    for (var i = 1; i < p.shapes.length; i++) {
      expect(_area(p.shapes[i]), closeTo(_area(p.shapes[i - 1]) / 2, 1e-6));
    }
  });
}

void _answer(FoldPunchGame g, int i) => g.choose(i);

void _run(FoldPunchGame g, double seconds) {
  for (var i = 0; i < seconds * 60; i++) {
    g.update(1 / 60);
  }
}

double _area(List<Offset> poly) {
  var a = 0.0;
  for (var i = 0; i < poly.length; i++) {
    final p = poly[i], q = poly[(i + 1) % poly.length];
    a += p.dx * q.dy - q.dx * p.dy;
  }
  return a.abs() / 2;
}
