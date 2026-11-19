import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/last_card/last_card_logic.dart';

PlayCard card(CardColour c, CardKind k, [int n = -1]) => PlayCard(2000 + c.index * 100 + k.index * 10 + n, c, k, n);

/// Gives player 0 [hand] on top of [top], with every other hand at 5 cards.
LastCard table(LcVariant v, List<PlayCard> hand, PlayCard top) {
  final g = LastCard(variant: v, rng: Random(1));
  g.hands[0]
    ..clear()
    ..addAll(hand);
  for (var p = 1; p < 4; p++) {
    g.hands[p].removeRange(5, g.hands[p].length);
  }
  g.discard.add(top);
  g.activeColour = g.face(top).colour;
  g.current = 0;
  return g;
}

final red5 = card(CardColour.red, CardKind.number, 5);
PlayCard filler(int i) => card(CardColour.blue, CardKind.number, i);

/// Plays a round between computers and checks it ends with no cards lost.
void playOut(LcVariant v, int seed, int deckSize) {
  final g = LastCard(variant: v, rng: Random(seed));
  final ai = LastCardAi(rng: Random(seed));
  var turns = 0;
  while (g.winner == null && turns < 4000) {
    if (g.hands[g.current].length == 2 && ai.remembersToCall()) g.callLastCard();
    final c = ai.choose(g);
    if (c == null) {
      g.drawForTurn();
      continue;
    }
    g.play(
      c,
      colour: g.needsColour(c) ? ai.pickColour(g, g.hands[g.current]) : null,
      target: g.needsTarget(c) ? ai.pickTarget(g) : null,
    );
    turns++;
  }
  expect(g.winner, isNotNull, reason: '$v seed $seed');
  final all = [...g.drawPile, ...g.discard, for (final h in g.hands) ...h];
  expect(all.length, deckSize, reason: '$v seed $seed');
  expect(all.map((c) => c.id).toSet().length, deckSize);
}

void main() {
  group('Swap 7-0', () {
    test('a 7 swaps hands with the chosen player', () {
      final seven = card(CardColour.red, CardKind.number, 7);
      final g = table(LcVariant.swap70, [seven, filler(1), filler(2), filler(3)], red5);
      final theirs = g.hands[2].toList();
      expect(g.needsTarget(seven), isTrue);
      expect(() => g.play(seven), throwsArgumentError);
      final r = g.play(seven, target: 2);
      expect(r.swappedWith, 2);
      expect(g.hands[0], theirs);
      expect(g.hands[2].length, 3);
    });

    test('a 0 passes every hand along in the direction of play', () {
      final zero = card(CardColour.red, CardKind.number, 0);
      final g = table(LcVariant.swap70, [zero, filler(1), filler(2)], red5);
      final before = [for (final h in g.hands) h.toList()];
      g.play(zero);
      expect(g.hands[1].length, 2); // Your hand, minus the 0, went to the left.
      expect(g.hands[2], before[1]);
      expect(g.hands[3], before[2]);
      expect(g.hands[0], before[3]);
    });

    test('computers finish a round', () {
      for (var s = 0; s < 4; s++) {
        playOut(LcVariant.swap70, s, 108);
      }
    });
  });

  group('Wild Frenzy', () {
    test('100 cards, all wild, and anything can be played', () {
      final deck = LastCard.buildDeck(LcVariant.allWild);
      expect(deck.length, 100);
      expect(deck.every((c) => c.isWild), isTrue);
      final g = LastCard(variant: LcVariant.allWild, rng: Random(1));
      expect(g.playable.length, g.hands[0].length);
      expect(g.needsColour(g.hands[0].first), isFalse);
    });

    test('double skip misses two players', () {
      final ds = card(CardColour.wild, CardKind.doubleSkip);
      final g = table(LcVariant.allWild, [ds, card(CardColour.wild, CardKind.wild), card(CardColour.wild, CardKind.wild)], card(CardColour.wild, CardKind.wild));
      g.play(ds);
      expect(g.current, 3);
    });

    test('a targeted +2 hits the chosen player and play carries on', () {
      final t2 = card(CardColour.wild, CardKind.targetedDrawTwo);
      final g = table(LcVariant.allWild, [t2, card(CardColour.wild, CardKind.wild), card(CardColour.wild, CardKind.wild)], card(CardColour.wild, CardKind.wild));
      final r = g.play(t2, target: 3);
      expect(r.victim, 3);
      expect(g.hands[3].length, 7);
      expect(g.current, 1);
    });

    test('computers finish a round', () {
      for (var s = 0; s < 4; s++) {
        playOut(LcVariant.allWild, s, 100);
      }
    });
  });

  group('Savage', () {
    test('168 cards with the harsh ones in', () {
      final deck = LastCard.buildDeck(LcVariant.savage);
      expect(deck.length, 168);
      expect(deck.where((c) => c.kind == CardKind.wildDrawTen).length, 4);
    });

    test('draw cards stack, and the player who can\'t stack takes them all', () {
      final d2 = card(CardColour.red, CardKind.drawTwo);
      final g = table(LcVariant.savage, [d2, filler(1), filler(2)], red5);
      g.play(d2);
      expect(g.stackAmount, 2);
      expect(g.current, 1);
      // Player 1 stacks a +6 on it.
      final six = card(CardColour.wild, CardKind.wildDrawSix);
      g.hands[1].add(six);
      expect(g.playable, contains(six));
      expect(g.playable.every((c) => g.face(c).drawValue >= 2), isTrue);
      g.play(six, colour: CardColour.green);
      expect(g.stackAmount, 8);
      // Player 2 has nothing to stack and takes 8.
      g.hands[2]
        ..clear()
        ..addAll([filler(1), filler(2)]);
      expect(g.playable, isEmpty);
      g.drawForTurn();
      expect(g.hands[2].length, 10);
      expect(g.stackAmount, 0);
      expect(g.current, 3);
    });

    test('you keep drawing until you get a card you can play', () {
      final g = table(LcVariant.savage, [filler(1)], red5);
      g.drawPile.addAll([card(CardColour.red, CardKind.number, 2), filler(3), filler(4), filler(6)]);
      g.drawForTurn();
      expect(g.hands[0].length, 5);
      expect(g.drawnCard?.colour, CardColour.red);
      expect(g.current, 0);
    });

    test('skip everyone gives you another turn', () {
      final se = card(CardColour.red, CardKind.skipEveryone);
      final g = table(LcVariant.savage, [se, filler(1), filler(2)], red5);
      g.play(se);
      expect(g.current, 0);
    });

    test('discard all drops every card of that colour', () {
      final da = card(CardColour.blue, CardKind.discardAll);
      final g = table(LcVariant.savage, [da, filler(1), filler(2), card(CardColour.red, CardKind.number, 3)], card(CardColour.blue, CardKind.number, 8));
      final r = g.play(da);
      expect(r.discarded, 2);
      expect(g.hands[0].length, 1);
      expect(g.top, da);
    });

    test('holding 25 cards knocks you out', () {
      final g = table(LcVariant.savage, [filler(1)], red5);
      g.current = 1;
      g.stackAmount = 30;
      g.stackMin = 10;
      g.hands[1]
        ..clear()
        ..add(filler(2));
      g.drawForTurn();
      expect(g.eliminated[1], isTrue);
      expect(g.hands[1], isEmpty);
      expect(g.knockedOut, [1]);
      expect(g.nextPlayer(), isNot(1));
    });

    test('the last player standing wins', () {
      final g = table(LcVariant.savage, [filler(1)], red5);
      g.eliminated[2] = true;
      g.eliminated[3] = true;
      g.current = 1;
      g.stackAmount = 30;
      g.stackMin = 10;
      g.drawForTurn();
      expect(g.winner, 0);
    });

    test('computers finish a round', () {
      for (var s = 0; s < 4; s++) {
        playOut(LcVariant.savage, s, 168);
      }
    });
  });

  group('Light & Dark', () {
    test('112 two-sided cards, and flips pair with flips of the same colour slot', () {
      final deck = LastCard.buildDeck(LcVariant.lightDark, Random(1));
      expect(deck.length, 112);
      for (final c in deck) {
        expect(c.dark, isNotNull);
        expect(c.light.kind == CardKind.flip, c.dark!.kind == CardKind.flip);
        expect(LastCard.colours.contains(c.light.colour) || c.light.isWild, isTrue);
        expect(LastCard.darkColours.contains(c.dark!.colour) || c.dark!.isWild, isTrue);
      }
    });

    test('a flip card turns the game to the dark side', () {
      final g = LastCard(variant: LcVariant.lightDark, rng: Random(2));
      final flip = g.drawPile.firstWhere((c) => c.light.kind == CardKind.flip && c.light.colour == CardColour.red);
      g.drawPile.remove(flip);
      g.hands[0].add(flip);
      g.activeColour = CardColour.red;
      final r = g.play(flip);
      expect(r.flipped, isTrue);
      expect(g.darkSide, isTrue);
      expect(g.topFace.kind, CardKind.flip);
      expect(LastCard.darkColours, contains(g.activeColour));
      expect(g.activeColours, LastCard.darkColours);
    });

    test('dark wilds make the next player draw until your colour turns up', () {
      final g = LastCard(variant: LcVariant.lightDark, rng: Random(3))..darkSide = true;
      final w = g.drawPile.firstWhere((c) => c.dark!.kind == CardKind.wildDrawColour);
      g.drawPile.remove(w);
      g.hands[0].add(w);
      final before = g.hands[1].length;
      final r = g.play(w, colour: CardColour.teal);
      expect(r.victimDrew, greaterThan(0));
      expect(g.face(g.hands[1].last).colour == CardColour.teal || g.drawPile.isEmpty, isTrue);
      expect(g.hands[1].length, before + r.victimDrew);
      expect(g.current, 2);
    });

    test('light-side colours are refused for a wild once dark', () {
      final g = LastCard(variant: LcVariant.lightDark, rng: Random(4))..darkSide = true;
      final w = g.drawPile.firstWhere((c) => c.dark!.kind == CardKind.wild);
      g.drawPile.remove(w);
      g.hands[0].add(w);
      expect(() => g.play(w, colour: CardColour.red), throwsArgumentError);
    });

    test('computers finish a round', () {
      for (var s = 0; s < 4; s++) {
        playOut(LcVariant.lightDark, s, 112);
      }
    });
  });

  group('Jump-in', () {
    test('an identical card can be played out of turn, and play carries on from there', () {
      final g = table(LcVariant.jumpIn, [filler(1), filler(2), filler(3)], red5);
      g.current = 2;
      final copy = card(CardColour.red, CardKind.number, 5);
      g.hands[0].add(copy);
      expect(g.jumpCards(0), [copy]);
      expect(g.jumpCards(0).length, 1);
      g.jumpIn(0, copy);
      expect(g.top, copy);
      expect(g.current, 1);
    });

    test('a different colour or number is not a jump-in, and wilds never are', () {
      final g = table(LcVariant.jumpIn, [card(CardColour.blue, CardKind.number, 5), card(CardColour.red, CardKind.number, 6), card(CardColour.wild, CardKind.wild)], red5);
      expect(g.jumpCards(0), isEmpty);
    });

    test('jump-ins are off in other games', () {
      final g = table(LcVariant.classic, [card(CardColour.red, CardKind.number, 5), filler(1)], red5);
      expect(g.jumpCards(0), isEmpty);
    });

    test('jumping in down to one card counts as calling Last Card', () {
      final copy = card(CardColour.red, CardKind.number, 5);
      final g = table(LcVariant.jumpIn, [copy, filler(1)], red5);
      g.current = 3;
      final r = g.jumpIn(0, copy);
      expect(r.penalty, 0);
      expect(g.hands[0].length, 1);
    });

    test('computers finish a round', () {
      for (var s = 0; s < 3; s++) {
        playOut(LcVariant.jumpIn, s, 108);
      }
    });
  });

  group('Stacking', () {
    test('+2 and +4 stack, and a +2 cannot go on a +4', () {
      final d2 = card(CardColour.red, CardKind.drawTwo);
      final g = table(LcVariant.stacking, [d2, filler(1), filler(2)], red5);
      g.play(d2);
      expect(g.stackAmount, 2);
      final w4 = card(CardColour.wild, CardKind.wildDrawFour);
      final other2 = card(CardColour.green, CardKind.drawTwo);
      g.hands[1]
        ..clear()
        ..addAll([w4, other2, filler(4)]);
      expect(g.playable.toSet(), {w4, other2});
      g.play(w4, colour: CardColour.yellow);
      expect(g.stackAmount, 6);
      g.hands[2]
        ..clear()
        ..addAll([card(CardColour.yellow, CardKind.drawTwo), filler(5)]);
      expect(g.playable, isEmpty);
      g.drawForTurn();
      expect(g.hands[2].length, 8);
      expect(g.current, 3);
    });

    test('no knockouts or 7-0 in plain stacking', () {
      final g = LastCard(variant: LcVariant.stacking, rng: Random(1));
      expect(g.knockouts, isFalse);
      expect(g.sevenZero, isFalse);
      expect(g.drawUntilPlayable, isFalse);
    });

    test('computers finish a round', () {
      for (var s = 0; s < 3; s++) {
        playOut(LcVariant.stacking, s, 108);
      }
    });
  });

  group('Draw until you can play', () {
    test('drawing keeps going until a card fits', () {
      final g = table(LcVariant.drawUntil, [filler(1)], red5);
      g.drawPile.addAll([card(CardColour.green, CardKind.number, 5), filler(3), filler(4)]);
      g.drawForTurn();
      expect(g.lastDrawn.length, 3);
      expect(g.drawnCard?.number, 5);
      expect(g.current, 0);
    });

    test('no stacking in plain draw-until', () {
      expect(LastCard(variant: LcVariant.drawUntil, rng: Random(1)).stacking, isFalse);
    });

    test('computers finish a round', () {
      for (var s = 0; s < 3; s++) {
        playOut(LcVariant.drawUntil, s, 108);
      }
    });
  });
}
