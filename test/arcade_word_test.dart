import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/star_patrol/space_logic.dart';
import 'package:minigame/games/wau_glide/wau_logic.dart';
import 'package:minigame/games/word_search/word_search_logic.dart';

void main() {
  group('Word Search', () {
    test('every hidden word reads correctly along its cells', () {
      for (var level = 1; level <= 8; level++) {
        final w = WordSearch(rng: Random(level))..generate(level);
        expect(w.words.length, WordSearch.wordCountFor(level).clamp(0, w.theme.words.length));
        for (final p in w.words) {
          expect(p.cells.map((c) => w.letters[c]).join(), p.word);
          expect(w.line(p.cells.first, p.cells.last), p.cells);
        }
        expect(w.letters.every((l) => l.length == 1), isTrue);
      }
    });

    test('early levels only go across and down', () {
      final w = WordSearch(rng: Random(3))..generate(1);
      for (final p in w.words) {
        final step = p.cells[1] - p.cells[0];
        expect(step == 1 || step == w.size, isTrue);
      }
    });

    test('selecting a word finds it, forwards or backwards, but only once', () {
      final w = WordSearch(rng: Random(4))..generate(5);
      final p = w.words.first;
      expect(w.select(p.cells.reversed.toList())?.word, p.word);
      expect(w.select(p.cells), isNull);
      expect(w.found, {p.word});
    });

    test('a line must be straight', () {
      final w = WordSearch(rng: Random(1));
      expect(w.line(0, 3), [0, 1, 2, 3]);
      expect(w.line(0, 33), [0, 11, 22, 33]);
      expect(w.line(0, 12), isNull);
    });

    test('themes switch between English and Malay', () {
      final names = [for (var l = 1; l <= 4; l++) (WordSearch(rng: Random(1))..generate(l)).theme.name];
      expect(names, ['Animals', 'Makanan', 'Fruits', 'Haiwan']);
    });

    test('later levels give less time', () {
      expect(WordSearch.timeFor(5), lessThan(WordSearch.timeFor(1)));
      expect(WordSearch.timeFor(100), 90);
    });
  });

  group('Wau Glide', () {
    test('the kite waits for the first tap', () {
      final g = WauGlide(rng: Random(1));
      for (var i = 0; i < 120; i++) {
        g.step(1 / 60);
      }
      expect(g.crashed, isFalse);
      expect(g.trees.first.x, 260);
    });

    test('without taps the kite falls to the ground', () {
      final g = WauGlide(rng: Random(1))..flap();
      for (var i = 0; i < 300 && !g.crashed; i++) {
        g.step(1 / 60);
      }
      expect(g.crashed, isTrue);
    });

    test('a tap lifts the kite', () {
      final g = WauGlide(rng: Random(1))..flap();
      final y0 = g.y;
      g.step(1 / 60);
      expect(g.y, lessThan(y0));
    });

    test('flying through a gap scores', () {
      final g = WauGlide(rng: Random(1))..flap();
      var passed = 0;
      for (var i = 0; i < 60 * 8 && !g.crashed; i++) {
        // Autopilot: flap when below the next gap's centre.
        final next = g.trees.firstWhere((t) => !t.passed);
        if (g.y > next.gapY + 20 && g.vy > -100) g.flap();
        passed += g.step(1 / 60);
      }
      expect(passed, greaterThan(2));
      expect(g.passed, passed);
    });

    test('flying into a trunk crashes', () {
      final g = WauGlide(rng: Random(1))..flap();
      g.trees.first.x = WauGlide.kiteX + 40;
      g.y = g.trees.first.gapY - g.trees.first.gapSize / 2 - 40; // Level with the top trunk.
      g.vy = 0;
      for (var i = 0; i < 30 && !g.crashed; i++) {
        g.vy = 0;
        g.step(1 / 60);
      }
      expect(g.crashed, isTrue);
    });
  });

  group('Star Patrol', () {
    test('the ship fires on its own', () {
      final s = SpaceBattle(rng: Random(1));
      s.step(1 / 60);
      expect(s.shots, isNotEmpty);
    });

    test('shooting an enemy destroys it', () {
      final s = SpaceBattle(rng: Random(1));
      s.enemies.add(Enemy(EnemyKind.drone, 0, 100, 1));
      var destroyed = 0;
      for (var i = 0; i < 60; i++) {
        destroyed += s.step(1 / 60).destroyed.length;
      }
      expect(destroyed, greaterThanOrEqualTo(1));
      expect(s.kills, greaterThanOrEqualTo(1));
    });

    test('getting hit costs a life, then a moment of safety', () {
      final s = SpaceBattle(rng: Random(1));
      s.enemyShots.add(Shot(0, SpaceBattle.shipY, 0, 0));
      final ev = s.step(1 / 60);
      expect(ev.playerHit, isTrue);
      expect(s.lives, SpaceBattle.startLives - 1);
      s.enemyShots.add(Shot(0, SpaceBattle.shipY, 0, 0));
      expect(s.step(1 / 60).playerHit, isFalse);
    });

    test('a shield takes the hit instead', () {
      final s = SpaceBattle(rng: Random(1))..shield = true;
      s.enemyShots.add(Shot(0, SpaceBattle.shipY, 0, 0));
      final ev = s.step(1 / 60);
      expect(ev.shieldBroke, isTrue);
      expect(s.lives, SpaceBattle.startLives);
    });

    test('power-ups are collected by flying into them', () {
      final s = SpaceBattle(rng: Random(1));
      s.powerUps.add(PowerUp(PowerKind.doubleShot, 0, SpaceBattle.shipY));
      expect(s.step(1 / 60).powerUps, [PowerKind.doubleShot]);
      expect(s.doubleShot, greaterThan(0));
    });

    test('the ship stays on screen', () {
      final s = SpaceBattle(rng: Random(1))..moveShip(-1000);
      expect(s.shipX, greaterThan(-SpaceBattle.halfWidth));
    });

    test('waves advance and a boss arrives on wave 5', () {
      final s = SpaceBattle(rng: Random(2));
      var boss = false;
      for (var i = 0; i < 60 * 300 && !boss; i++) {
        s.lives = 3; // Can't lose.
        s.invulnerable = 1;
        // Sweep side to side to shoot things.
        s.shipX = sin(i / 40) * 150;
        boss = s.step(1 / 60).bossArrived;
      }
      expect(boss, isTrue);
      expect(s.wave, SpaceBattle.bossEvery);
    });
  });
}
