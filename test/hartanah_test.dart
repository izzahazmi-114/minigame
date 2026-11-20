import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/hartanah/hartanah_game.dart';
import 'package:minigame/games/hartanah/hartanah_logic.dart';

void main() {
  group('Hartanah rules', () {
    test('the board has 24 spaces in six colour sets', () {
      expect(hartanahBoard.length, 24);
      for (var gr = 0; gr < Hartanah.groups; gr++) {
        expect(Hartanah.groupTowns(gr).length, inInclusiveRange(2, 3));
      }
      final cells = {for (var i = 0; i < 24; i++) HartanahGame.cellGrid(i)};
      expect(cells.length, 24);
    });

    test('passing Start pays, and rent doubles for a full set and grows with houses', () {
      final g = Hartanah(rng: Random(1));
      g.players[0].pos = 22;
      g.move(3);
      expect(g.players[0].pos, 1);
      expect(g.players[0].cash, Hartanah.startCash + Hartanah.passStart);

      g.owner[1] = 1;
      expect(g.rent(1), 6);
      g.owner[3] = 1;
      expect(g.rent(1), 12);
      g.players[1].cash = 1000;
      expect(g.canBuild(1, 1), isTrue);
      g.build(1, 1);
      expect(g.rent(1), 30);
      expect(g.players[1].cash, 1000 - Hartanah.buildCost(1));
    });

    test('a player who cannot pay sells up, then goes bankrupt', () {
      final g = Hartanah(rng: Random(2));
      g.owner[22] = 1;
      g.owner[23] = 1;
      g.houses[23] = 4;
      g.owner[1] = 0;
      g.players[0].cash = 10;
      expect(g.charge(0, 20, to: 1), isTrue); // Sold Kangar to the bank for $30.
      expect(g.owner[1], isNull);
      expect(g.players[0].cash, 20);
      g.players[0].pos = 23;
      g.current = 0;
      final before = g.players[1].cash;
      g.land(); // Tower rent on Kuala Lumpur: far more than $20.
      expect(g.players[0].out, isTrue);
      expect(g.players[1].cash, before + 20);
      expect(g.isOver, isTrue);
    });

    test('trades move towns and cash; computers want a fair deal', () {
      final g = Hartanah(rng: Random(3));
      final ai = HartanahAi(rng: Random(3));
      g.owner[5] = 1; // Ali has Kota Bharu.
      expect(ai.accepts(g, Trade(from: 0, to: 1, get: [5], cash: 10)), isFalse);
      final fair = Trade(from: 0, to: 1, get: [5], cash: 200);
      expect(ai.accepts(g, fair), isTrue);
      g.applyTrade(fair);
      expect(g.owner[5], 0);
      expect(g.players[0].cash, Hartanah.startCash - 200);
      expect(g.players[1].cash, Hartanah.startCash + 200);
      // Towns in a set with houses can't be traded.
      g.owner[22] = 1;
      g.owner[23] = 1;
      g.houses[22] = 1;
      expect(g.validTrade(Trade(from: 0, to: 1, get: [23], cash: 500)), isFalse);
    });

    test('a computer offers cash for the town that finishes its set', () {
      final g = Hartanah(rng: Random(4));
      g.owner[22] = 2;
      g.owner[23] = 0;
      Trade? t;
      for (var k = 0; k < 20 && t == null; k++) {
        t = HartanahAi(rng: Random(k)).offerFor(g, 2);
      }
      expect(t, isNotNull);
      expect(t!.get, [23]);
      expect(t.cash, greaterThan(hartanahBoard[23].price));
    });

    test('cash never goes negative and every game ends', () {
      for (var seed = 0; seed < 30; seed++) {
        final g = Hartanah(rng: Random(seed));
        final ai = HartanahAi(rng: Random(seed));
        var turns = 0;
        while (!g.isOver && turns < 2000) {
          turns++;
          g.roll();
          g.move(g.dice.$1 + g.dice.$2);
          final l = g.land();
          if (l.kind == LandKind.luck && Hartanah.cardMoves(l.card!) && !g.me.out) g.land();
          if (!g.me.out && g.canBuy(g.current) && ai.wantsToBuy(g, g.current)) g.buy(g.current);
          if (!g.me.out) {
            for (final i in ai.buildPlan(g, g.current)) {
              if (g.canBuild(g.current, i)) g.build(g.current, i);
            }
          }
          for (final p in g.players) {
            expect(p.cash, greaterThanOrEqualTo(0));
          }
          g.endTurn();
        }
        expect(g.isOver, isTrue, reason: 'seed $seed');
      }
    });
  });

  testWithGame<HartanahGame>('a full game plays to the end, with computers waiting before they roll', () => HartanahGame(rng: Random(5)), (game) async {
    var frames = 0;
    var rushed = false;
    while (!game.isGameOver.value && frames < 60 * 60 * 60) {
      frames++;
      if (game.humanTurn) {
        switch (game.phase) {
          case HPhase.waitRoll:
            game.rollDice();
          case HPhase.decide:
            game.buy();
          case HPhase.afterLand:
            game.endTurnButton();
          default:
            break;
        }
      }
      if (game.phase == HPhase.offer) game.answerOffer(false);
      final wasWaiting = game.phase == HPhase.waitRoll && !game.humanTurn;
      final waited = game.phaseTime;
      game.update(1 / 60);
      if (wasWaiting && game.phase == HPhase.rolling && waited < HartanahGame.aiRollDelay - 0.05) rushed = true;
    }
    expect(rushed, isFalse);
    expect(game.isGameOver.value, isTrue);
    expect(game.logic.log, isNotEmpty);
  });

  testWithGame<HartanahGame>('making an offer: tap their town, add cash, send', () => HartanahGame(rng: Random(6)), (game) async {
    game.logic.owner[5] = 1;
    game.openTrade();
    expect(game.phase, HPhase.trading);
    game.tapSpace(5);
    expect(game.tradeWant, 5);
    for (var k = 0; k < 4; k++) {
      game.adjustCash(50);
    }
    expect(game.tradeCash, 200);
    game.sendOffer();
    expect(game.logic.owner[5], 0);
    expect(game.phase, HPhase.waitRoll);
  });

  test('every space has a tappable square', () {
    for (var i = 0; i < 24; i++) {
      expect(HartanahGame.cellAt(HartanahGame.cellRect(i).center), i);
    }
  });
}
