import 'package:flame_test/flame_test.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/moves/pound.dart';
import 'package:minigame/cooking/moves/slice.dart';
import 'package:minigame/cooking/moves/tie.dart';

const food = Rect.fromLTWH(0, 0, 300, 100);

/// Whether [r] lies inside the 420×760 world.
bool fits(Rect r) => CookMove.worldRect.contains(r.topLeft) && CookMove.worldRect.contains(r.bottomRight);
const sliceSpec = MoveSpec(kind: MoveKind.slice, instruction: 'Slice.', food: FoodId.cucumber, count: 3);
const poundSpec = MoveSpec(kind: MoveKind.pound, instruction: 'Pound.', food: FoodId.sambal);
const tieSpec = MoveSpec(kind: MoveKind.tie, instruction: 'Tie.', food: FoodId.pandanLeaf);

void main() {
  group('slice', () {
    test('even straight slices score 3', () {
      final l = SliceLogic(cuts: 3, food: food);
      for (final x in [75.0, 150.0, 225.0]) {
        expect(l.cut(Offset(x, -20), Offset(x, 120)), isTrue);
      }
      expect(l.done, isTrue);
      expect(l.grade, 3);
    });

    test("a short swipe isn't a cut", () {
      final l = SliceLogic(cuts: 3, food: food);
      expect(l.cut(const Offset(100, 30), const Offset(100, 70)), isFalse);
      expect(l.positions, isEmpty);
    });

    test('uneven slices score lower', () {
      final l = SliceLogic(cuts: 3, food: food);
      for (final x in [30.0, 60.0, 270.0]) {
        l.cut(Offset(x, -20), Offset(x, 120));
      }
      expect(l.grade, 1);
    });

    test('slanted cuts lose a star', () {
      final l = SliceLogic(cuts: 3, food: food);
      for (final x in [75.0, 150.0, 225.0]) {
        l.cut(Offset(x - 30, -20), Offset(x + 30, 120));
      }
      expect(l.grade, 2);
    });

    testWithGame<SliceGame>('slicing finishes the step', () => SliceGame(sliceSpec), (game) async {
      final f = game.logic.food;
      for (var i = 1; i <= 3; i++) {
        final x = f.left + f.width * i / 4;
        game.cut(Offset(x, f.top - 30), Offset(x, f.bottom + 30));
      }
      expect(game.outcome.value, Graded(3));
    });
  });

  group('pound', () {
    test('steady pounding finishes with 3', () {
      final l = PoundLogic(beats: 16);
      for (var i = 0; i < 16; i++) {
        l.hit(i * 0.4);
      }
      expect(l.done, isTrue);
      expect(l.failed, isFalse);
      expect(l.grade, 3);
    });

    test('frantic tapping splashes and fails', () {
      final l = PoundLogic(beats: 16);
      for (var i = 0; i < 5; i++) {
        l.hit(i * 0.1);
      }
      expect(l.splashes, 3);
      expect(l.failed, isTrue);
    });

    test('an uneven rhythm scores lower', () {
      final l = PoundLogic(beats: 8);
      for (final t in [0.0, 0.3, 1.0, 1.3, 2.2, 2.5, 3.6, 3.9]) {
        l.hit(t);
      }
      expect(l.grade, lessThan(3));
    });

    testWithGame<PoundGame>('pounding steadily finishes the step', () => PoundGame(poundSpec), (game) async {
      for (var i = 0; i < 16; i++) {
        game.update(0.4);
        game.pound();
      }
      expect(game.outcome.value, Graded(3));
    });

    testWithGame<PoundGame>('a guided try never splashes', () => PoundGame(poundSpec, guided: true), (game) async {
      for (var i = 0; i < 10; i++) {
        game.update(0.05);
        game.pound();
      }
      expect(game.logic.splashes, 0);
      expect(game.outcome.value, isNull);
    });
  });

  group('tie', () {
    final path = [for (var i = 0; i <= 10; i++) Offset(i * 20.0, 0)];

    test('tracing the path scores 3', () {
      final l = TieLogic(path: path);
      for (final p in path) {
        l.trace(p);
      }
      expect(l.done, isTrue);
      expect(l.grade, 3);
    });

    test('wandering off lowers the grade', () {
      final l = TieLogic(path: path);
      for (final p in path) {
        l.trace(p + const Offset(0, 80));
        l.trace(p);
      }
      expect(l.done, isTrue);
      expect(l.grade, lessThan(3));
    });

    test('skipping ahead does not count', () {
      final l = TieLogic(path: path)..trace(path.last);
      expect(l.next, 0);
    });

    testWithGame<TieGame>('tracing the knot finishes; lifting early is a try', () => TieGame(tieSpec), (game) async {
      final p = game.logic.path;
      game.traceStroke(p.take(3).toList());
      expect(game.tries.value, 1);
      expect(game.logic.next, 0); // a new stroke starts the knot again
      game.traceStroke(p);
      expect(game.outcome.value, Graded(3));
    });
  });

  test('the chopping board fits on screen', () {
    expect(fits(SliceGame.boardRect), isTrue);
  });

  test('the whole knot, with room for its label, fits on screen', () {
    for (final p in TieGame.knotPath()) {
      expect(fits(Rect.fromCircle(center: p, radius: 50)), isTrue, reason: '$p');
    }
  });

  test('every MoveKind builds a real move', () {
    for (final k in MoveKind.values) {
      final m = buildMove(MoveSpec(kind: k, instruction: '', food: FoodId.rice));
      expect(m.runtimeType.toString(), isNot(contains('Placeholder')), reason: k.name);
    }
  });
}
