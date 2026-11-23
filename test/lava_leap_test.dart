import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/lava_leap/lava_leap_game.dart';
import 'package:minigame/games/lava_leap/lava_logic.dart';

void typeWord(LavaLeap l) {
  for (final c in l.next.word.split('')) {
    l.type(c);
  }
}

void main() {
  group('Lava Leap rules', () {
    test('words are lowercase letters and the climb zigzags', () {
      for (final band in lavaWords) {
        for (final w in band) {
          expect(RegExp(r'^[a-z]+$').hasMatch(w), isTrue, reason: w);
        }
      }
      final l = LavaLeap(rng: Random(1));
      for (var i = 0; i < 30; i++) {
        expect(l.next.lane, isNot(l.blocks[l.at].lane));
        typeWord(l);
      }
      expect(l.at, 30);
    });

    test('typing the word jumps you up; wrong letters do not', () {
      final l = LavaLeap(rng: Random(2));
      final word = l.next.word;
      final bad = word[0] == 'q' ? 'z' : 'q';
      expect(l.type(bad), LavaResult.wrong);
      expect(l.typed, '');
      for (var i = 0; i < word.length - 1; i++) {
        expect(l.type(word[i]), LavaResult.right);
      }
      expect(l.type(word[word.length - 1]), LavaResult.jumped);
      expect(l.at, 1);
      expect(l.perfectWords, 0);
      typeWord(l);
      expect(l.perfectWords, 1);
    });

    test('lava waits, then rises and catches you if you stand still', () {
      final l = LavaLeap(rng: Random(3));
      l.update(LavaLeap.graceTime - 0.1);
      expect(l.lava, LavaLeap.startLava);
      var caught = false;
      for (var i = 0; i < 60 * 30 && !caught; i++) {
        caught = l.update(1 / 60);
      }
      expect(caught, isTrue);
      expect(l.dead, isTrue);
      expect(l.type('a'), LavaResult.ignored);
    });

    test('lava speeds up and never falls too far behind', () {
      final l = LavaLeap(rng: Random(4));
      final slow = l.speed;
      for (var i = 0; i < 20; i++) {
        typeWord(l);
      }
      expect(l.speed, greaterThan(slow));
      l.update(LavaLeap.graceTime + 0.01);
      expect(l.room, lessThanOrEqualTo(4.0));
      expect(lavaWords.last.contains(LavaLeap(rng: Random(5)).bandFor(50).first), isTrue);
    });
  });

  testWithGame<LavaLeapGame>('a quick typist climbs, a stalled one gets burnt', () => LavaLeapGame(rng: Random(6)), (game) async {
    for (var i = 0; i < 5; i++) {
      for (final c in game.leap.next.word.split('')) {
        game.typeLetter(c);
      }
      game.update(0.3);
    }
    expect(game.leap.at, 5);
    expect(game.score.value, greaterThan(0));
    for (var i = 0; i < 60 * 40 && !game.isGameOver.value; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
    expect(game.leap.dead, isTrue);
  });
}
