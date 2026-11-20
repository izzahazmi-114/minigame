import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/last_card/last_card_game.dart';
import 'package:minigame/games/last_card/last_card_logic.dart';

void main() {
  test('cards get readable names', () {
    expect(LastCardGame.cardName(const CardFace(CardColour.red, CardKind.number, 7)), 'Red 7');
    expect(LastCardGame.cardName(const CardFace(CardColour.wild, CardKind.wildDrawFour)), 'Wild +4');
    expect(LastCardGame.cardName(const CardFace(CardColour.blue, CardKind.swapHands)), 'Blue Swap Hands');
  });

  testWithGame<LastCardGame>('a computer turn is slow enough to follow and leaves a note of what happened', () => LastCardGame(rng: Random(4)), (game) async {
    await game.ready();
    final t = game.table;
    // Pass the turn to Ali by drawing and passing.
    while (game.yourTurn) {
      if (t.drawnCard == null) {
        t.drawForTurn();
      } else {
        t.pass();
      }
    }
    expect(t.current, isNot(0));
    final who = LastCardGame.names[t.current];
    // Nothing happens for the first second: the computer is "thinking".
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.lastMove, isEmpty);
    for (var i = 0; i < 60 * 2; i++) {
      game.update(1 / 60);
    }
    expect(game.lastMove, startsWith(who));
  });

  test('when a computer swaps hands the table pauses and says who swapped', () async {
    var seen = false;
    for (var seed = 0; seed < 12 && !seen; seed++) {
      final game = await initializeGame(() => LastCardGame(variant: LcVariant.swap70, rng: Random(seed)));
      await game.ready();
      final t = game.table;
      for (var i = 0; i < 60 * 400 && !game.isGameOver.value && !seen; i++) {
        if (game.yourTurn) {
          t.drawnCard == null ? t.drawForTurn() : t.pass();
        }
        game.update(1 / 60);
        if (game.lastMove.contains('swapped hands with') || game.lastMove.contains('passed their hand on')) {
          seen = true;
          expect(game.hold, greaterThan(1.5));
        }
      }
    }
    expect(seen, isTrue);
  });
}
