import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/moves/knead.dart';
import 'package:minigame/cooking/moves/stir.dart';

Offset onCircle(double a) => Offset(cos(a) * 80, sin(a) * 80);

/// Stirs a quarter turn every 0.1 s until done (or [limit] seconds).
void stirSteadily(void Function(Offset, Offset) stroke, void Function(double) tick, bool Function() done, {double limit = 60}) {
  var a = 0.0;
  for (var t = 0.0; t < limit && !done(); t += 0.1) {
    stroke(onCircle(a), onCircle(a + pi / 2));
    a += pi / 2;
    tick(0.1);
  }
}

void main() {
  group('stir', () {
    test('turns needed follow the step length', () {
      expect(StirLogic(seconds: 20, heat: false).turnsNeeded, 8);
      expect(StirLogic(seconds: 60, heat: true).turnsNeeded, 24);
      expect(StirLogic(seconds: 2, heat: false).turnsNeeded, 4);
    });

    test('steady circles finish with 3', () {
      final s = StirLogic(seconds: 20, heat: true);
      stirSteadily(s.stroke, s.tick, () => s.done);
      expect(s.done, isTrue);
      expect(s.failed, isFalse);
      expect(s.grade, 3);
    });

    test('no stirring with heat burns and fails', () {
      final s = StirLogic(seconds: 20, heat: true);
      for (var i = 0; i < 8; i++) {
        s.tick(1);
      }
      expect(s.failed, isTrue);
    });

    test('stirring cools the pot', () {
      final s = StirLogic(seconds: 20, heat: true)..tick(3);
      final hot = s.heatLevel;
      s.stroke(onCircle(0), onCircle(pi));
      expect(s.heatLevel, lessThan(hot));
    });

    test('no-heat stir never fails', () {
      final s = StirLogic(seconds: 20, heat: false)..tick(100);
      expect(s.failed, isFalse);
      expect(s.heatLevel, 0);
    });

    testWithGame<StirGame>('stirring the pot finishes the step', () => StirGame(const MoveSpec(kind: MoveKind.stir, instruction: 'Stir.', food: FoodId.milo)), (game) async {
      stirSteadily((a, b) => game.stir(a + StirGame.potCenter, b + StirGame.potCenter), game.update, () => game.isDone);
      expect(game.outcome.value, Graded(3));
    });

    testWithGame<StirGame>('leaving a hot pot burns it', () => StirGame(const MoveSpec(kind: MoveKind.stir, instruction: 'Stir.', food: FoodId.rendang, heat: true)), (game) async {
      for (var i = 0; i < 100; i++) {
        game.update(0.1);
      }
      expect(game.outcome.value, isA<Failed>());
    });

    test('buildMove makes a stir game', () {
      expect(buildMove(const MoveSpec(kind: MoveKind.stir, instruction: '', food: FoodId.milo)), isA<StirGame>());
    });
  });

  group('knead', () {
    test('six reversing strokes finish with 3', () {
      final k = KneadLogic(folds: 6);
      for (var i = 0; i < 6; i++) {
        final there = i.isEven;
        k.stroke(there ? Offset.zero : const Offset(150, 0), there ? const Offset(150, 0) : Offset.zero, seconds: 0.5);
      }
      expect(k.done, isTrue);
      expect(k.grade, 3);
    });

    test("short strokes don't count", () {
      final k = KneadLogic(folds: 6);
      expect(k.stroke(Offset.zero, const Offset(50, 0), seconds: 0.3), isFalse);
      expect(k.folds, 0);
    });

    test('two strokes the same way count once', () {
      final k = KneadLogic(folds: 6)
        ..stroke(Offset.zero, const Offset(150, 0), seconds: 0.5)
        ..stroke(Offset.zero, const Offset(150, 0), seconds: 0.5);
      expect(k.folds, 1);
    });

    test('rushed strokes score 2', () {
      final k = KneadLogic(folds: 2)
        ..stroke(Offset.zero, const Offset(150, 0), seconds: 0.1)
        ..stroke(const Offset(150, 0), Offset.zero, seconds: 0.1);
      expect(k.grade, 2);
    });

    testWithGame<KneadGame>('kneading the dough finishes the step', () => KneadGame(const MoveSpec(kind: MoveKind.knead, instruction: 'Knead.', food: FoodId.pandanDough, count: 4)), (game) async {
      for (var i = 0; i < 4; i++) {
        game.knead(i.isEven ? const Offset(-80, 0) : const Offset(80, 0), i.isEven ? const Offset(80, 0) : const Offset(-80, 0), 0.5);
      }
      expect(game.outcome.value, Graded(3));
    });

    testWithGame<KneadGame>('a too-short push counts as a try', () => KneadGame(const MoveSpec(kind: MoveKind.knead, instruction: 'Knead.', food: FoodId.pandanDough)), (game) async {
      game.knead(Offset.zero, const Offset(30, 0), 0.3);
      expect(game.tries.value, 1);
    });
  });
}
