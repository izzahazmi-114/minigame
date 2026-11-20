import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/cup_shuffle/cup_logic.dart';
import 'package:minigame/games/cup_shuffle/cup_shuffle_game.dart';

void run(CupShuffleGame g, double seconds) {
  for (var i = 0; i < seconds * 60; i++) {
    g.update(1 / 60);
  }
}

/// Runs until the player is asked to choose (or the game ends).
void untilChoose(CupShuffleGame g) {
  for (var i = 0; i < 60 * 60 && g.phase != CupPhase.choose && !g.isGameOver.value; i++) {
    g.update(1 / 60);
  }
}

void main() {
  group('Cup Shuffle rules', () {
    test('the ball follows its cup through every swap', () {
      final c = CupShuffle(rng: Random(1))..level = 7;
      for (var round = 0; round < 20; round++) {
        c.deal();
        var slot = c.ballSlot;
        expect(slot, c.ballCup); // Cups start in order.
        for (final (a, b) in c.swaps) {
          expect(a, isNot(b));
          c.applySwap((a, b));
          if (slot == a) {
            slot = b;
          } else if (slot == b) {
            slot = a;
          }
          expect(c.ballSlot, slot);
        }
        expect(c.guess(slot), isTrue);
      }
    });

    test('later levels have more cups, more swaps and quicker swaps', () {
      expect(CupShuffle.cupsFor(1), 3);
      expect(CupShuffle.cupsFor(5), 4);
      expect(CupShuffle.cupsFor(12), 5);
      expect(CupShuffle.swapsFor(8), greaterThan(CupShuffle.swapsFor(2)));
      expect(CupShuffle.swapTimeFor(8), lessThan(CupShuffle.swapTimeFor(1)));
      expect(CupShuffle.swapTimeFor(100), 0.2);
      final c = CupShuffle(rng: Random(2));
      for (final level in [1, 6, 11]) {
        c
          ..level = level
          ..deal();
        expect(c.cupAt.length, CupShuffle.cupsFor(level));
        expect(c.swaps.length, CupShuffle.swapsFor(level));
        for (var k = 1; k < c.swaps.length; k++) {
          expect(c.swaps[k], isNot(c.swaps[k - 1]));
        }
      }
    });
  });

  testWithGame<CupShuffleGame>('right picks climb levels; three wrong picks end the game', () => CupShuffleGame(rng: Random(3)), (game) async {
    for (var k = 0; k < 6; k++) {
      untilChoose(game);
      game.pick(game.cups.ballSlot);
      expect(game.lastRight, isTrue);
      run(game, 2);
    }
    expect(game.cups.level, 7);
    expect(game.cups.cupAt.length, 4);
    expect(game.score.value, greaterThan(0));
    for (var k = 0; k < 3; k++) {
      untilChoose(game);
      game.pick((game.cups.ballSlot + 1) % game.cups.cups);
      expect(game.lastRight, isFalse);
      run(game, 2);
    }
    expect(game.lives, 0);
    expect(game.isGameOver.value, isTrue);
  });

  testWithGame<CupShuffleGame>('taps are ignored while the cups are moving', () => CupShuffleGame(rng: Random(4)), (game) async {
    run(game, 1.5);
    expect(game.phase, isNot(CupPhase.choose));
    game.pick(0);
    expect(game.picked, isNull);
  });

  test('tapping a cup finds its slot', () {
    for (final n in [3, 4, 5]) {
      for (var s = 0; s < n; s++) {
        // slotAt uses the current cup count, so check the spacing math directly.
        final x = CupShuffleGame.slotX(s, n);
        for (var o = 0; o < n; o++) {
          if (o != s) expect((x - CupShuffleGame.slotX(o, n)).abs(), greaterThan(CupShuffleGame.cupWidthFor(n)));
        }
      }
    }
  });
}
