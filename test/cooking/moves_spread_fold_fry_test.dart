import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/moves/fold.dart';
import 'package:minigame/cooking/moves/fry_flip.dart';
import 'package:minigame/cooking/moves/spread.dart';

const spreadSpec = MoveSpec(kind: MoveKind.spread, instruction: 'Spread.', food: FoodId.rotiDough);
const foldSpec = MoveSpec(kind: MoveKind.fold, instruction: 'Fold.', food: FoodId.roti);
const frySpec = MoveSpec(kind: MoveKind.fryFlip, instruction: 'Fry.', food: FoodId.roti, count: 2);

/// Rubs gently over every cell, row by row, until the dough is thin.
void spreadEvenly(SpreadLogic l, void Function(Offset at, double speed) stretch) {
  for (var pass = 0; pass < 80 && !l.done && !l.torn; pass++) {
    for (var r = 0; r < l.cells; r++) {
      for (var c = 0; c < l.cells; c++) {
        stretch(l.cellCenter(r, c), 500);
      }
    }
  }
}

void main() {
  group('spread thin', () {
    test('gentle even stretching finishes with 3', () {
      final l = SpreadLogic();
      spreadEvenly(l, (at, speed) => l.stretch(at, speed));
      expect(l.done, isTrue);
      expect(l.torn, isFalse);
      expect(l.grade, 3);
    });

    test('one fast yank tears', () {
      final l = SpreadLogic()..stretch(Offset.zero, 2000);
      expect(l.torn, isTrue);
    });

    test('rubbing one spot too long tears it', () {
      final l = SpreadLogic();
      for (var i = 0; i < 200 && !l.torn; i++) {
        l.stretch(l.cellCenter(2, 2), 500);
      }
      expect(l.torn, isTrue);
    });

    test('a touch outside the dough does nothing', () {
      final l = SpreadLogic()..stretch(const Offset(400, 400), 500);
      expect(l.mean, 1);
    });

    testWithGame<SpreadGame>('spreading the dough finishes the step', () => SpreadGame(spreadSpec), (game) async {
      spreadEvenly(game.logic, game.stretchAt);
      expect(game.outcome.value, Graded(3));
    });

    testWithGame<SpreadGame>('a tear fails the step', () => SpreadGame(spreadSpec), (game) async {
      game.stretchAt(Offset.zero, 3000);
      expect(game.outcome.value, isA<Failed>());
    });

    testWithGame<SpreadGame>('a guided try ignores a fast yank', () => SpreadGame(spreadSpec, guided: true), (game) async {
      game.stretchAt(Offset.zero, 3000);
      expect(game.outcome.value, isNull);
    });
  });

  group('fold', () {
    test('right order scores 3', () {
      final l = FoldLogic(order: [3, 1, 0, 2]);
      for (final f in [3, 1, 0, 2]) {
        expect(l.foldFlap(f), isTrue);
      }
      expect(l.done, isTrue);
      expect(l.grade, 3);
    });

    test('wrong flap springs back', () {
      final l = FoldLogic(order: [3, 1, 0, 2]);
      expect(l.foldFlap(0), isFalse);
      expect(l.step, 0);
      expect(l.wrong, 1);
    });

    test('mistakes lower the grade', () {
      final l = FoldLogic(order: [0, 1]);
      l.foldFlap(1);
      l.foldFlap(0);
      l.foldFlap(1);
      expect(l.grade, 2);
    });

    testWithGame<FoldGame>('folding in order finishes; a wrong flap is a try', () => FoldGame(foldSpec), (game) async {
      final order = game.logic.order;
      game.foldFlap(order[1]); // not the first flap: springs back
      expect(game.tries.value, 1);
      for (final f in order) {
        game.foldFlap(f);
      }
      expect(game.outcome.value, Graded(2));
    });
  });

  group('fry and flip', () {
    test('flipping in the golden window scores 3', () {
      final l = FryFlipLogic(cookTime: 6, sides: 2);
      l.tick(6 * 0.7);
      l.flip();
      l.tick(6 * 0.65);
      l.flip();
      expect(l.done, isTrue);
      expect(l.grade, 3);
    });

    test('pale or dark sides score lower', () {
      final pale = FryFlipLogic(cookTime: 6, sides: 1)..tick(6 * 0.3)..flip();
      expect(pale.grade, 1);
      final dark = FryFlipLogic(cookTime: 6, sides: 1)..tick(6 * 0.85)..flip();
      expect(dark.grade, 2);
    });

    test('waiting too long burns', () {
      final l = FryFlipLogic(cookTime: 6, sides: 2)..tick(7);
      expect(l.burnt, isTrue);
    });

    testWithGame<FryFlipGame>('frying both sides well finishes with 3', () => FryFlipGame(frySpec), (game) async {
      for (var side = 0; side < 2; side++) {
        while (game.logic.doneness[side] < 0.7) {
          game.update(0.05);
        }
        game.flip();
      }
      expect(game.outcome.value, Graded(3));
    });

    testWithGame<FryFlipGame>('leaving it on burns it', () => FryFlipGame(frySpec), (game) async {
      for (var i = 0; i < 200; i++) {
        game.update(0.05);
      }
      expect(game.outcome.value, isA<Failed>());
    });

    testWithGame<FryFlipGame>("guided can't burn and cooks slower", () => FryFlipGame(frySpec, guided: true), (game) async {
      expect(game.logic.cookTime, closeTo(6 * 1.6, 1e-9));
      for (var i = 0; i < 400; i++) {
        game.update(0.05);
      }
      expect(game.outcome.value, Graded(1));
    });

    test('one-sided frying (ikan bilis) needs one flip', () {
      expect(FryFlipGame(const MoveSpec(kind: MoveKind.fryFlip, instruction: '', food: FoodId.ikanBilis)).logic.sides, 1);
    });

    test('buildMove makes the real games', () {
      expect(buildMove(spreadSpec), isA<SpreadGame>());
      expect(buildMove(foldSpec), isA<FoldGame>());
      expect(buildMove(frySpec), isA<FryFlipGame>());
    });
  });
}
