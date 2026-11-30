import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/batik_painter/batik_painter_game.dart';
import 'package:minigame/games/batik_painter/batik_logic.dart';

/// Dyes [s] to [fill] and lets go.
SectionResult? dye(BatikPainter b, BatikSection s, double fill) {
  b.press(s.center);
  s.fill = fill;
  return b.release();
}

void main() {
  group('Batik Painter rules', () {
    test('every cloth has the right number of separate sections', () {
      for (var n = 1; n <= 9; n++) {
        final s = buildCloth(n, Random(n));
        expect(s.length, min(4 + n, 10), reason: 'cloth $n');
        for (final a in s) {
          expect(a.contains(a.center), isTrue, reason: 'cloth $n');
          for (final v in a.outline) {
            expect(v.dx.abs(), lessThanOrEqualTo(180));
            expect(v.dy.abs(), lessThanOrEqualTo(180));
          }
          for (final b in s) {
            if (a != b) expect(b.contains(a.center), isFalse, reason: 'cloth $n');
          }
        }
      }
    });

    test('motifs cycle flower, leaf, wau', () {
      expect(motifFor(1), Motif.flower);
      expect(motifFor(2), Motif.leaf);
      expect(motifFor(3), Motif.wau);
      expect(motifFor(4), Motif.flower);
    });

    test('releasing grades the fill', () {
      final b = BatikPainter(rng: Random(1));
      expect(dye(b, b.sections[0], 0.5), SectionResult.weak);
      expect(dye(b, b.sections[1], 0.9), SectionResult.good);
      expect(dye(b, b.sections[2], 0.97), SectionResult.perfect);
      expect(b.points, 20 + 50 + 100);
      expect(b.perfects, 1);
      expect(b.sections[0].done, isTrue);
    });

    test('holding past full bleeds and costs a life', () {
      final b = BatikPainter(rng: Random(2));
      b.press(b.sections.first.center);
      final events = <BatikEvent>[];
      for (var i = 0; i < 300 && b.active != null; i++) {
        events.addAll(b.step(1 / 60));
      }
      expect(events, contains(BatikEvent.bleed));
      expect(b.lives, 2);
      expect(b.sections.first.result, SectionResult.bleed);
      expect(b.release(), isNull);
    });

    test('pressing a done section or outside the cloth does nothing', () {
      final b = BatikPainter(rng: Random(3));
      final s = b.sections.first;
      dye(b, s, 0.9);
      expect(b.press(s.center), isFalse);
      expect(b.press(const Offset(500, 500)), isFalse);
      expect(b.active, isNull);
    });

    test('only one section dyes at a time', () {
      final b = BatikPainter(rng: Random(3));
      expect(b.press(b.sections[0].center), isTrue);
      expect(b.press(b.sections[1].center), isFalse);
      expect(b.active, 0);
    });

    test('finishing every section moves to the next cloth with a time bonus', () {
      final b = BatikPainter(rng: Random(4));
      final count = b.sections.length;
      final bonus = b.timeLeft.ceil() * 5;
      for (final s in b.sections) {
        dye(b, s, 0.9);
      }
      expect(b.step(0.0001), contains(BatikEvent.clothDone));
      expect(b.points, count * 50 + bonus);
      expect(b.cloth, 2);
      expect(b.clothsDone, 1);
      expect(b.sections.length, 6);
      expect(b.timeLeft, closeTo(4.0 + 1.8 * 6, 1e-9));
    });

    test('running out of time costs a life; no lives ends the game', () {
      final b = BatikPainter(rng: Random(5));
      expect(b.step(b.timeLeft + 0.1), contains(BatikEvent.timeUp));
      expect(b.lives, 2);
      expect(b.cloth, 2);
      b.step(b.timeLeft + 0.1);
      expect(b.step(b.timeLeft + 0.1), contains(BatikEvent.gameOver));
      expect(b.lives, 0);
      expect(b.over, isTrue);
      expect(b.step(1), isEmpty);
      expect(b.press(b.sections.first.center), isFalse);
    });

    test('later cloths dye faster, capped', () {
      final b = BatikPainter(rng: Random(6));
      expect(b.spreadRate, closeTo(0.55, 1e-9));
      b.cloth = 20;
      expect(b.spreadRate, 1.3);
    });

    test('reset starts over', () {
      final b = BatikPainter(rng: Random(7));
      dye(b, b.sections.first, 0.97);
      b.step(b.timeLeft + 0.1);
      b.reset();
      expect(b.lives, 3);
      expect(b.cloth, 1);
      expect(b.points, 0);
      expect(b.perfects, 0);
      expect(b.sections.every((s) => !s.done), isTrue);
    });
  });

  testWithGame<BatikPainterGame>('dyeing scores, bleeding ends the game, restart resets', () => BatikPainterGame(rng: Random(3)), (game) async {
    final s = game.batik.sections.first;
    game.pressAt(s.center);
    while (s.fill < 0.96) {
      game.update(1 / 60);
    }
    game.onRelease();
    expect(s.result, SectionResult.perfect);
    expect(game.score.value, 100);
    for (var life = 0; life < 3; life++) {
      final next = game.batik.sections.firstWhere((x) => !x.done);
      game.pressAt(next.center);
      for (var i = 0; i < 400 && game.batik.active != null; i++) {
        game.update(1 / 60);
      }
    }
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
    game.pressAt(game.batik.sections.last.center);
    expect(game.batik.active, isNull);
    game.restart();
    expect(game.batik.lives, 3);
    expect(game.batik.cloth, 1);
    expect(game.score.value, 0);
  });

  testWithGame<BatikPainterGame>('the last bleed shows before the game ends', () => BatikPainterGame(rng: Random(8)), (game) async {
    game.batik.lives = 1;
    game.pressAt(game.batik.sections.first.center);
    for (var i = 0; i < 400 && game.batik.active != null; i++) {
      game.update(1 / 60);
    }
    expect(game.batik.over, isTrue);
    expect(game.isGameOver.value, isFalse);
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
  });
}
