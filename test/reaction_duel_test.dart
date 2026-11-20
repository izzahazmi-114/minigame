import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/reaction_duel/duel_logic.dart';
import 'package:minigame/games/reaction_duel/reaction_duel_game.dart';

void step(ReactionDuelGame g, [double seconds = 1 / 60]) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    g.update(1 / 60);
  }
}

/// Runs frames until [phase] (or a limit).
void until(ReactionDuelGame g, DuelPhase phase) {
  for (var i = 0; i < 60 * 20 && g.phase != phase && !g.isGameOver.value; i++) {
    g.update(1 / 60);
  }
}

void main() {
  group('Duel match', () {
    test('fastest tap scores; false starts and tricks give the point away', () {
      final m = DuelMatch(rng: Random(1));
      expect(m.record(0, RoundEnd.fastest, ms: 300), 0);
      expect(m.record(0, RoundEnd.falseStart), 1);
      expect(m.record(1, RoundEnd.trick), 0);
      expect(m.points, [2, 1]);
      expect(m.bestMs[0], 300);
      m.record(0, RoundEnd.fastest, ms: 250);
      expect(m.bestMs[0], 250);
      m.record(0, RoundEnd.fastest, ms: 400);
      expect(m.bestMs[0], 250);
      expect(m.over, isFalse);
      m.record(0, RoundEnd.fastest, ms: 310);
      expect(m.over, isTrue);
      expect(m.winner, 0);
    });

    test('waits are unpredictable and tricks only come from round 3', () {
      final m = DuelMatch(rng: Random(2));
      final waits = [for (var i = 0; i < 50; i++) m.nextWait()];
      expect(waits.every((w) => w >= 1.4 && w <= 4.6), isTrue);
      expect(waits.toSet().length, greaterThan(40));
      expect([for (var i = 0; i < 30; i++) m.nextHasTrick()].contains(true), isFalse);
      m.round = 3;
      expect([for (var i = 0; i < 60; i++) m.nextHasTrick()].contains(true), isTrue);
    });

    test('harder computers react faster', () {
      double avg(DuelLevel l) {
        final b = DuelBot(l, rng: Random(3));
        return [for (var i = 0; i < 200; i++) b.reactionMs()].reduce((a, b) => a + b) / 200;
      }

      expect(avg(DuelLevel.easy), greaterThan(avg(DuelLevel.normal)));
      expect(avg(DuelLevel.normal), greaterThan(avg(DuelLevel.hard)));
      expect(avg(DuelLevel.hard), greaterThan(180));
    });
  });

  testWithGame<ReactionDuelGame>('two players: tapping early loses, tapping first on green wins', () => ReactionDuelGame(rng: Random(4)), (game) async {
    game.start();
    until(game, DuelPhase.waiting);
    game.tap(1); // Blue jumps the gun.
    expect(game.phase, DuelPhase.result);
    expect(game.match.points, [1, 0]);
    until(game, DuelPhase.signal);
    step(game, 0.25);
    game.tap(1);
    game.tap(0); // Too late: the round is already over.
    expect(game.match.points, [1, 1]);
    expect(game.roundMs, inInclusiveRange(230, 270));
  });

  testWithGame<ReactionDuelGame>('a full match against the computer ends the game with a score', () => ReactionDuelGame(rng: Random(5)), (game) async {
    game.start(level: DuelLevel.easy);
    for (var i = 0; i < 60 * 120 && !game.isGameOver.value; i++) {
      // You react in 150 ms every time, and never fall for the trick.
      if (game.phase == DuelPhase.signal && game.phaseTime >= 0.15) game.tap(0);
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
    expect(game.match.winner, 0);
    expect(game.score.value, greaterThan(50));
  });

  testWithGame<ReactionDuelGame>('if nobody taps, the round is replayed with no point', () => ReactionDuelGame(rng: Random(6)), (game) async {
    game.start();
    until(game, DuelPhase.signal);
    step(game, 3.2);
    expect(game.tooSlow, isTrue);
    expect(game.match.points, [0, 0]);
    step(game, 2.2);
    expect(game.phase, isNot(DuelPhase.result));
  });
}
