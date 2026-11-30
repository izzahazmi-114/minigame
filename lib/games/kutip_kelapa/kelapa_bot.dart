import 'dart:math';

import 'kelapa_cards.dart';
import 'kelapa_logic.dart';

enum BotStyle { careful, greedy, crazy }

/// The chance that [seat]'s next card is a number it already holds, judged
/// from the draw pile. 0 when the pile is empty.
double bustChance(KutipKelapa g, int seat) {
  if (g.deck.isEmpty) return 0;
  final held = g.seats[seat].numbers.toSet();
  final bad = g.deck.where((c) => c.kind == CardKind.number && held.contains(c.value)).length;
  return bad / g.deck.length;
}

/// A computer player.
class KelapaBot {
  KelapaBot(this.style, {Random? rng}) : _rng = rng ?? Random();

  final BotStyle style;
  final Random _rng;

  /// True to take a card, false to climb down.
  bool wantsHit(KutipKelapa g, int seat) {
    final s = g.seats[seat];
    final risk = bustChance(g, seat);
    final unique = s.numbers.toSet().length;
    final score = s.roundScore;
    if (s.hasTangga && !(unique >= 6 && risk > 0.5)) return true;
    switch (style) {
      case BotStyle.careful:
        return risk <= 0.25 && score < 20;
      case BotStyle.greedy:
        if (unique == 6) return true;
        return risk <= 0.40 && score < 30;
      case BotStyle.crazy:
        final hit = risk <= 0.55;
        return _rng.nextDouble() < 0.15 ? !hit : hit;
    }
  }

  /// Picks the target for the action card [chooser] is holding.
  int pickTarget(KutipKelapa g, int chooser) {
    final choices = g.targetChoices;
    if (choices.isEmpty) return chooser;
    final others = choices.where((i) => i != chooser).toList();
    // Attacks avoid players holding a Bakul when there's someone else.
    final open = others.where((i) => !g.seats[i].hasBakul).toList();
    final targets = open.isNotEmpty ? open : others;
    int? pick;
    switch (g.pendingAction?.kind) {
      case CardKind.hujan:
        if (choices.contains(chooser) && g.seats[chooser].roundScore >= 25) {
          pick = chooser;
        } else if (targets.isNotEmpty) {
          pick = targets.reduce((a, b) => g.seats[b].total > g.seats[a].total ? b : a);
        }
      case CardKind.ribut:
        if (targets.isNotEmpty) {
          pick = targets.reduce((a, b) => bustChance(g, b) > bustChance(g, a) ? b : a);
        }
      case CardKind.monyet:
        final mine = g.seats[chooser].numbers.toSet();
        int loot(int i) => g.seats[i].numbers.where((v) => !mine.contains(v)).fold(0, max);
        if (targets.isNotEmpty) pick = targets.reduce((a, b) => loot(b) > loot(a) ? b : a);
      case CardKind.tangga:
        pick = choices.reduce((a, b) => g.seats[b].total < g.seats[a].total ? b : a);
      default:
        break;
    }
    return pick ?? choices.first;
  }

  /// Intai: the order to put the peeked cards back. Sets a trap for the next
  /// player (their duplicates first), or when alone, saves the good cards
  /// for itself.
  List<int> arrangePeek(KutipKelapa g, int seat) {
    final cards = g.peekCards;
    final order = [for (var i = 0; i < cards.length; i++) i];
    int? next;
    for (var k = 1; k < g.players; k++) {
      final s = (seat + k) % g.players;
      if (g.seats[s].inRound) {
        next = s;
        break;
      }
    }
    bool hurts(KCard c, int who) => c.kind == CardKind.number && g.seats[who].numbers.contains(c.value);
    final victim = next;
    if (victim != null) {
      order.sort((a, b) => (hurts(cards[b], victim) ? 1 : 0) - (hurts(cards[a], victim) ? 1 : 0));
    } else {
      order.sort((a, b) => (hurts(cards[a], seat) ? 1 : 0) - (hurts(cards[b], seat) ? 1 : 0));
    }
    return order;
  }

  /// Teh Tarik: which coconut to throw away, or null to keep them all.
  /// Throws the one most likely to come up again when the risk is high.
  int? pickThrow(KutipKelapa g, int seat) {
    if (g.cardChoices.isEmpty || bustChance(g, seat) < 0.25) return null;
    int copies(int v) => g.deck.where((c) => c.kind == CardKind.number && c.value == v).length;
    return g.cardChoices.reduce((a, b) => copies(b) > copies(a) || (copies(b) == copies(a) && b > a) ? b : a);
  }
}
