import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/code_breaker/code_breaker_game.dart';
import 'package:minigame/games/code_breaker/code_logic.dart';
import 'package:minigame/games/echo_lights/echo_lights_game.dart';
import 'package:minigame/games/echo_lights/echo_logic.dart';

void draw(FlameGame g) {
  final rec = PictureRecorder();
  g.render(Canvas(rec));
  rec.endRecording();
}

void main() {
  group('Code Breaker', () {
    test('scoring counts each peg once', () {
      expect(scoreGuess([0, 1, 2, 3], [0, 1, 2, 3]), const CodeScore(4, 0));
      expect(scoreGuess([3, 2, 1, 0], [0, 1, 2, 3]), const CodeScore(0, 4));
      expect(scoreGuess([0, 0, 1, 1], [0, 1, 2, 3]), const CodeScore(1, 1));
      expect(scoreGuess([1, 1, 1, 1], [1, 2, 1, 3]), const CodeScore(2, 0));
      expect(scoreGuess([4, 4, 5, 5], [0, 1, 2, 3]), const CodeScore(0, 0));
    });

    test('codes follow the level rules', () {
      final cb = CodeBreaker(rng: Random(1));
      for (var i = 0; i < 50; i++) {
        cb.newCode();
        expect(cb.code.length, 4);
        expect(cb.code.toSet().length, 4); // No repeats on level 1.
        expect(cb.code.every((c) => c < 6), isTrue);
      }
      cb.level = 7;
      cb.newCode();
      expect(cb.code.length, 5);
      expect(cb.rules.tries, 8);
    });

    test('fill, undo, check; cracking moves up a level', () {
      final cb = CodeBreaker(rng: Random(2))..newCode(fixed: [0, 1, 2, 3]);
      cb
        ..addColor(0)
        ..addColor(5);
      expect(cb.check(), CheckResult.notFull);
      cb
        ..backspace()
        ..addColor(1)
        ..addColor(3)
        ..addColor(2);
      expect(cb.check(), CheckResult.ok);
      expect(cb.scores.last, const CodeScore(2, 2));
      for (final c in [0, 1, 2, 3]) {
        cb.addColor(c);
      }
      expect(cb.check(), CheckResult.cracked);
      expect(cb.points, 20 * 9 + 50);
      cb.nextCode();
      expect(cb.level, 2);
    });

    test('running out of tries costs a heart', () {
      final cb = CodeBreaker(rng: Random(3))..newCode(fixed: [0, 1, 2, 3]);
      CheckResult r = CheckResult.ok;
      for (var t = 0; t < cb.rules.tries; t++) {
        for (final c in [5, 5, 5, 5]) {
          cb.addColor(c);
        }
        r = cb.check();
      }
      expect(r, CheckResult.failed);
      expect(cb.hearts, CodeBreaker.startHearts - 1);
      cb.nextCode();
      expect(cb.level, 1);
    });
  });

  testWithGame<CodeBreakerGame>('code breaker: crack one, then fail three to end', () => CodeBreakerGame(rng: Random(4)), (game) async {
    draw(game);
    for (final c in game.cb.code) {
      game.pickColor(c);
    }
    draw(game);
    game.check();
    expect(game.score.value, greaterThan(0));
    draw(game);
    game.update(CodeBreakerGame.revealTime + 0.1);
    expect(game.cb.level, 2);
    for (var code = 0; code < 3; code++) {
      for (var t = 0; t < game.cb.rules.tries; t++) {
        // A guess that is never right: the code has no repeats at level 2.
        for (var i = 0; i < game.cb.rules.pegs; i++) {
          game.pickColor(game.cb.code[0] == 0 ? 1 : 0);
        }
        game.check();
      }
      game.update(CodeBreakerGame.revealTime + 0.1);
    }
    game.update(1);
    expect(game.isGameOver.value, isTrue);
  });

  group('Echo Lights', () {
    test('repeat the pattern to finish a round; the next adds one', () {
      final e = EchoLights(rng: Random(5));
      expect(e.round, 1);
      expect(e.press(e.sequence[0]), EchoResult.roundDone);
      e.nextRound();
      expect(e.round, 2);
      expect(e.press(e.sequence[0]), EchoResult.right);
      expect(e.press(e.sequence[1]), EchoResult.roundDone);
    });

    test('a wrong pad ends it', () {
      final e = EchoLights(rng: Random(6));
      expect(e.press((e.sequence[0] + 1) % 4), EchoResult.wrong);
      expect(e.dead, isTrue);
      expect(e.press(e.sequence[0]), EchoResult.ignored);
    });

    test('the pattern speeds up but never too fast', () {
      final e = EchoLights(rng: Random(7));
      final slow = e.flashTime;
      for (var i = 0; i < 40; i++) {
        e.nextRound();
      }
      expect(e.flashTime, lessThan(slow));
      expect(e.flashTime, greaterThanOrEqualTo(0.22));
    });

    test('taps land on the right pad', () {
      const c = EchoLightsGame.center;
      expect(EchoLightsGame.padAt(c + const Offset(-80, -80)), 0);
      expect(EchoLightsGame.padAt(c + const Offset(80, -80)), 1);
      expect(EchoLightsGame.padAt(c + const Offset(-80, 80)), 2);
      expect(EchoLightsGame.padAt(c + const Offset(80, 80)), 3);
      expect(EchoLightsGame.padAt(c), isNull);
      expect(EchoLightsGame.padAt(c + const Offset(300, 0)), isNull);
    });
  });

  testWithGame<EchoLightsGame>('echo lights: watch, repeat three rounds, then time out', () => EchoLightsGame(rng: Random(8)), (game) async {
    for (var round = 0; round < 3; round++) {
      var seen = false;
      while (game.phase == EchoPhase.watch) {
        game.update(1 / 60);
        if (game.showing != null) seen = true;
        draw(game);
      }
      expect(seen, isTrue);
      for (final p in [...game.echo.sequence]) {
        game.press(p);
      }
      game.update(1);
    }
    expect(game.echo.round, 4);
    expect(game.score.value, 10 + 20 + 30);
    while (game.phase == EchoPhase.watch) {
      game.update(1 / 60);
    }
    // Do nothing: the turn timer runs out.
    for (var i = 0; i < 60 * 10 && !game.isGameOver.value; i++) {
      game.update(1 / 60);
      if (i % 20 == 0) draw(game);
    }
    expect(game.isGameOver.value, isTrue);
  });
}
