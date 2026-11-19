import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/last_card/last_card_logic.dart';

PlayCard card(CardColour c, CardKind k, [int n = -1]) => PlayCard(1000 + c.index * 100 + k.index * 10 + n, c, k, n);

/// Sets up a game where player 0 holds [hand] and the top card is [top].
LastCard setUp(List<PlayCard> hand, PlayCard top) {
  final g = LastCard(rng: Random(1));
  g.hands[0]
    ..clear()
    ..addAll(hand);
  g.discard
    ..clear()
    ..add(top);
  g.activeColour = top.colour;
  g.current = 0;
  return g;
}

void main() {
  test('the deck has 108 cards and everyone gets 7', () {
    expect(LastCard.buildDeck().length, 108);
    final g = LastCard(rng: Random(1));
    for (final h in g.hands) {
      expect(h.length, 7);
    }
    expect(g.top.kind, CardKind.number);
    expect(g.drawPile.length + g.discard.length + 28, 108);
  });

  test('match by colour, by number, by symbol, or play a wild', () {
    final g = setUp([], card(CardColour.red, CardKind.number, 5));
    expect(g.canPlay(card(CardColour.red, CardKind.number, 2)), isTrue);
    expect(g.canPlay(card(CardColour.blue, CardKind.number, 5)), isTrue);
    expect(g.canPlay(card(CardColour.blue, CardKind.number, 6)), isFalse);
    expect(g.canPlay(card(CardColour.wild, CardKind.wild)), isTrue);
    g.discard.add(card(CardColour.green, CardKind.skip));
    g.activeColour = CardColour.green;
    expect(g.canPlay(card(CardColour.yellow, CardKind.skip)), isTrue);
    expect(g.canPlay(card(CardColour.yellow, CardKind.reverse)), isFalse);
  });

  test('skip misses the next player', () {
    final skip = card(CardColour.red, CardKind.skip);
    final g = setUp([skip, card(CardColour.blue, CardKind.number, 1), card(CardColour.blue, CardKind.number, 2)], card(CardColour.red, CardKind.number, 3));
    final r = g.play(skip);
    expect(r.skipped, 1);
    expect(g.current, 2);
  });

  test('reverse changes direction', () {
    final rev = card(CardColour.red, CardKind.reverse);
    final g = setUp([rev, card(CardColour.blue, CardKind.number, 1), card(CardColour.blue, CardKind.number, 2)], card(CardColour.red, CardKind.number, 3));
    g.play(rev);
    expect(g.direction, -1);
    expect(g.current, 3);
  });

  test('draw two makes the next player draw and miss a turn', () {
    final d2 = card(CardColour.red, CardKind.drawTwo);
    final g = setUp([d2, card(CardColour.blue, CardKind.number, 1), card(CardColour.blue, CardKind.number, 2)], card(CardColour.red, CardKind.number, 3));
    final before = g.hands[1].length;
    final r = g.play(d2);
    expect(r.victim, 1);
    expect(g.hands[1].length, before + 2);
    expect(g.current, 2);
  });

  test('a wild sets the colour, and wild draw four gives 4 cards', () {
    final w4 = card(CardColour.wild, CardKind.wildDrawFour);
    final g = setUp([w4, card(CardColour.blue, CardKind.number, 1), card(CardColour.blue, CardKind.number, 2)], card(CardColour.red, CardKind.number, 3));
    expect(() => g.play(w4), throwsArgumentError);
    final before = g.hands[1].length;
    g.play(w4, colour: CardColour.green);
    expect(g.activeColour, CardColour.green);
    expect(g.hands[1].length, before + 4);
  });

  test('forgetting to call Last Card costs 2 cards', () {
    final a = card(CardColour.red, CardKind.number, 1);
    final g = setUp([a, card(CardColour.blue, CardKind.number, 2)], card(CardColour.red, CardKind.number, 3));
    final r = g.play(a);
    expect(r.penalty, 2);
    expect(g.hands[0].length, 3);
  });

  test('calling Last Card in time avoids the penalty', () {
    final a = card(CardColour.red, CardKind.number, 1);
    final g = setUp([a, card(CardColour.blue, CardKind.number, 2)], card(CardColour.red, CardKind.number, 3));
    expect(g.callLastCard(), isTrue);
    final r = g.play(a);
    expect(r.calledLastCard, isTrue);
    expect(g.hands[0].length, 1);
  });

  test('playing your last card wins', () {
    final a = card(CardColour.red, CardKind.number, 1);
    final g = setUp([a], card(CardColour.red, CardKind.number, 3));
    expect(g.play(a).won, isTrue);
    expect(g.winner, 0);
    expect(g.pointsAgainst(0), greaterThan(0));
  });

  test('a drawn card that fits may be played; one that does not ends the turn', () {
    final g = setUp([card(CardColour.blue, CardKind.number, 9)], card(CardColour.red, CardKind.number, 3));
    g.drawPile.add(card(CardColour.red, CardKind.number, 7));
    final c = g.drawForTurn()!;
    expect(g.current, 0);
    expect(g.playable, [c]);
    g.play(c);
    expect(g.current, 1);

    final h = setUp([card(CardColour.blue, CardKind.number, 9)], card(CardColour.red, CardKind.number, 3));
    h.drawPile.add(card(CardColour.green, CardKind.number, 7));
    h.drawForTurn();
    expect(h.current, 1);
  });

  test('the discards are reshuffled when the pile runs out', () {
    final g = LastCard(rng: Random(2));
    final topCard = g.top;
    g.discard.insertAll(0, g.drawPile);
    g.drawPile.clear();
    final drawn = g.draw(0, 3);
    expect(drawn.length, 3);
    expect(g.top, topCard);
  });

  test('computers play a whole round to the end', () {
    for (var seed = 0; seed < 5; seed++) {
      final g = LastCard(rng: Random(seed));
      final ai = LastCardAi(rng: Random(seed));
      var turns = 0;
      while (g.winner == null && turns < 2000) {
        if (g.hands[g.current].length == 2 && ai.remembersToCall()) g.callLastCard();
        final c = ai.choose(g);
        if (c == null) {
          final drawn = g.drawForTurn();
          if (g.drawnCard != null && drawn != null) {
            g.play(drawn, colour: drawn.isWild ? ai.pickColour(g, g.hands[g.current]) : null);
          }
        } else {
          g.play(c, colour: c.isWild ? ai.pickColour(g, g.hands[g.current]) : null);
        }
        turns++;
      }
      expect(g.winner, isNotNull, reason: 'seed $seed');
      // No card is ever lost or duplicated.
      final all = [...g.drawPile, ...g.discard, for (final h in g.hands) ...h];
      expect(all.length, 108);
      expect(all.map((c) => c.id).toSet().length, 108);
    }
  });

  test('the computer saves wilds and picks its strongest colour', () {
    final ai = LastCardAi(rng: Random(1));
    final g = setUp([card(CardColour.wild, CardKind.wild), card(CardColour.red, CardKind.number, 4)], card(CardColour.red, CardKind.number, 3));
    expect(ai.choose(g)!.isWild, isFalse);
    final hand = [card(CardColour.blue, CardKind.number, 1), card(CardColour.blue, CardKind.number, 2), card(CardColour.red, CardKind.number, 3)];
    expect(ai.pickColour(LastCard(rng: Random(1)), hand), CardColour.blue);
  });
}
