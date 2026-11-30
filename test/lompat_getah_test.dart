import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/lompat_getah/lompat_getah_game.dart';
import 'package:minigame/games/lompat_getah/getah_logic.dart';

/// Lets go at [atX] with [power] already charged.
JumpResult jumpWith(LompatGetah g, {required double power, double atX = 0}) {
  g
    ..runnerX = atX
    ..charging = true
    ..power = power;
  return g.release()!;
}

void clear(LompatGetah g) => jumpWith(g, power: 0.99);
void miss(LompatGetah g) => jumpWith(g, power: 0.0);

void main() {
  group('Lompat Getah rules', () {
    test('level names and difficulty rise', () {
      expect(levelName(0), 'Ankle');
      expect(levelName(2), 'Waist');
      expect(levelName(6), 'Hands up');
      expect(levelName(8), 'Hands up +2');
      expect(requiredPower(0), closeTo(0.3, 1e-9));
      expect(requiredPower(3), greaterThan(requiredPower(2)));
      expect(requiredPower(20), 0.97);
      expect(takeoffWindow(0), 60);
      expect(takeoffWindow(20), 18);
    });

    test('a good jump clears; weak, early and late jumps miss', () {
      expect(jumpWith(LompatGetah(), power: 0.5), JumpResult.cleared);
      expect(jumpWith(LompatGetah(), power: 0.1), JumpResult.tooLow);
      expect(jumpWith(LompatGetah(), power: 0.5, atX: -100), JumpResult.tooEarly);
      final g = LompatGetah()..runnerX = 61;
      expect(g.step(0.01), JumpResult.tooLate);
    });

    test('the runner runs and a new attempt starts back at the line', () {
      final g = LompatGetah();
      expect(g.runnerX, LompatGetah.startX);
      g.step(0.5);
      expect(g.runnerX, closeTo(LompatGetah.startX + LompatGetah.runSpeed * 0.5, 1e-9));
      miss(g);
      expect(g.runnerX, LompatGetah.startX);
      expect(g.power, 0);
      expect(g.charging, isFalse);
    });

    test('power swings up and back down while held', () {
      final g = LompatGetah()..press();
      expect(g.charging, isTrue);
      for (var i = 0; i < 30; i++) {
        g.step(1 / 60);
      }
      expect(g.power, closeTo(0.7, 0.01));
      for (var i = 0; i < 30; i++) {
        g.step(1 / 60);
      }
      expect(g.power, lessThan(0.7));
      expect(g.power, greaterThan(0.5));
    });

    test('letting go without holding does nothing', () {
      final g = LompatGetah();
      expect(g.release(), isNull);
    });

    test('solo: clears climb levels, two misses end the game', () {
      final g = LompatGetah();
      clear(g);
      clear(g);
      expect(g.level, 2);
      expect(g.firstTryClears, 2);
      miss(g);
      expect(g.over, isFalse);
      clear(g);
      expect(g.level, 3);
      expect(g.firstTryClears, 2);
      expect(g.levelsCleared, 3);
      miss(g);
      miss(g);
      expect(g.over, isTrue);
      expect(g.levelsCleared, 3);
      expect(g.release(), isNull);
      expect(g.step(1), isNull);
    });

    test('duo: players take turns and two misses knock you out', () {
      final g = LompatGetah(mode: GetahMode.duo);
      expect(g.player, 0);
      clear(g);
      expect(g.player, 1);
      miss(g);
      expect(g.player, 1);
      miss(g);
      expect(g.out, {1});
      expect(g.winner, 0);
      expect(g.over, isTrue);
    });

    test('duo: both clear and move up a level together', () {
      final g = LompatGetah(mode: GetahMode.duo);
      clear(g);
      miss(g);
      clear(g);
      expect(g.level, 1);
      expect(g.player, 0);
      expect(g.tries, [0, 0]);
      expect(g.over, isFalse);
    });

    test('duo: if everyone misses a level, it replays', () {
      final g = LompatGetah(mode: GetahMode.duo);
      miss(g);
      miss(g);
      expect(g.player, 1);
      miss(g);
      miss(g);
      expect(g.out, isEmpty);
      expect(g.level, 0);
      expect(g.over, isFalse);
      expect(g.player, 0);
      expect(g.tries, [0, 0]);
    });

    test('reset clears the match and can switch mode', () {
      final g = LompatGetah();
      miss(g);
      miss(g);
      expect(g.over, isTrue);
      g.reset(GetahMode.duo);
      expect(g.over, isFalse);
      expect(g.mode, GetahMode.duo);
      expect(g.level, 0);
      expect(g.out, isEmpty);
      expect(g.winner, isNull);
      expect(g.levelsCleared, 0);
    });
  });

  testWithGame<LompatGetahGame>('menu, a cleared jump scores, misses end the game', LompatGetahGame.new, (game) async {
    expect(game.inMenu, isTrue);
    game.onPress();
    expect(game.getah.charging, isFalse);
    game.startMode(GetahMode.solo);
    expect(game.inMenu, isFalse);
    game.getah
      ..runnerX = 0
      ..charging = true
      ..power = 0.6;
    game.onRelease();
    expect(game.score.value, 15);
    for (var i = 0; i < 90; i++) {
      game.update(1 / 60);
    }
    for (var miss = 0; miss < 2; miss++) {
      for (var i = 0; i < 60 * 5 && game.getah.tries[0] == miss && !game.getah.over; i++) {
        game.update(1 / 60);
      }
      for (var i = 0; i < 90; i++) {
        game.update(1 / 60);
      }
    }
    expect(game.isGameOver.value, isTrue);
    game.onPress();
    expect(game.getah.charging, isFalse);
    game.restart();
    expect(game.inMenu, isTrue);
    expect(game.getah.level, 0);
    expect(game.score.value, 0);
  });

  testWithGame<LompatGetahGame>('two players: the winner is named', LompatGetahGame.new, (game) async {
    game.startMode(GetahMode.duo);
    expect(game.nameOf(0), 'Red');
    expect(game.nameOf(1), 'Blue');
    game.getah
      ..runnerX = 0
      ..charging = true
      ..power = 0.6;
    game.onRelease();
    for (var turn = 0; turn < 2; turn++) {
      for (var i = 0; i < 60 * 5 && !game.getah.over && game.getah.tries[1] == turn; i++) {
        game.update(1 / 60);
      }
      for (var i = 0; i < 90; i++) {
        game.update(1 / 60);
      }
    }
    expect(game.getah.winner, 0);
    expect(game.isGameOver.value, isTrue);
  });

  testWithGame<LompatGetahGame>('a finger held through the result pause starts charging', LompatGetahGame.new, (game) async {
    game.startMode(GetahMode.solo);
    game.getah
      ..runnerX = 0
      ..charging = true
      ..power = 0.6;
    game.onRelease();
    expect(game.lastResult, JumpResult.cleared);
    game.onPress();
    expect(game.getah.charging, isFalse);
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.lastResult, isNull);
    expect(game.getah.charging, isTrue);
  });
}
