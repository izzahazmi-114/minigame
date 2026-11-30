import 'dart:math';
import 'dart:ui';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/kutip_kelapa/kelapa_art.dart';
import 'package:minigame/games/kutip_kelapa/kelapa_bot.dart';
import 'package:minigame/games/kutip_kelapa/kelapa_cards.dart';
import 'package:minigame/games/kutip_kelapa/kelapa_logic.dart';
import 'package:minigame/games/kutip_kelapa/kelapa_tips.dart';
import 'package:minigame/games/kutip_kelapa/kutip_kelapa_game.dart';
import 'package:minigame/shared/floating_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Puts [cards] on top of the draw pile, first card drawn first.
void stack(KutipKelapa g, List<KCard> cards) => g.deck = cards.reversed.toList();

/// A fresh 3-player game dealt 5, 6, 7 (seats 1, 2, 0), then [more].
KutipKelapa dealt567([List<KCard> more = const []]) {
  final g = KutipKelapa(players: 3, rng: Random(1));
  stack(g, [KCard.n(5), KCard.n(6), KCard.n(7), ...more]);
  g.hit();
  g.hit();
  g.hit();
  return g;
}

void main() {
  group('Kutip Kelapa cards', () {
    test('the deck has 94 cards in the right mix', () {
      final d = buildDeck();
      expect(d.length, 94);
      for (var v = 1; v <= 12; v++) {
        expect(d.where((c) => c == KCard.n(v)).length, v, reason: '$v');
      }
      expect(d.where((c) => c == KCard.n(0)).length, 1);
      for (final v in [2, 4, 6, 8, 10]) {
        expect(d.where((c) => c == KCard.plus(v)).length, 1);
      }
      expect(d.where((c) => c.kind == CardKind.times2).length, 1);
      for (final k in [CardKind.hujan, CardKind.ribut, CardKind.tangga]) {
        expect(d.where((c) => c.kind == k).length, 3);
      }
      expect(d.where((c) => c.isAction).length, 9);
    });

    test('round score: numbers, then x2, then bonuses, then +15', () {
      final s = KSeat()
        ..numbers.addAll([1, 2, 3])
        ..bonuses.addAll([const KCard.times2(), KCard.plus(4)]);
      expect(s.roundScore, (1 + 2 + 3) * 2 + 4);
      expect(s.sevenUnique, isFalse);
      s.numbers.addAll([4, 5, 6, 0]);
      expect(s.sevenUnique, isTrue);
      expect(s.roundScore, 21 * 2 + 4 + 15);
      s.state = SeatState.busted;
      expect(s.roundScore, 0);
      expect(s.inRound, isFalse);
    });

    test('bonus cards do not count toward seven different', () {
      final s = KSeat()
        ..numbers.addAll([1, 2, 3, 4, 5, 6])
        ..bonuses.addAll([KCard.plus(2), KCard.plus(4)]);
      expect(s.sevenUnique, isFalse);
    });

    test('clearing a seat readies it for the next round', () {
      final s = KSeat()
        ..numbers.add(5)
        ..bonuses.add(KCard.plus(2))
        ..hasTangga = true
        ..state = SeatState.stayed
        ..total = 40;
      s.clearRound();
      expect(s.numbers, isEmpty);
      expect(s.bonuses, isEmpty);
      expect(s.hasTangga, isFalse);
      expect(s.inRound, isTrue);
      expect(s.total, 40);
    });
  });

  group('Kutip Kelapa rounds', () {
    test('dealing gives one card each starting left of the dealer, then turns start', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      stack(g, [KCard.n(5), KCard.n(6), KCard.n(7)]);
      expect(g.phase, KPhase.dealing);
      expect(g.mustHit, isTrue);
      expect(g.canStay, isFalse);
      expect(g.actor, 1);
      g.hit();
      g.hit();
      g.hit();
      expect(g.seats.map((s) => s.numbers.single), [7, 5, 6]);
      expect(g.phase, KPhase.turn);
      expect(g.actor, 1);
      expect(g.canStay, isTrue);
    });

    test('a duplicate number busts', () {
      final g = dealt567([KCard.n(5)]);
      final d = g.hit();
      expect(d.seat, 1);
      expect(d.outcome, DrawOutcome.bust);
      expect(g.seats[1].state, SeatState.busted);
      expect(g.seats[1].roundScore, 0);
      expect(g.actor, 2);
    });

    test('staying banks and passes the turn', () {
      final g = dealt567();
      g.stay();
      expect(g.seats[1].state, SeatState.stayed);
      expect(g.actor, 2);
    });

    test('seven different numbers ends the round with +15', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      stack(g, [for (final v in [0, 10, 11, 1, 2, 3, 4, 5, 6]) KCard.n(v)]);
      g.hit();
      g.hit();
      g.hit();
      expect(g.hit().outcome, DrawOutcome.added); // seat 1 takes 1
      g.stay(); // seat 2
      g.stay(); // seat 0
      KDraw? last;
      for (var i = 0; i < 5; i++) {
        expect(g.actor, 1);
        last = g.hit();
      }
      expect(last!.outcome, DrawOutcome.seven);
      expect(g.phase, KPhase.roundOver);
      expect(g.seats[1].total, 21 + 15);
      expect(g.seats[2].total, 10);
      expect(g.seats[0].total, 11);
    });

    test('the round ends when nobody is still in, and totals add up', () {
      final g = dealt567();
      g.stay();
      g.stay();
      expect(g.phase, KPhase.turn);
      g.stay();
      expect(g.phase, KPhase.roundOver);
      expect(g.seats.map((s) => s.total), [7, 5, 6]);
    });

    test('reaching 200 ends the game; ties share the win', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      g.seats[0].total = 195;
      g.seats[1].total = 195;
      g.seats[2].total = 10;
      stack(g, [KCard.n(5), KCard.n(1), KCard.n(5)]);
      g.hit();
      g.hit();
      g.hit();
      g.stay();
      g.stay();
      g.stay();
      expect(g.phase, KPhase.gameOver);
      expect(g.winners, [0, 1]);
    });

    test('next round moves the dealer and clears the table', () {
      final g = dealt567();
      g.stay();
      g.stay();
      g.stay();
      g.nextRound();
      expect(g.dealer, 1);
      expect(g.round, 2);
      expect(g.phase, KPhase.dealing);
      expect(g.actor, 2);
      expect(g.seats.every((s) => s.numbers.isEmpty && s.inRound), isTrue);
      expect(g.discard, containsAll([KCard.n(5), KCard.n(6), KCard.n(7)]));
    });

    test('empty draw pile reshuffles the discards', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      g.deck = [];
      g.discard = [KCard.n(3)];
      expect(g.hit().card, KCard.n(3));
      expect(g.discard, isEmpty);
    });

    test('hit and stay do nothing between rounds', () {
      final g = dealt567();
      g.stay();
      g.stay();
      g.stay();
      g.stay();
      expect(g.phase, KPhase.roundOver);
      expect(g.hit, throwsStateError);
    });

    test('reset starts a new game', () {
      final g = dealt567();
      g.seats[0].total = 150;
      g.reset();
      expect(g.seats.every((s) => s.total == 0 && s.numbers.isEmpty), isTrue);
      expect(g.round, 1);
      expect(g.dealer, 0);
      expect(g.deck.length, 94);
      expect(g.phase, KPhase.dealing);
    });
  });

  group('Kutip Kelapa special cards', () {
    test('bonus cards add to the score', () {
      final g = dealt567([KCard.plus(4), const KCard.times2()]);
      expect(g.hit().outcome, DrawOutcome.added);
      expect(g.seats[1].roundScore, 9);
      g.stay();
      g.stay();
      expect(g.actor, 1);
      g.hit();
      expect(g.seats[1].roundScore, 5 * 2 + 4);
    });

    test('Hujan freezes the chosen player', () {
      final g = dealt567([const KCard.hujan()]);
      expect(g.hit().outcome, DrawOutcome.action);
      expect(g.phase, KPhase.chooseTarget);
      expect(g.chooser, 1);
      expect(g.pendingAction, const KCard.hujan());
      expect(g.targetChoices, [0, 1, 2]);
      g.chooseTarget(2);
      expect(g.seats[2].state, SeatState.frozen);
      expect(g.phase, KPhase.turn);
      expect(g.actor, 0);
    });

    test('choosing a player who cannot be picked does nothing', () {
      final g = dealt567([const KCard.hujan()]);
      g.hit();
      g.chooseTarget(7);
      expect(g.phase, KPhase.chooseTarget);
    });

    test('Ribut makes the target flip three', () {
      final g = dealt567([const KCard.ribut(), KCard.n(1), KCard.n(2), KCard.n(3)]);
      g.hit();
      g.chooseTarget(0);
      expect(g.forcedSeat, 0);
      expect(g.forcedLeft, 3);
      expect(g.actor, 0);
      expect(g.mustHit, isTrue);
      expect(g.canStay, isFalse);
      g.hit();
      g.hit();
      g.hit();
      expect(g.seats[0].numbers, [7, 1, 2, 3]);
      expect(g.forcedSeat, isNull);
      expect(g.forcedLeft, 0);
      expect(g.actor, 2);
      expect(g.canStay, isTrue);
    });

    test('Ribut stops early on a bust', () {
      final g = dealt567([const KCard.ribut(), KCard.n(1), KCard.n(7)]);
      g.hit();
      g.chooseTarget(0);
      g.hit();
      expect(g.hit().outcome, DrawOutcome.bust);
      expect(g.forcedSeat, isNull);
      expect(g.actor, 2);
    });

    test('actions drawn during Ribut resolve after the flips', () {
      final g = dealt567([const KCard.ribut(), KCard.n(2), const KCard.hujan(), KCard.n(9)]);
      g.hit();
      g.chooseTarget(0);
      g.hit();
      expect(g.hit().outcome, DrawOutcome.action);
      expect(g.phase, KPhase.turn);
      expect(g.actor, 0);
      g.hit();
      expect(g.phase, KPhase.chooseTarget);
      expect(g.chooser, 0);
      g.chooseTarget(1);
      expect(g.seats[1].state, SeatState.frozen);
      expect(g.actor, 2);
    });

    test('bust during Ribut drops set-aside actions', () {
      final g = dealt567([const KCard.ribut(), const KCard.hujan(), KCard.n(7)]);
      g.hit();
      g.chooseTarget(0);
      g.hit();
      g.hit();
      expect(g.seats[0].state, SeatState.busted);
      expect(g.phase, KPhase.turn);
      expect(g.discard, contains(const KCard.hujan()));
      expect(g.actor, 2);
    });

    test('a Tangga drawn during Ribut saves the rest of the flips', () {
      final g = dealt567([const KCard.ribut(), const KCard.tangga(), KCard.n(7), KCard.n(8)]);
      g.hit();
      g.chooseTarget(0);
      expect(g.hit().outcome, DrawOutcome.tanggaKept);
      expect(g.hit().outcome, DrawOutcome.saved);
      g.hit();
      expect(g.seats[0].inRound, isTrue);
      expect(g.seats[0].numbers, [7, 8]);
      expect(g.forcedSeat, isNull);
    });

    test('Tangga saves one bust', () {
      final g = dealt567([const KCard.tangga(), KCard.n(5)]);
      expect(g.hit().outcome, DrawOutcome.tanggaKept);
      expect(g.seats[1].hasTangga, isTrue);
      g.stay();
      g.stay();
      expect(g.hit().outcome, DrawOutcome.saved);
      expect(g.seats[1].inRound, isTrue);
      expect(g.seats[1].hasTangga, isFalse);
      expect(g.seats[1].numbers, [5]);
      expect(g.discard, containsAll([KCard.n(5), const KCard.tangga()]));
    });

    test('a second Tangga goes to another player', () {
      final g = dealt567([const KCard.tangga(), KCard.n(1), KCard.n(2), const KCard.tangga()]);
      g.hit();
      g.hit();
      g.hit();
      expect(g.hit().outcome, DrawOutcome.action);
      expect(g.phase, KPhase.chooseTarget);
      expect(g.targetChoices, [0, 2]);
      g.chooseTarget(2);
      expect(g.seats[2].hasTangga, isTrue);
      expect(g.actor, 2);
    });

    test('a second Tangga nobody can take is discarded', () {
      final g = dealt567([const KCard.tangga(), const KCard.tangga()]);
      g.hit();
      g.stay();
      g.stay();
      expect(g.hit().outcome, DrawOutcome.discarded);
      expect(g.discard, contains(const KCard.tangga()));
      expect(g.actor, 1);
    });

    test('only one player in: actions target them', () {
      final g = dealt567([const KCard.hujan()]);
      g.stay();
      g.stay();
      expect(g.hit().outcome, DrawOutcome.action);
      expect(g.seats[0].state, SeatState.frozen);
      expect(g.phase, KPhase.roundOver);
    });

    test('actions dealt during the deal resolve before dealing continues', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      stack(g, [const KCard.ribut(), KCard.n(1), KCard.n(2), KCard.n(3), KCard.n(4)]);
      g.hit();
      expect(g.phase, KPhase.chooseTarget);
      g.chooseTarget(2);
      expect(g.phase, KPhase.dealing);
      g.hit();
      g.hit();
      g.hit();
      expect(g.seats[2].numbers, [1, 2, 3]);
      expect(g.actor, 0);
      g.hit();
      expect(g.seats[0].numbers, [4]);
      expect(g.phase, KPhase.turn);
      expect(g.actor, 1);
    });
  });

  group('Kutip Kelapa computer players', () {
    List<KCard> nums(List<int> v) => [for (final x in v) KCard.n(x)];

    test('bust chance counts held numbers left in the pile', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      g.seats[1].numbers.add(12);
      g.deck = nums([12, 12, 12, 12, 1, 2, 3, 4, 5, 6]);
      expect(bustChance(g, 1), closeTo(0.4, 1e-9));
      g.deck = [];
      expect(bustChance(g, 1), 0);
    });

    test('careful stays sooner than greedy', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      g.seats[1].numbers.add(12);
      g.deck = nums([12, 12, 12, 1, 2, 3, 4, 5, 6, 7]);
      expect(KelapaBot(BotStyle.careful).wantsHit(g, 1), isFalse);
      expect(KelapaBot(BotStyle.greedy).wantsHit(g, 1), isTrue);
    });

    test('careful banks a good total', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      g.seats[1].numbers.addAll([12, 9]);
      g.deck = nums([1, 2, 3, 4, 5, 6, 7, 8, 10, 11]);
      expect(KelapaBot(BotStyle.careful).wantsHit(g, 1), isFalse);
    });

    test('greedy goes for seven when holding six', () {
      final g = KutipKelapa(players: 3, rng: Random(1));
      g.seats[1].numbers.addAll([1, 2, 3, 4, 5, 6]);
      g.deck = nums([1, 2, 3, 4, 5, 6, 7]);
      expect(KelapaBot(BotStyle.greedy).wantsHit(g, 1), isTrue);
    });

    test('Hujan goes to the leader, Ribut to the riskiest', () {
      final g = dealt567([const KCard.hujan()]);
      g.seats[0].total = 10;
      g.seats[1].total = 50;
      g.seats[2].total = 100;
      g.hit(); // seat 1 draws Hujan
      expect(KelapaBot(BotStyle.careful).pickTarget(g, 1), 2);

      final r = dealt567([const KCard.ribut()]);
      r.hit();
      r.deck = nums([7, 7, 7, 1]);
      expect(KelapaBot(BotStyle.careful).pickTarget(r, 1), 0);
    });

    test('a bot freezes itself with a big round total', () {
      final g = dealt567([const KCard.hujan()]);
      g.seats[1].numbers.addAll([12, 11, 10]);
      g.hit();
      expect(KelapaBot(BotStyle.careful).pickTarget(g, 1), 1);
    });

    test('a full bot-only game finishes', () {
      for (var seed = 0; seed < 5; seed++) {
        final g = KutipKelapa(players: 4, rng: Random(seed));
        final bots = [for (var i = 0; i < 4; i++) KelapaBot(BotStyle.values[i % 3], rng: Random(i))];
        var steps = 0;
        while (g.phase != KPhase.gameOver && steps++ < 20000) {
          switch (g.phase) {
            case KPhase.roundOver:
              g.nextRound();
            case KPhase.chooseTarget:
              g.chooseTarget(bots[g.chooser!].pickTarget(g, g.chooser!));
            default:
              if (g.mustHit || bots[g.actor].wantsHit(g, g.actor)) {
                g.hit();
              } else {
                g.stay();
              }
          }
        }
        expect(g.phase, KPhase.gameOver, reason: 'seed $seed');
        expect(g.seats.map((s) => s.total).reduce(max), greaterThanOrEqualTo(200));
      }
    });
  });

  testWithGame<KutipKelapaGame>('setup rules: 2 to 6 seats, always one friend', () => KutipKelapaGame(tips: false, rng: Random(1)), (game) async {
    expect(game.screen, KScreen.setup);
    expect(game.playerCount, 3);
    for (var i = 0; i < 10; i++) {
      game.changePlayers(1);
    }
    expect(game.playerCount, 6);
    for (var i = 0; i < 10; i++) {
      game.changePlayers(-1);
    }
    expect(game.playerCount, 2);
    game.toggleSeat(0);
    expect(game.isFriend[0], isTrue);
    game.toggleSeat(1);
    expect(game.isFriend[1], isTrue);
    game.toggleSeat(0);
    expect(game.isFriend[0], isFalse);
    game.toggleSeat(4);
    expect(game.isFriend[4], isFalse);
  });

  testWithGame<KutipKelapaGame>('two friends pass the phone; a friend can finish a game', () => KutipKelapaGame(tips: false, rng: Random(2)), (game) async {
    game.changePlayers(1);
    game.toggleSeat(1);
    game.startMatch();
    expect(game.screen, KScreen.play);
    var sawPass = false;
    var sawSummary = false;
    for (var i = 0; i < 200000 && !game.isGameOver.value; i++) {
      switch (game.screen) {
        case KScreen.pass:
          sawPass = true;
          game.passReady();
          game.update(0.2);
        case KScreen.summary:
          sawSummary = true;
          game.continueRound();
          game.update(0.2);
        default:
          final m = game.match!;
          if (m.phase == KPhase.chooseTarget) {
            if (game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
          } else if (m.canStay && game.isFriend[m.actor] && m.seats[m.actor].numbers.length >= 3) {
            game.turun();
          } else {
            game.petik();
          }
          game.update(0.2);
      }
    }
    expect(sawPass, isTrue);
    expect(sawSummary, isTrue);
    expect(game.isGameOver.value, isTrue);
    expect(game.match!.phase, KPhase.gameOver);
    expect(game.score.value, game.match!.seats.take(2).map((s) => s.total).reduce(max));
    game.restart();
    expect(game.screen, KScreen.setup);
    expect(game.score.value, 0);
  });

  testWithGame<KutipKelapaGame>('taps during a computer turn do nothing', () => KutipKelapaGame(tips: false, rng: Random(3)), (game) async {
    game.startMatch();
    final m = game.match!;
    for (var i = 0; i < 2000; i++) {
      if (m.phase == KPhase.turn && !game.isFriend[m.actor] && game.screen == KScreen.play) break;
      if (m.forcedSeat != null && game.isFriend[m.forcedSeat!]) game.petik();
      if (m.phase == KPhase.turn && game.isFriend[m.actor]) game.turun();
      if (m.phase == KPhase.chooseTarget && game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
      if (game.screen == KScreen.summary) game.continueRound();
      game.update(0.1);
    }
    expect(game.isFriend[m.actor], isFalse);
    final who = m.actor;
    final before = m.seats[who].numbers.length;
    game.petik();
    game.turun();
    expect(m.seats[who].numbers.length, before);
    expect(m.seats[who].inRound, isTrue);
  });

  /// Runs [game] until a friend's own turn with a choice, tapping through
  /// pass screens and summaries.
  void toFriendTurn(KutipKelapaGame game) {
    for (var i = 0; i < 5000; i++) {
      final m = game.match!;
      if (game.screen == KScreen.play && m.canStay && game.isFriend[m.actor]) {
        game.update(2.0); // let any pause end
        game.update(0.01); // then the pass check runs
        if (game.screen == KScreen.play) return;
        continue;
      }
      if (game.screen == KScreen.pass) game.passReady();
      if (game.screen == KScreen.summary) game.continueRound();
      if (m.phase == KPhase.chooseTarget && game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
      if (m.forcedSeat != null && game.isFriend[m.forcedSeat!]) game.petik();
      game.update(0.3);
    }
  }

  testWithGame<KutipKelapaGame>('a quick extra tap does not skip the pass screen', () => KutipKelapaGame(tips: false, rng: Random(5)), (game) async {
    game.changePlayers(-1);
    game.toggleSeat(1);
    game.startMatch();
    for (var i = 0; i < 500 && game.screen != KScreen.pass; i++) {
      game.update(0.1);
    }
    expect(game.screen, KScreen.pass);
    game.passReady();
    expect(game.screen, KScreen.pass);
    game.update(0.6);
    game.passReady();
    expect(game.screen, KScreen.play);
  });

  testWithGame<KutipKelapaGame>('a fall shows before the phone is passed on', () => KutipKelapaGame(tips: false, rng: Random(6)), (game) async {
    game.changePlayers(-1);
    game.toggleSeat(1);
    game.startMatch();
    toFriendTurn(game);
    final m = game.match!;
    final who = m.actor;
    m.seats[who].hasTangga = false;
    m.deck.add(KCard.n(m.seats[who].numbers.first));
    game.petik();
    expect(m.seats[who].state, SeatState.busted);
    game.update(0.3);
    game.update(0.3);
    expect(game.screen, KScreen.play);
  });

  testWithGame<KutipKelapaGame>('a quick extra tap does not skip the round summary', () => KutipKelapaGame(tips: false, rng: Random(7)), (game) async {
    game.startMatch();
    final m = game.match!;
    for (var i = 0; i < 5000 && game.screen != KScreen.summary; i++) {
      if (m.canStay && game.isFriend[m.actor]) game.turun();
      if (m.phase == KPhase.chooseTarget && game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
      if (m.forcedSeat != null && game.isFriend[m.forcedSeat!]) game.petik();
      game.update(0.1);
    }
    expect(game.screen, KScreen.summary);
    game.continueRound();
    expect(game.screen, KScreen.summary);
    game.update(0.6);
    game.continueRound();
    expect(game.screen, KScreen.play);
  });

  testWithGame<KutipKelapaGame>('computer moves are slow enough to follow', () => KutipKelapaGame(tips: false, rng: Random(8)), (game) async {
    game.startMatch();
    final m = game.match!;
    // Let the deal finish, then watch two computer moves.
    for (var i = 0; i < 400 && (m.phase != KPhase.turn || game.isFriend[m.actor]); i++) {
      if (m.canStay && game.isFriend[m.actor]) game.turun();
      if (m.phase == KPhase.chooseTarget && game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
      if (m.forcedSeat != null && game.isFriend[m.forcedSeat!]) game.petik();
      game.update(0.05);
    }
    expect(KutipKelapaGame.botPause, greaterThanOrEqualTo(1.3));
    expect(KutipKelapaGame.dealPause, greaterThanOrEqualTo(0.8));
    expect(KutipKelapaGame.friendPause, greaterThanOrEqualTo(0.5));
    String snap() => m.seats.map((s) => '${s.numbers.length}${s.bonuses.length}${s.state.index}').join() + m.phase.name;
    game.update(5); // let the current pause run out
    game.update(0.01); // a computer moves
    final after = snap();
    game.update(1.2);
    expect(snap(), after, reason: 'no second move within 1.2 s');
  });

  testWithGame<KutipKelapaGame>('every screen draws without errors', () => KutipKelapaGame(tips: false, rng: Random(9)), (game) async {
    final canvas = Canvas(PictureRecorder());
    game.render(canvas);
    game.changePlayers(3);
    game.toggleSeat(1);
    game.startMatch();
    for (var i = 0; i < 3000 && !game.isGameOver.value; i++) {
      game.render(canvas);
      final m = game.match!;
      if (game.screen == KScreen.pass) game.passReady();
      if (game.screen == KScreen.summary) game.continueRound();
      if (m.phase == KPhase.chooseTarget && game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.last);
      if (m.canStay && game.isFriend[m.actor] && m.seats[m.actor].numbers.length > 4) game.turun();
      game.petik();
      game.update(0.15);
    }
  });

  testWithGame<KutipKelapaGame>('round table: seats fit, never overlap, and whose turn sits at the bottom', () => KutipKelapaGame(tips: false, rng: Random(10)), (game) async {
    final screen = Rect.fromCenter(center: Offset.zero, width: 420, height: 760);
    for (var n = 2; n <= 6; n++) {
      final g = KutipKelapa(players: n, rng: Random(n));
      for (var focus = 0; focus < n; focus++) {
        final rects = [for (var i = 0; i < n; i++) KutipKelapaGame.panelFor(i, focus, n)];
        expect(rects[focus], KutipKelapaGame.handPanel);
        for (var i = 0; i < n; i++) {
          expect(screen.contains(rects[i].topLeft) && screen.contains(rects[i].bottomRight), isTrue, reason: 'n=$n seat $i');
          for (var j = i + 1; j < n; j++) {
            expect(rects[i].overlaps(rects[j]), isFalse, reason: 'n=$n focus=$focus seats $i,$j');
          }
          expect(rects[i].overlaps(KutipKelapaGame.petikButton), isFalse);
        }
        // The next player in turn order sits on the left.
        if (n > 2) expect(rects[(focus + 1) % n].center.dx, lessThan(0));
      }
      expect(g.players, n);
    }
  });

  testWithGame<KutipKelapaGame>('the bottom seat follows the turn, but stays put while dealing', () => KutipKelapaGame(tips: false, rng: Random(11)), (game) async {
    game.startMatch();
    final m = game.match!;
    expect(m.phase, KPhase.dealing);
    expect(game.focusSeat, (m.dealer + 1) % m.players);
    for (var i = 0; i < 400 && m.phase != KPhase.turn; i++) {
      if (m.phase == KPhase.chooseTarget && game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
      if (m.forcedSeat != null && game.isFriend[m.forcedSeat!]) game.petik();
      game.update(0.3);
    }
    expect(game.focusSeat, m.actor);
  });

  group('Kutip Kelapa extras', () {
    test('the target score can be 100, 200 or 300', () {
      final g = KutipKelapa(players: 3, target: 100, rng: Random(1));
      expect(g.target, 100);
      expect(KutipKelapa(players: 3, rng: Random(1)).target, 200);
      g.seats[0].total = 95;
      stack(g, [KCard.n(5), KCard.n(1), KCard.n(6)]);
      g.hit();
      g.hit();
      g.hit();
      g.stay();
      g.stay();
      g.stay();
      expect(g.phase, KPhase.gameOver);
      expect(g.winners, [0]);
    });
  });

  testWithGame<KutipKelapaGame>('setup picks the target score and the risk meter', () => KutipKelapaGame(tips: false, rng: Random(12)), (game) async {
    expect(game.targetScore, 200);
    expect(game.showRisk, isTrue);
    game.setTarget(100);
    expect(game.targetScore, 100);
    game.setTarget(150);
    expect(game.targetScore, 100);
    game.toggleRisk();
    expect(game.showRisk, isFalse);
    game.toggleRisk();
    game.setTarget(300);
    game.startMatch();
    expect(game.match!.target, 300);
    game.setTarget(100);
    expect(game.targetScore, 300, reason: 'no changes once the game has started');
  });

  testWithGame<KutipKelapaGame>('friends can name their seats and the names are kept', () {
    SharedPreferences.setMockInitialValues({});
    return KutipKelapaGame(tips: false, rng: Random(13));
  }, (game) async {
    expect(game.nameOf(0), 'Player 1');
    await game.setName(0, '  Ali  ');
    await game.setName(1, 'Siti Nurhaliza Binti');
    await game.setName(2, '   ');
    expect(game.nameOf(0), 'Ali');
    expect(game.nameOf(1), 'Siti Nurha');
    expect(game.nameOf(1).length, KutipKelapaGame.maxNameLength);
    expect(game.nameOf(2), 'Player 3');
    final again = KutipKelapaGame(tips: false, rng: Random(14));
    await again.loadNames();
    expect(again.nameOf(0), 'Ali');
    expect(again.nameOf(1), 'Siti Nurha');
  });

  testWithGame<KutipKelapaGame>('the risk meter shows the chance of falling on a friend\'s turn', () => KutipKelapaGame(tips: false, rng: Random(15)), (game) async {
    game.startMatch();
    toFriendTurn(game);
    final m = game.match!;
    final who = m.actor;
    m.seats[who].numbers
      ..clear()
      ..add(9);
    m.deck = [for (final v in [9, 9, 1, 2]) KCard.n(v)];
    expect(game.risk, closeTo(0.5, 1e-9));
    game.toggleRisk();
    expect(game.risk, isNull);
  });

  testWithGame<KutipKelapaGame>('seven different gets a big celebration; falling on six says so close', () => KutipKelapaGame(tips: false, rng: Random(16)), (game) async {
    game.startMatch();
    toFriendTurn(game);
    final m = game.match!;
    final who = m.actor;
    m.seats[who]
      ..numbers.clear()
      ..numbers.addAll([0, 1, 2, 3, 4, 5])
      ..hasTangga = false;
    m.deck.add(KCard.n(12));
    game.petik();
    game.update(0.01);
    Iterable<String> texts() => game.world.children.whereType<FloatingText>().map((t) => t.text);
    expect(texts(), contains(startsWith('Panjat Juara!')));
    expect(game.world.children.whereType<Confetti>(), isNotEmpty);
  });

  testWithGame<KutipKelapaGame>('falling with six different says so close, and a coconut drops', () => KutipKelapaGame(tips: false, rng: Random(17)), (game) async {
    game.startMatch();
    toFriendTurn(game);
    final m = game.match!;
    final who = m.actor;
    m.seats[who]
      ..numbers.clear()
      ..numbers.addAll([0, 1, 2, 3, 4, 5])
      ..hasTangga = false;
    m.deck.add(KCard.n(3));
    game.petik();
    game.update(0.01);
    final texts = game.world.children.whereType<FloatingText>().map((t) => t.text);
    expect(texts, contains('So close!'));
    expect(game.world.children.whereType<FallingCoconut>(), isNotEmpty);
  });

  group('Kutip Kelapa help text', () {
    test('every card explains itself', () {
      expect(cardHelp(KCard.n(7)), contains('7'));
      expect(cardHelp(KCard.n(7)), contains('fall'));
      expect(cardHelp(KCard.n(0)), contains('7 different'));
      expect(cardHelp(KCard.plus(4)), contains('+4'));
      expect(cardHelp(const KCard.times2()), contains('Doubles'));
      expect(cardHelp(const KCard.hujan()), contains('stop'));
      expect(cardHelp(const KCard.ribut()), contains('3 cards'));
      expect(cardHelp(const KCard.tangga()), contains('saves'));
    });

    test('every tip has a title and words', () {
      for (final t in TipKind.values) {
        expect(tipTitle(t), isNotEmpty);
        expect(tipBody(t).length, greaterThan(20));
      }
    });
  });

  testWithGame<KutipKelapaGame>('the last-move line says what happened', () => KutipKelapaGame(tips: false, rng: Random(20)), (game) async {
    game.changePlayers(-1);
    game.toggleSeat(1);
    game.startMatch();
    toFriendTurn(game);
    final m = game.match!;
    final who = m.actor;
    final score = m.seats[who].roundScore;
    game.turun();
    expect(game.lastMove, '${game.nameOf(who)} climbed down with $score');

    final other = 1 - who;
    for (var i = 0; i < 200 && (game.screen != KScreen.play || m.phase != KPhase.turn || m.actor != other); i++) {
      if (game.screen == KScreen.summary) game.continueRound();
      if (game.screen == KScreen.pass) game.passReady();
      game.update(0.6);
    }
    game.update(1.0); // the friend's pause runs out
    game.update(0.01); // then the pass check runs
    if (game.screen == KScreen.pass) {
      game.update(0.6);
      game.passReady();
    }
    m.deck.add(const KCard.hujan());
    m.seats[who].state = SeatState.active; // so there are two to choose from
    game.petik();
    expect(game.lastMove, '${game.nameOf(other)} drew Hujan');
    expect(m.phase, KPhase.chooseTarget);
    game.update(0.6);
    game.pickTarget(who);
    expect(game.lastMove, '${game.nameOf(other)} froze ${game.nameOf(who)} 🌧️');
  });

  testWithGame<KutipKelapaGame>('tapping a card shows what it does', () => KutipKelapaGame(tips: false, rng: Random(21)), (game) async {
    game.startMatch();
    toFriendTurn(game);
    final canvas = Canvas(PictureRecorder());
    game.render(canvas);
    expect(game.cardSpots, isNotEmpty);
    final spot = game.cardSpots.last;
    game.handleTap(spot.$1.center);
    expect(game.infoCard, spot.$2);
    game.update(KutipKelapaGame.infoTime + 0.1);
    expect(game.infoCard, isNull);
    game.handleTap(KutipKelapaGame.tableCenter);
    expect(game.infoPile, isTrue);
  });

  testWithGame<KutipKelapaGame>('rematch keeps the players and saves the best', () {
    SharedPreferences.setMockInitialValues({});
    return KutipKelapaGame(tips: false, rng: Random(22));
  }, (game) async {
    await game.setName(0, 'Ali');
    game.changePlayers(1);
    game.setTarget(100);
    game.startMatch();
    for (var i = 0; i < 200000 && !(game.screen == KScreen.summary && game.match!.phase == KPhase.gameOver); i++) {
      final m = game.match!;
      if (game.screen == KScreen.summary) {
        game.continueRound();
      } else if (m.phase == KPhase.chooseTarget) {
        if (game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
      } else if (m.canStay && game.isFriend[m.actor] && m.seats[m.actor].numbers.length >= 3) {
        game.turun();
      } else {
        game.petik();
      }
      game.update(0.3);
    }
    final m = game.match!;
    expect(m.phase, KPhase.gameOver);
    final friendTop = m.seats[0].total;
    game.update(1);
    game.rematch();
    expect(game.isGameOver.value, isFalse);
    expect(game.screen, KScreen.play);
    expect(game.match, isNot(same(m)));
    expect(game.match!.players, 4);
    expect(game.match!.target, 100);
    expect(game.match!.seats.every((s) => s.total == 0), isTrue);
    expect(game.nameOf(0), 'Ali');
    expect(game.score.value, 0);
    expect(game.best.value, greaterThanOrEqualTo(friendTop));
  });

  testWithGame<KutipKelapaGame>('tips show once, pause the game, and can be turned back on', () {
    SharedPreferences.setMockInitialValues({});
    return KutipKelapaGame(rng: Random(23));
  }, (game) async {
    expect(game.tipsOn, isTrue);
    game.startMatch();
    expect(game.tip, TipKind.start);
    final m = game.match!;
    for (var i = 0; i < 20; i++) {
      game.update(0.3);
    }
    expect(m.seats.every((s) => s.numbers.isEmpty && s.bonuses.isEmpty), isTrue, reason: 'paused while the tip shows');
    game.dismissTip();
    expect(game.tip, isNull);
    expect(game.seenTips, contains(TipKind.start));

    final again = KutipKelapaGame(rng: Random(24));
    await again.loadSettings();
    expect(again.seenTips, contains(TipKind.start));
    again.startMatch();
    expect(again.tip, isNot(TipKind.start));
    again.restart();
    again.toggleTips();
    expect(again.tipsOn, isFalse);
    again.toggleTips();
    expect(again.tipsOn, isTrue);
    expect(again.seenTips, isEmpty, reason: 'turning tips back on shows them all again');
  });

  testWithGame<KutipKelapaGame>('a special card shows its tip the first time', () {
    SharedPreferences.setMockInitialValues({});
    return KutipKelapaGame(rng: Random(25));
  }, (game) async {
    game.startMatch();
    game.update(1);
    game.dismissTip();
    final m = game.match!;
    m.deck.add(const KCard.ribut());
    for (var i = 0; i < 100 && game.tip == null; i++) {
      game.update(0.5);
    }
    expect(game.tip, TipKind.ribut);
  });

  test('every card and scene piece draws at any size', () {
    final canvas = Canvas(PictureRecorder());
    final cards = [for (var v = 0; v <= 12; v++) KCard.n(v), KCard.plus(10), const KCard.times2(), const KCard.hujan(), const KCard.ribut(), const KCard.tangga()];
    for (final w in [12.0, 20.0, 50.0, 110.0]) {
      final r = Rect.fromLTWH(0, 0, w, w * 1.4);
      for (final c in cards) {
        drawCardFace(canvas, r, c);
        drawCardFace(canvas, r, c, bust: true, shine: 0.5);
        drawMiniCard(canvas, r, c);
        drawMiniCard(canvas, r, c, bust: true);
      }
      drawCardBack(canvas, r);
    }
    const view = Rect.fromLTWH(-210, -380, 420, 760);
    drawNightBackdrop(canvas, view, 3.2);
    drawRoundTable(canvas, Offset.zero, const Size(250, 330));
    drawSeatPanel(canvas, const Rect.fromLTWH(0, 0, 100, 88), const Color(0xFFE53935), glow: true, time: 1);
    drawSeatPanel(canvas, const Rect.fromLTWH(0, 0, 100, 88), const Color(0xFFE53935), dim: true);
    drawAvatar(canvas, Offset.zero, 12, const Color(0xFF1E88E5), 'Ali');
    drawAvatar(canvas, Offset.zero, 12, const Color(0xFF1E88E5), '', robot: true);
    drawFancyButton(canvas, const Rect.fromLTWH(0, 0, 180, 64), 'Petik', const Color(0xFF43A047));
    drawFancyButton(canvas, const Rect.fromLTWH(0, 0, 180, 64), 'Turun', const Color(0xFF43A047), enabled: false);
    expect(cardLabel(KCard.plus(4)), '+4');
    expect(cardLabel(const KCard.times2()), '×2');
    expect(cardLabel(const KCard.hujan()), '');
  });

  group('Kampung Rules cards', () {
    /// A 3-player Kampung game dealt 5, 6, 7 (seats 1, 2, 0), then [more].
    KutipKelapa kampung567([List<KCard> more = const []]) {
      final g = KutipKelapa(players: 3, kampung: true, rng: Random(1));
      stack(g, [KCard.n(5), KCard.n(6), KCard.n(7), ...more]);
      g.hit();
      g.hit();
      g.hit();
      return g;
    }

    test('the Kampung deck adds two of each new card', () {
      final d = buildDeck(kampung: true);
      expect(d.length, 104);
      for (final k in [CardKind.monyet, CardKind.intai, CardKind.laju, CardKind.bakul, CardKind.tehTarik]) {
        expect(d.where((c) => c.kind == k).length, 2, reason: k.name);
        expect(buildDeck().where((c) => c.kind == k), isEmpty);
      }
      expect(KutipKelapa(players: 3, kampung: true, rng: Random(1)).deck.length, 104);
      expect(KutipKelapa(players: 3, rng: Random(1)).deck.length, 94);
    });

    test('Monyet steals the highest number you do not have', () {
      final g = kampung567([KCard.n(9), KCard.n(3), const KCard.monyet()]);
      g.hit(); // seat 1 takes 9 → [5, 9]
      g.hit(); // seat 2 takes 3 → [6, 3]
      expect(g.hit().outcome, DrawOutcome.action); // seat 0 draws Monyet
      expect(g.phase, KPhase.chooseTarget);
      expect(g.targetChoices, [1, 2]);
      g.chooseTarget(1);
      expect(g.seats[1].numbers, [5]);
      expect(g.seats[0].numbers, [7, 9]);
      expect(g.lastStolen, 9);
      expect(g.actor, 1);
    });

    test('Monyet cannot take a number the thief already has', () {
      final g = kampung567([KCard.n(7), const KCard.monyet()]);
      g.hit(); // seat 1 → [5, 7]
      g.stay(); // seat 2 stays
      g.hit(); // seat 0 (holds 7) draws Monyet: seat 1 can give 5 only
      expect(g.seats[0].numbers, [7, 5]);
      expect(g.seats[1].numbers, [7]);
    });

    test('Monyet with nobody to rob is discarded', () {
      final g = kampung567([const KCard.monyet()]);
      g.stay();
      g.stay();
      expect(g.hit().outcome, DrawOutcome.discarded);
      expect(g.discard, contains(const KCard.monyet()));
    });

    test('Bakul blocks the next attack aimed at you', () {
      final g = kampung567([const KCard.bakul(), const KCard.hujan()]);
      expect(g.hit().outcome, DrawOutcome.kept);
      expect(g.seats[1].hasBakul, isTrue);
      g.hit(); // seat 2 draws Hujan
      g.chooseTarget(1);
      expect(g.lastBlocked, isTrue);
      expect(g.seats[1].inRound, isTrue);
      expect(g.seats[1].hasBakul, isFalse);
      expect(g.discard, containsAll([const KCard.hujan(), const KCard.bakul()]));
    });

    test('a second Bakul is discarded', () {
      final g = kampung567([const KCard.bakul(), const KCard.bakul()]);
      g.hit();
      g.stay();
      g.stay();
      expect(g.hit().outcome, DrawOutcome.discarded);
      expect(g.seats[1].hasBakul, isTrue);
    });

    test('Intai shows the next 3 cards and puts them back in your order', () {
      final g = kampung567([const KCard.intai(), KCard.n(1), KCard.n(2), KCard.n(3)]);
      expect(g.hit().outcome, DrawOutcome.action);
      expect(g.phase, KPhase.peek);
      expect(g.chooser, 1);
      expect(g.peekCards, [KCard.n(1), KCard.n(2), KCard.n(3)]);
      g.arrangePeek([2, 0, 1]);
      expect(g.phase, KPhase.turn);
      expect(g.actor, 2);
      expect(g.hit().card, KCard.n(3));
      expect(g.hit().card, KCard.n(1));
    });

    test('Intai with a bad order is ignored', () {
      final g = kampung567([const KCard.intai(), KCard.n(1), KCard.n(2), KCard.n(3)]);
      g.hit();
      g.arrangePeek([0, 0, 1]);
      expect(g.phase, KPhase.peek);
    });

    test('Panjat Laju takes two more cards and pays +5 if you survive', () {
      final g = kampung567([const KCard.laju(), KCard.n(1), KCard.n(2)]);
      g.hit();
      expect(g.forcedSeat, 1);
      expect(g.forcedLeft, 2);
      g.hit();
      g.hit();
      expect(g.forcedSeat, isNull);
      expect(g.seats[1].extraPoints, 5);
      expect(g.seats[1].roundScore, 5 + 1 + 2 + 5);
      expect(g.actor, 2);
    });

    test('Panjat Laju pays nothing if you fall', () {
      final g = kampung567([const KCard.laju(), KCard.n(5)]);
      g.hit();
      expect(g.hit().outcome, DrawOutcome.bust);
      expect(g.seats[1].extraPoints, 0);
      expect(g.forcedSeat, isNull);
    });

    test('Teh Tarik throws away a number you choose, or you can skip', () {
      final g = kampung567([KCard.n(9), const KCard.tehTarik()]);
      g.hit(); // seat 1 → [5, 9]
      g.stay();
      g.stay();
      expect(g.hit().outcome, DrawOutcome.action);
      expect(g.phase, KPhase.chooseCard);
      expect(g.chooser, 1);
      expect(g.cardChoices, [5, 9]);
      g.throwAway(4);
      expect(g.phase, KPhase.chooseCard, reason: 'not one of the choices');
      g.throwAway(9);
      expect(g.seats[1].numbers, [5]);
      expect(g.discard, containsAll([KCard.n(9), const KCard.tehTarik()]));
      expect(g.phase, KPhase.turn);
    });

    test('Teh Tarik can be skipped', () {
      final g = kampung567([const KCard.tehTarik()]);
      g.hit();
      g.throwAway(null);
      expect(g.seats[1].numbers, [5]);
      expect(g.phase, KPhase.turn);
      expect(g.actor, 2);
    });

    test('new actions drawn during Ribut wait until the flips end', () {
      final g = kampung567([const KCard.ribut(), const KCard.tehTarik(), KCard.n(1), KCard.n(2)]);
      g.hit();
      g.chooseTarget(0);
      expect(g.hit().outcome, DrawOutcome.action);
      expect(g.phase, KPhase.turn);
      g.hit();
      g.hit();
      expect(g.phase, KPhase.chooseCard);
      expect(g.chooser, 0);
    });

    test('a full Kampung game with bots finishes', () {
      for (var seed = 0; seed < 5; seed++) {
        final g = KutipKelapa(players: 5, kampung: true, rng: Random(seed));
        final bots = [for (var i = 0; i < 5; i++) KelapaBot(BotStyle.values[i % 3], rng: Random(i))];
        var steps = 0;
        while (g.phase != KPhase.gameOver && steps++ < 30000) {
          switch (g.phase) {
            case KPhase.roundOver:
              g.nextRound();
            case KPhase.chooseTarget:
              g.chooseTarget(bots[g.chooser!].pickTarget(g, g.chooser!));
            case KPhase.peek:
              g.arrangePeek(bots[g.chooser!].arrangePeek(g, g.chooser!));
            case KPhase.chooseCard:
              g.throwAway(bots[g.chooser!].pickThrow(g, g.chooser!));
            default:
              if (g.mustHit || bots[g.actor].wantsHit(g, g.actor)) {
                g.hit();
              } else {
                g.stay();
              }
          }
          final onTable = g.seats.fold(0, (a, s) => a + s.numbers.length + s.bonuses.length + (s.hasTangga ? 1 : 0) + (s.hasBakul ? 1 : 0));
          if ((g.phase == KPhase.turn || g.phase == KPhase.dealing) && g.forcedSeat == null) {
            expect(g.deck.length + g.discard.length + onTable, 104, reason: 'seed $seed: no cards lost or made');
          }
        }
        expect(g.phase, KPhase.gameOver, reason: 'seed $seed');
      }
    });
  });

  testWithGame<KutipKelapaGame>('setup can switch on Kampung Rules', () => KutipKelapaGame(tips: false, rng: Random(30)), (game) async {
    expect(game.kampungRules, isFalse);
    game.setRules(kampung: true);
    expect(game.kampungRules, isTrue);
    game.startMatch();
    expect(game.match!.kampung, isTrue);
    expect(game.match!.deck.length, 104);
  });

  testWithGame<KutipKelapaGame>('a friend arranges the Intai cards by tapping them in order', () => KutipKelapaGame(tips: false, rng: Random(31)), (game) async {
    game.setRules(kampung: true);
    game.startMatch();
    toFriendTurn(game);
    final m = game.match!;
    final who = m.actor;
    m.deck.addAll([KCard.n(3), KCard.n(2), KCard.n(1), const KCard.intai()]);
    game.petik();
    expect(m.phase, KPhase.peek);
    expect(game.focusSeat, who);
    expect(game.lastMove, '${game.nameOf(who)} drew Intai');
    game.update(0.6);
    game.peekTap(2);
    game.peekTap(2); // tapping the same card twice counts once
    game.peekTap(0);
    expect(game.peekOrder, [2, 0]);
    game.peekTap(1);
    expect(m.phase, isNot(KPhase.peek));
    expect(m.deck.last, KCard.n(3));
    expect(game.lastMove, '${game.nameOf(who)} peeked and set the next cards 👀');
  });

  testWithGame<KutipKelapaGame>('a friend picks a coconut to throw away with Teh Tarik', () => KutipKelapaGame(tips: false, rng: Random(32)), (game) async {
    game.setRules(kampung: true);
    game.startMatch();
    toFriendTurn(game);
    final m = game.match!;
    final who = m.actor;
    m.seats[who].numbers
      ..clear()
      ..addAll([4, 9]);
    m.deck.add(const KCard.tehTarik());
    game.petik();
    expect(m.phase, KPhase.chooseCard);
    game.update(0.6);
    game.throwCard(9);
    expect(m.seats[who].numbers, [4]);
    expect(game.lastMove, '${game.nameOf(who)} threw away 9 🍵');
  });

  testWithGame<KutipKelapaGame>('two friends can finish a Kampung Rules game', () => KutipKelapaGame(tips: false, rng: Random(33)), (game) async {
    game.changePlayers(1);
    game.toggleSeat(1);
    game.setRules(kampung: true);
    game.setTarget(100);
    game.startMatch();
    var sawPeek = false, sawThrow = false;
    for (var i = 0; i < 200000 && !game.isGameOver.value; i++) {
      switch (game.screen) {
        case KScreen.pass:
          game.passReady();
        case KScreen.summary:
          game.continueRound();
        default:
          final m = game.match!;
          if (m.phase == KPhase.peek && game.isFriend[m.chooser!]) {
            sawPeek = true;
            game.keepPeekOrder();
          } else if (m.phase == KPhase.chooseCard && game.isFriend[m.chooser!]) {
            sawThrow = true;
            game.throwCard(null);
          } else if (m.phase == KPhase.chooseTarget) {
            if (game.isFriend[m.chooser!]) game.pickTarget(m.targetChoices.first);
          } else if (m.canStay && game.isFriend[m.actor] && m.seats[m.actor].numbers.length >= 3) {
            game.turun();
          } else {
            game.petik();
          }
      }
      game.update(0.2);
    }
    expect(game.isGameOver.value, isTrue);
    expect(sawPeek || sawThrow, isTrue, reason: 'a friend met a Kampung card');
  });
}
