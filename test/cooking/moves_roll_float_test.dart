import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/moves/float_scoop.dart';
import 'package:minigame/cooking/moves/roll_balls.dart';

const roll = MoveSpec(kind: MoveKind.rollBalls, instruction: 'Roll.', food: FoodId.pandanDough, count: 4);
const boil = MoveSpec(kind: MoveKind.floatScoop, instruction: 'Scoop.', food: FoodId.ondeOnde, count: 4);

/// Ticks in small steps, scooping each piece the moment it floats.
void scoopQuickly(FloatScoopLogic l, {required void Function(int) scoop, void Function(double)? tick}) {
  for (var t = 0.0; t < 20 && !l.done; t += 0.05) {
    (tick ?? l.tick)(0.05);
    for (var i = 0; i < l.count; i++) {
      if (l.floating(i)) scoop(i);
    }
  }
}

void main() {
  group('roll balls', () {
    test('even round balls score 3', () {
      final l = RollBallsLogic(count: 4);
      for (var i = 0; i < 4; i++) {
        expect(l.pinch(0.5), isTrue);
        l.roll(3);
      }
      expect(l.done, isTrue);
      expect(l.grade, 3);
    });

    test('uneven sizes score lower', () {
      final l = RollBallsLogic(count: 4);
      for (final s in [0.3, 0.7, 0.5, 0.6]) {
        l.pinch(s);
        l.roll(3);
      }
      expect(l.grade, lessThan(3));
    });

    test('a ball left lumpy costs a step', () {
      final l = RollBallsLogic(count: 2)
        ..pinch(0.5)
        ..roll(1.5) // half round
        ..pinch(0.5)
        ..roll(3);
      expect(l.done, isTrue);
      expect(l.grade, 2);
    });

    test("can't pinch the next ball before rolling this one a bit", () {
      final l = RollBallsLogic(count: 3)..pinch(0.5);
      expect(l.pinch(0.5), isFalse);
      expect(l.balls.length, 1);
    });

    testWithGame<RollBallsGame>('rolling every ball finishes the step', () => RollBallsGame(roll), (game) async {
      for (var i = 0; i < 4; i++) {
        game.pinchBall(0.5);
        game.rollBall(3);
      }
      expect(game.outcome.value, Graded(3));
    });

    testWithGame<RollBallsGame>('a refused pinch counts as a try', () => RollBallsGame(roll), (game) async {
      game.pinchBall(0.5);
      game.pinchBall(0.5);
      expect(game.tries.value, 1);
    });
  });

  group('float and scoop', () {
    test('pieces float after 2 to 5 seconds', () {
      final l = FloatScoopLogic(count: 20, rng: Random(1));
      for (var i = 0; i < 20; i++) {
        expect(l.floatAt[i], inInclusiveRange(2.0, 5.0));
      }
    });

    test('quick scoops score 3', () {
      final l = FloatScoopLogic(count: 4, rng: Random(2));
      scoopQuickly(l, scoop: l.scoop);
      expect(l.done, isTrue);
      expect(l.failed, isFalse);
      expect(l.grade, 3);
    });

    test('a forgotten piece bursts', () {
      final l = FloatScoopLogic(count: 4, rng: Random(3))..tick(10);
      expect(l.failed, isTrue);
    });

    test('scooping a sinking piece does nothing', () {
      final l = FloatScoopLogic(count: 4, rng: Random(4));
      expect(l.scoop(0), isFalse);
      expect(l.scooped[0], isFalse);
    });

    testWithGame<FloatScoopGame>('scooping as they float finishes the step', () => FloatScoopGame(boil, rng: Random(5)), (game) async {
      scoopQuickly(game.logic, scoop: game.scoopPiece, tick: game.update);
      expect(game.outcome.value, Graded(3));
    });

    testWithGame<FloatScoopGame>('leaving them in bursts one', () => FloatScoopGame(boil, rng: Random(6)), (game) async {
      for (var i = 0; i < 100; i++) {
        game.update(0.1);
      }
      expect(game.outcome.value, isA<Failed>());
    });

    test('buildMove makes the real games', () {
      expect(buildMove(roll), isA<RollBallsGame>());
      expect(buildMove(boil), isA<FloatScoopGame>());
    });
  });
}
