import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/hot_potato/hot_potato_game.dart';
import 'package:minigame/games/hot_potato/potato_logic.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Hot Potato rules', () {
    test('enough taps pass the potato to the next player', () {
      final m = PotatoMatch(rng: Random(1))..start(3);
      final first = m.holder;
      final need = m.tapsLeft;
      expect(need, inInclusiveRange(3, 6));
      for (var i = 0; i < need - 1; i++) {
        expect(m.tap(), isFalse);
      }
      expect(m.tap(), isTrue);
      expect(m.holder, (first + 1) % 3);
      expect(m.passes, 1);
    });

    test('the fuse burns the holder and they lose a heart', () {
      final m = PotatoMatch(rng: Random(2))..start(4);
      final holder = m.holder;
      expect(m.fuse, inInclusiveRange(PotatoMatch.minFuse, PotatoMatch.maxFuse));
      var boom = false;
      for (var t = 0.0; t < 40 && !boom; t += 0.1) {
        boom = m.burn(0.1);
      }
      expect(boom, isTrue);
      expect(m.burnedPlayer, holder);
      expect(m.lives[holder], PotatoMatch.startLives - 1);
      // A spent fuse doesn't go off twice.
      expect(m.burn(1), isFalse);
    });

    test('players with no hearts are skipped', () {
      final m = PotatoMatch(rng: Random(3))..start(3);
      m.lives[1] = 0;
      expect(m.nextAlive(0), 2);
      expect(m.nextAlive(2), 0);
      m.newRound(1);
      expect(m.holder, 2);
    });

    test('the last player standing wins', () {
      final m = PotatoMatch(rng: Random(4))..start(3);
      expect(m.winner, isNull);
      m.lives[0] = 0;
      m.lives[2] = 0;
      expect(m.winner, 1);
    });

    test('ticking speeds up as the fuse burns', () {
      final m = PotatoMatch(rng: Random(5))..start(2);
      final slow = m.tickGap;
      m.burned = m.fuse * 0.9;
      expect(m.tickGap, lessThan(slow));
      expect(m.tickGap, greaterThan(0.1));
    });

    test('player count is kept between 2 and 8', () {
      expect((PotatoMatch()..start(1)).players, 2);
      expect((PotatoMatch()..start(12)).players, 8);
    });
  });

  group('Hot Potato game', () {
    testWithGame<HotPotatoGame>('the menu sets players and starts a round', () => HotPotatoGame(rng: Random(1)), (game) async {
      expect(game.phase, PotatoPhase.menu);
      game.changePlayers(1);
      expect(game.playerCount, 5);
      for (var i = 0; i < 10; i++) {
        game.changePlayers(1);
      }
      expect(game.playerCount, PotatoMatch.maxPlayers);
      game.startMatch();
      expect(game.phase, PotatoPhase.playing);
      expect(game.match.players, PotatoMatch.maxPlayers);
    });

    testWithGame<HotPotatoGame>('tapping the potato passes it and scores', () => HotPotatoGame(rng: Random(2)), (game) async {
      game.startMatch();
      final first = game.match.holder;
      final need = game.match.tapsLeft;
      for (var i = 0; i < need; i++) {
        expect(game.hitsPotato(game.potatoAt), isTrue);
        game.tapPotato();
      }
      expect(game.match.holder, isNot(first));
      expect(game.score.value, 1);
    });

    testWithGame<HotPotatoGame>('the potato stays clear of the prompt and hearts', () => HotPotatoGame(rng: Random(3)), (game) async {
      game.startMatch();
      for (var i = 0; i < 200; i++) {
        game.tapPotato();
        if (game.phase != PotatoPhase.playing) break;
        expect(game.potatoAt.y - HotPotatoGame.potatoRadius, greaterThan(-215));
        // Leave room for the tap dots under it, above the hearts.
        expect(game.potatoAt.y + HotPotatoGame.potatoRadius + 30, lessThan(245));
        expect(game.potatoAt.x.abs() + HotPotatoGame.potatoRadius, lessThan(210));
      }
    });

    testWithGame<HotPotatoGame>('burning down to one player ends the game', () => HotPotatoGame(rng: Random(4)), (game) async {
      game.changePlayers(-2);
      game.startMatch();
      expect(game.match.players, 2);
      for (var guard = 0; guard < 20 && !game.isGameOver.value; guard++) {
        // Let the fuse run out.
        for (var i = 0; i < 60 * 30 && game.phase == PotatoPhase.playing; i++) {
          game.update(1 / 60);
        }
        if (game.phase == PotatoPhase.boom) {
          for (var i = 0; i < 100; i++) {
            game.update(1 / 60);
          }
          game.nextRound();
        }
        if (game.phase == PotatoPhase.over) {
          for (var i = 0; i < 200; i++) {
            game.update(1 / 60);
          }
        }
      }
      expect(game.isGameOver.value, isTrue);
      expect(game.match.winner, isNotNull);
      expect(game.match.round, PotatoMatch.startLives);
    });
  });
}
