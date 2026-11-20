import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/kucing_snack/snack_levels.dart';
import 'package:minigame/games/kucing_snack/snack_logic.dart';

void main() {
  final levels = buildSnackLevels();

  test('a swipe across a string cuts it; one that misses does not', () {
    final p = SnackPuzzle(levels[0]);
    expect(p.swipe(Vector2(-50, -300), Vector2(-40, -280)), 0);
    expect(p.swipe(Vector2(-40, -170), Vector2(40, -170)), 1);
    expect(p.ropes.first.cut, isTrue);
  });

  test('a string never stretches', () {
    final p = SnackPuzzle(levels[1]);
    for (var i = 0; i < 120; i++) {
      p.step(1 / 60);
      expect((p.pos - p.ropes.first.anchor).length, lessThanOrEqualTo(p.ropes.first.length + 0.5));
    }
  });

  test('a bubble carries the snack up and can be popped', () {
    final p = SnackPuzzle(levels[3])..cutRope(0);
    for (var i = 0; i < 60; i++) {
      p.step(1 / 60);
    }
    expect(p.carrying, isNotNull);
    final y = p.pos.y;
    for (var i = 0; i < 30; i++) {
      p.step(1 / 60);
    }
    expect(p.pos.y, lessThan(y));
    expect(p.tap(p.pos.clone()), isTrue);
    expect(p.carrying, isNull);
  });

  group('every level', () {
    for (var i = 0; i < levels.length; i++) {
      test('level ${i + 1}: the known answer feeds the cat and gets every star', () {
        final p = SnackPuzzle(levels[i])..playSolution();
        expect(p.eaten, isTrue, reason: 'level ${i + 1} ended at ${p.pos}');
        expect(p.stars, 3, reason: 'level ${i + 1} stars ${p.starsTaken}');
      });

      test('level ${i + 1}: doing nothing does not feed the cat', () {
        final p = SnackPuzzle(levels[i]);
        for (var t = 0; t < 60 * 8 && !p.done; t++) {
          p.step(1 / 60);
        }
        expect(p.eaten, isFalse);
      });
    }
  });
}
