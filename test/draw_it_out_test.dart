import 'package:flame_forge2d/flame_forge2d.dart' show Vector2;
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/draw_it_out/draw_it_out_game.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:minigame/games/draw_it_out/draw_levels.dart';
import 'package:minigame/games/draw_it_out/draw_logic.dart';

/// Runs [p] for up to [seconds] of game time.
void simulate(DrawPuzzle p, double seconds) {
  for (var i = 0; i < seconds * 60 && !p.solved && !p.failed; i++) {
    p.step(1 / 60);
  }
}

void main() {
  final levels = buildLevels();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the puzzle rules', () {
    test('ink stops at walls and things', () {
      final p = DrawPuzzle(levels[0]);
      expect(p.canInkAt(Vector2(0, -3)), isTrue);
      expect(p.canInkAt(levels[0].things.first.position), isFalse);
      expect(p.beginStroke(Vector2(0, -3)), isTrue);
      p.extendStroke(Vector2(0.5, -3));
      p.extendStroke(Vector2(1.0, -3));
      final s = p.endStroke();
      expect(s, isNotNull);
      expect(p.strokesUsed, 1);
      expect(p.inkUsed, closeTo(1.0, 0.01));
      expect(p.running, isTrue);
      p.dispose();
    });

    test('a tap is not a stroke', () {
      final p = DrawPuzzle(levels[0]);
      p.beginStroke(Vector2(0, -3));
      expect(p.endStroke(), isNull);
      expect(p.running, isFalse);
      p.dispose();
    });

    test('ink runs out', () {
      final p = DrawPuzzle(levels[17]); // Very little ink.
      p.beginStroke(Vector2(-3, -3));
      for (var x = -2.8; x < 3; x += 0.2) {
        p.extendStroke(Vector2(x, -3));
      }
      p.endStroke();
      expect(p.inkUsed, lessThanOrEqualTo(levels[17].inkLimit + 0.01));
      p.dispose();
    });

    test('undo takes the last line back', () {
      final p = DrawPuzzle(levels[0])..addStroke([Vector2(-1, -3), Vector2(1, -3)]);
      expect(p.undo(), isTrue);
      expect(p.strokes, isEmpty);
      p.dispose();
    });

    test('one-line levels refuse a second line', () {
      final level = levels.firstWhere((l) => l.maxStrokes == 1);
      final p = DrawPuzzle(level)..addStroke([Vector2(-1, -3), Vector2(1, -3)]);
      expect(p.beginStroke(Vector2(0, -2)), isFalse);
      p.dispose();
    });

    test('fewer lines and less ink earn more stars', () {
      final p = DrawPuzzle(levels[0]);
      for (final s in levels[0].solution) {
        p.addStroke(s);
      }
      simulate(p, 12);
      expect(p.stars, 3);
      p.dispose();
    });

    test('simplify keeps the shape but drops extra points', () {
      final line = [for (var i = 0; i <= 20; i++) Vector2(i * 0.1, 0)];
      expect(simplify(line, 0.01).length, 2);
      final corner = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)];
      expect(simplify(corner, 0.01).length, 3);
    });
  });

  testWithGame<DrawItOutGame>('solving a level saves its stars and opens the next one', DrawItOutGame.new, (game) async {
    await game.ready();
    expect(game.selecting, isTrue);
    expect(game.isUnlocked(3), isFalse);
    game.openLevel(0);
    for (final s in game.levels[0].solution) {
      game.puzzle!.addStroke(s);
    }
    for (var i = 0; i < 60 * 12 && !game.solved; i++) {
      game.update(1 / 60);
    }
    expect(game.solved, isTrue);
    expect(game.stars[0], 3);
    expect(game.score.value, 300);
    expect(game.isUnlocked(3), isTrue);
    game.resetGame();
    expect(game.selecting, isTrue);
  });

  group('every level', () {
    for (var i = 0; i < levels.length; i++) {
      final level = levels[i];
      test('${i + 1}. ${level.title}: the known answer works', () {
        final p = DrawPuzzle(level);
        for (final s in level.solution) {
          // Every answer point must be somewhere ink is allowed.
          for (final pt in s) {
            expect(p.canInkAt(pt), isTrue, reason: 'level ${i + 1} point $pt');
          }
          p.addStroke(s);
        }
        simulate(p, 12);
        expect(p.solved, isTrue, reason: 'level ${i + 1}: ${_where(p)}');
        expect(p.inkUsed, lessThanOrEqualTo(level.inkLimit));
        p.dispose();
      });

      test('${i + 1}. ${level.title}: doing nothing useful does not solve it', () {
        final p = DrawPuzzle(level);
        // A small scribble in a far corner just to start the world.
        final corner = [Vector2(-4.8, -3.8), Vector2(-4.3, -3.8)];
        p.addStroke(corner);
        simulate(p, 12);
        expect(p.solved, isFalse, reason: 'level ${i + 1} solves itself: ${_where(p)}');
        p.dispose();
      });
    }
  });
}

String _where(DrawPuzzle p) => p.things.entries.map((e) => '${e.key} at ${e.value.position.x.toStringAsFixed(2)},${e.value.position.y.toStringAsFixed(2)}').join('; ');
