import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/moves/plate.dart';
import 'package:minigame/cooking/moves/pour.dart';

const pour = MoveSpec(kind: MoveKind.pour, instruction: 'Pour to the line.', food: FoodId.hotWater, target: 0.7);
const plate = MoveSpec(kind: MoveKind.plate, instruction: 'Drop in the ice.', food: FoodId.ice, count: 3);

void main() {
  group('pour', () {
    test('stopping on the line scores 3', () {
      final p = PourLogic(target: 0.7)..tilt(1, 0.72 / 0.35);
      p.release();
      expect(p.grade, 3);
      expect(p.failed, isFalse);
    });

    test('a little off scores 2, far off scores 1', () {
      expect((PourLogic(target: 0.7)..tilt(1, 0.8 / 0.35)..release()).grade, 2);
      expect((PourLogic(target: 0.7)..tilt(1, 0.3 / 0.35)..release()).grade, 1);
    });

    test('a gentle tilt pours slower', () {
      final p = PourLogic(target: 0.7)..tilt(0.5, 1);
      expect(p.level, closeTo(0.175, 1e-9));
    });

    test('overflow fails', () {
      final p = PourLogic(target: 0.7)..tilt(1, 3);
      expect(p.failed, isTrue);
    });

    testWithGame<PourGame>('pouring to the line finishes with 3', () => PourGame(pour), (game) async {
      game.pour(1, 0.7 / 0.35);
      game.stopPouring();
      expect(game.outcome.value, Graded(3));
    });

    testWithGame<PourGame>('overflowing the glass fails', () => PourGame(pour), (game) async {
      game.pour(1, 4);
      expect(game.outcome.value, isA<Failed>());
    });

    testWithGame<PourGame>('guided game never fails', () => PourGame(pour, guided: true), (game) async {
      game.pour(1, 10);
      expect(game.outcome.value, Graded(1));
    });
  });

  group('plate', () {
    final targets = [const Offset(0, 0), const Offset(50, 0), const Offset(100, 0)];

    test('exact placement scores 3', () {
      final l = PlateLogic(targets: targets);
      for (var i = 0; i < 3; i++) {
        expect(l.drop(i, targets[i]), isTrue);
      }
      expect(l.done, isTrue);
      expect(l.grade, 3);
    });

    test('rough placement scores lower', () {
      final l = PlateLogic(targets: targets);
      for (var i = 0; i < 3; i++) {
        l.drop(i, targets[i] + const Offset(30, 0));
      }
      expect(l.grade, 1);
    });

    test('a far drop is refused', () {
      final l = PlateLogic(targets: targets);
      expect(l.drop(0, const Offset(0, 200)), isFalse);
      expect(l.done, isFalse);
    });

    testWithGame<PlateGame>('far drop springs back and counts a try', () => PlateGame(plate), (game) async {
      game.dropItem(0, const Offset(0, 330));
      expect(game.tries.value, 1);
      expect(game.logic.placed[0], isNull);
    });

    testWithGame<PlateGame>('placing every item finishes the step', () => PlateGame(plate), (game) async {
      for (var i = 0; i < game.logic.targets.length; i++) {
        game.dropItem(i, game.logic.targets[i]);
      }
      expect(game.outcome.value, Graded(3));
    });

    test('plate uses its item list, or count copies of the food', () {
      expect(PlateGame(plate).items, [FoodId.ice, FoodId.ice, FoodId.ice]);
      expect(PlateGame(const MoveSpec(kind: MoveKind.plate, instruction: '', food: FoodId.nasiLemak, items: [FoodId.sambal, FoodId.egg])).items, [FoodId.sambal, FoodId.egg]);
    });

    test('buildMove makes the real games', () {
      expect(buildMove(pour), isA<PourGame>());
      expect(buildMove(plate), isA<PlateGame>());
    });
  });
}
