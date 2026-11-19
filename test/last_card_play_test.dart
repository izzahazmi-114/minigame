import 'dart:math';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/last_card/last_card_game.dart';
import 'package:minigame/games/last_card/last_card_logic.dart';

void run(FlameGame game, double seconds) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    game.update(1 / 60);
  }
}

void main() {
  testWithGame<LastCardGame>('Last Card loads and runs', LastCardGame.new, (game) async {
    await game.ready();
    run(game, 2);
  });

  testWithGame<LastCardGame>('after your move the computers play and it comes back to you', () => LastCardGame(rng: Random(1)), (game) async {
    await game.ready();
    final t = game.table;
    // Make sure you have something to play.
    final c = PlayCard(500, t.activeColour, CardKind.number, 4);
    t.hands[0].add(c);
    expect(game.yourTurn, isTrue);
    final before = t.hands[0].length;
    t.play(c);
    var back = false;
    for (var i = 0; i < 60 * 20 && !back; i++) {
      game.update(1 / 60);
      back = game.yourTurn || t.winner != null;
    }
    expect(back, isTrue);
    expect(t.hands[0].length, lessThanOrEqualTo(before + 4));
  });

  testWithGame<LastCardGame>('a whole round with you drawing every time ends with a winner', () => LastCardGame(rng: Random(2)), (game) async {
    await game.ready();
    final t = game.table;
    final ai = LastCardAi(rng: Random(9));
    for (var i = 0; i < 60 * 600 && !game.isGameOver.value; i++) {
      if (game.yourTurn) {
        // Play like a computer would, through the same table.
        if (t.hands[0].length == 2) t.callLastCard();
        final pick = ai.choose(t);
        if (pick != null) {
          t.play(pick, colour: pick.isWild ? ai.pickColour(t, t.hands[0]) : null);
          if (t.winner != null) game.update(1 / 60);
        } else if (t.drawnCard == null) {
          t.drawForTurn();
        } else {
          t.pass();
        }
      }
      game.update(1 / 60);
    }
    expect(t.winner, isNotNull);
  });

  group('variations play to the end', () {
    for (final v in LcVariant.values) {
      testWithGame<LastCardGame>('${v.name} round finishes', () => LastCardGame(variant: v, rng: Random(v.index + 10)), (game) async {
        await game.ready();
        final t = game.table;
        final ai = LastCardAi(rng: Random(5));
        for (var i = 0; i < 60 * 900 && !game.isGameOver.value; i++) {
          if (game.yourTurn) {
            if (t.hands[0].length == 2) t.callLastCard();
            final pick = ai.choose(t);
            if (pick != null) {
              t.play(pick, colour: t.needsColour(pick) ? ai.pickColour(t, t.hands[0]) : null, target: t.needsTarget(pick) ? ai.pickTarget(t) : null);
              t.knockedOut.clear();
            } else if (t.drawnCard == null) {
              t.drawForTurn();
              t.knockedOut.clear();
            } else {
              t.pass();
            }
            if (t.winner != null || t.eliminated[0]) break;
          }
          game.update(1 / 60);
        }
        expect(t.winner != null || t.eliminated[0], isTrue);
      });
    }
  });
}
