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
    int? pick;
    switch (g.pendingAction?.kind) {
      case CardKind.hujan:
        if (choices.contains(chooser) && g.seats[chooser].roundScore >= 25) {
          pick = chooser;
        } else if (others.isNotEmpty) {
          pick = others.reduce((a, b) => g.seats[b].total > g.seats[a].total ? b : a);
        }
      case CardKind.ribut:
        if (others.isNotEmpty) {
          pick = others.reduce((a, b) => bustChance(g, b) > bustChance(g, a) ? b : a);
        }
      case CardKind.tangga:
        pick = choices.reduce((a, b) => g.seats[b].total < g.seats[a].total ? b : a);
      default:
        break;
    }
    return pick ?? choices.first;
  }
}
