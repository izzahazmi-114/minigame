import 'dart:math';

// The rules of Big Two (Cap Sa), with no drawing code.
//
// Ranks from low to high: 3 4 5 6 7 8 9 10 J Q K A 2. Suits from low to
// high: ♦ ♣ ♥ ♠. A card's value is rank * 4 + suit, so 3♦ is 0 and 2♠ is 51.
// Play singles, pairs, triples or five-card hands, each beating the last of
// the same size. When everyone else passes, the last player leads anew.
// First to empty their hand wins the round.

const List<String> rankNames = ['3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K', 'A', '2'];
const List<String> suitSymbols = ['♦', '♣', '♥', '♠'];

int rankOf(int card) => card ~/ 4;
int suitOf(int card) => card % 4;
String cardName(int card) => '${rankNames[rankOf(card)]}${suitSymbols[suitOf(card)]}';

enum ComboKind { single, pair, triple, straight, flush, fullHouse, fourKind, straightFlush }

class Combo {
  Combo(this.kind, List<int> cards, this.key) : cards = (List.of(cards)..sort());

  final ComboKind kind;
  final List<int> cards;

  /// What it's compared by, within its kind.
  final int key;

  int get size => cards.length;
  bool get isFive => size == 5;

  /// True if this can be played on top of [other].
  bool beats(Combo other) {
    if (size != other.size) return false;
    if (isFive && kind != other.kind) return kind.index > other.kind.index;
    return key > other.key;
  }

  String get label {
    final top = cards.last;
    return switch (kind) {
      ComboKind.single => cardName(top),
      ComboKind.pair => 'pair of ${rankNames[rankOf(top)]}s',
      ComboKind.triple => 'three ${rankNames[rankOf(top)]}s',
      ComboKind.straight => 'straight to ${cardName(cards.reduce(max))}',
      ComboKind.flush => '${suitSymbols[suitOf(top)]} flush',
      ComboKind.fullHouse => 'full house, ${rankNames[key]}s',
      ComboKind.fourKind => 'four ${rankNames[key]}s',
      ComboKind.straightFlush => 'straight flush!',
    };
  }

  /// Reads [cards] as a combo, or null if they don't make one.
  static Combo? of(List<int> cards) {
    final c = List.of(cards)..sort();
    final ranks = c.map(rankOf).toList();
    switch (c.length) {
      case 1:
        return Combo(ComboKind.single, c, c[0]);
      case 2:
        return ranks[0] == ranks[1] ? Combo(ComboKind.pair, c, c[1]) : null;
      case 3:
        return ranks.toSet().length == 1 ? Combo(ComboKind.triple, c, ranks[0]) : null;
      case 5:
        final counts = <int, int>{};
        for (final r in ranks) {
          counts[r] = (counts[r] ?? 0) + 1;
        }
        final flush = c.map(suitOf).toSet().length == 1;
        // Straights run 3–7 up to 10–A; a 2 can't be in one.
        final straight = counts.length == 5 && ranks.last - ranks.first == 4 && !ranks.contains(12);
        if (straight && flush) return Combo(ComboKind.straightFlush, c, c.last);
        final four = counts.entries.where((e) => e.value == 4);
        if (four.isNotEmpty) return Combo(ComboKind.fourKind, c, four.first.key);
        final three = counts.entries.where((e) => e.value == 3);
        if (three.isNotEmpty && counts.length == 2) return Combo(ComboKind.fullHouse, c, three.first.key);
        if (flush) return Combo(ComboKind.flush, c, c.last);
        if (straight) return Combo(ComboKind.straight, c, c.last);
        return null;
      default:
        return null;
    }
  }
}

/// Every combo that can be made from [hand].
List<Combo> allCombos(List<int> hand) {
  final h = List.of(hand)..sort();
  final out = <Combo>[];
  for (final c in h) {
    out.add(Combo(ComboKind.single, [c], c));
  }
  for (var i = 0; i < h.length; i++) {
    for (var j = i + 1; j < h.length; j++) {
      final p = Combo.of([h[i], h[j]]);
      if (p != null) out.add(p);
      for (var k = j + 1; k < h.length; k++) {
        final t = Combo.of([h[i], h[j], h[k]]);
        if (t != null) out.add(t);
      }
    }
  }
  final n = h.length;
  for (var a = 0; a < n; a++) {
    for (var b = a + 1; b < n; b++) {
      for (var c = b + 1; c < n; c++) {
        for (var d = c + 1; d < n; d++) {
          for (var e = d + 1; e < n; e++) {
            final f = Combo.of([h[a], h[b], h[c], h[d], h[e]]);
            if (f != null) out.add(f);
          }
        }
      }
    }
  }
  return out;
}

class BigTwo {
  BigTwo({Random? rng, this.names = const ['You', 'Ali', 'Mei', 'Siva']}) : _rng = rng ?? Random();

  static const int players = 4;
  final Random _rng;
  final List<String> names;

  List<List<int>> hands = List.generate(players, (_) => <int>[]);
  int current = 0;

  /// The combo to beat, or null when the current player leads.
  Combo? table;
  int? tableBy;
  int passes = 0;

  /// The very first play of the round must include 3♦.
  bool mustPlayLowest = true;
  int? winner;
  int round = 0;

  /// Points each player has won over the match.
  final List<int> totals = List.filled(players, 0);

  /// Penalty points per player from the last round.
  List<int> lastPenalty = List.filled(players, 0);

  /// Deals a new round. The previous winner leads; the first round starts
  /// with whoever holds 3♦.
  void deal() {
    final deck = List.generate(52, (i) => i)..shuffle(_rng);
    for (var p = 0; p < players; p++) {
      hands[p] = deck.sublist(p * 13, p * 13 + 13)..sort();
    }
    final prev = winner;
    round++;
    winner = null;
    table = null;
    tableBy = null;
    passes = 0;
    if (prev == null) {
      current = hands.indexWhere((h) => h.contains(0));
      mustPlayLowest = true;
    } else {
      current = prev;
      mustPlayLowest = false;
    }
  }

  /// Why [cards] can't be played now, or null if they can.
  String? problem(int p, List<int> cards) {
    if (winner != null) return 'The round is over';
    if (p != current) return 'Not your turn';
    if (cards.isEmpty) return 'Pick some cards';
    if (!cards.every(hands[p].contains)) return 'You don’t have those cards';
    final c = Combo.of(cards);
    if (c == null) return 'That isn’t a valid hand';
    if (mustPlayLowest && !cards.contains(0)) return 'The first play must include 3♦';
    final t = table;
    if (t != null) {
      if (c.size != t.size) return 'Play ${t.size} card${t.size == 1 ? '' : 's'} to match';
      if (!c.beats(t)) return 'Not high enough to beat ${t.label}';
    }
    return null;
  }

  bool canPass(int p) => p == current && table != null && winner == null;

  Combo play(int p, List<int> cards) {
    final err = problem(p, cards);
    if (err != null) throw StateError(err);
    final c = Combo.of(cards)!;
    hands[p].removeWhere(cards.contains);
    table = c;
    tableBy = p;
    passes = 0;
    mustPlayLowest = false;
    if (hands[p].isEmpty) {
      _finishRound(p);
    } else {
      current = (p + 1) % players;
    }
    return c;
  }

  void pass(int p) {
    if (!canPass(p)) throw StateError('Can’t pass now');
    passes++;
    current = (p + 1) % players;
    if (passes >= players - 1) {
      // Everyone passed: the last player to play leads.
      current = tableBy!;
      table = null;
      passes = 0;
    }
  }

  /// Penalty for having [n] cards left: doubled from 10, tripled for 13.
  static int penaltyFor(int n) => n == 13 ? n * 3 : (n >= 10 ? n * 2 : n);

  void _finishRound(int w) {
    winner = w;
    lastPenalty = [for (var p = 0; p < players; p++) p == w ? 0 : penaltyFor(hands[p].length)];
    totals[w] += lastPenalty.fold(0, (a, b) => a + b);
  }
}

/// The computer players.
class BigTwoAi {
  BigTwoAi({Random? rng}) : _rng = rng ?? Random();
  final Random _rng;

  /// How much a combo "costs" to give up: high cards and 2s are precious.
  static double _cost(Combo c) => c.cards.fold(0.0, (a, card) => a + rankOf(card) * 1.0 + (rankOf(card) == 12 ? 6 : 0));

  /// Cards [c] would break out of pairs or triples in [hand].
  static int _breaks(Combo c, List<int> hand) {
    if (c.size != 1) return 0;
    final r = rankOf(c.cards.first);
    return hand.where((x) => rankOf(x) == r).length - 1;
  }

  /// The cards to play, or null to pass.
  List<int>? choose(BigTwo g, int p) {
    final hand = g.hands[p];
    var options = allCombos(hand);
    if (g.mustPlayLowest) options = options.where((c) => c.cards.contains(0)).toList();
    final t = g.table;
    final next = (p + 1) % BigTwo.players;
    final danger = g.hands.asMap().entries.any((e) => e.key != p && e.value.length <= 2);

    if (t == null) {
      // Leading: get rid of as many low cards as possible.
      if (options.isEmpty) return null;
      // If the next player is about to go out on a single, don't lead one.
      final nextShort = g.hands[next].length == 1;
      options.sort((a, b) {
        if (a.size != b.size) {
          if (nextShort && (a.size == 1 || b.size == 1)) return a.size == 1 ? 1 : -1;
          return b.size.compareTo(a.size);
        }
        return _cost(a).compareTo(_cost(b));
      });
      // Prefer bigger hands, but not if they waste a 2 early.
      for (final c in options) {
        if (c.cards.any((x) => rankOf(x) == 12) && hand.length > 4 && options.length > 1) continue;
        if (nextShort && c.size == 1) return [options.where((o) => o.size == 1).map((o) => o.cards.first).reduce(max)];
        return c.cards;
      }
      return options.first.cards;
    }

    final beating = options.where((c) => c.beats(t)).toList();
    if (beating.isEmpty) return null;
    // Block a player about to win with a single.
    if (t.size == 1 && g.hands[next].length == 1) {
      beating.sort((a, b) => b.key.compareTo(a.key));
      return beating.first.cards;
    }
    beating.sort((a, b) {
      final br = _breaks(a, hand).compareTo(_breaks(b, hand));
      if (br != 0) return br;
      return _cost(a).compareTo(_cost(b));
    });
    final best = beating.first;
    // Hold on to 2s unless it matters, and sometimes pass to save strength.
    final usesTwo = best.cards.any((x) => rankOf(x) == 12);
    if (usesTwo && !danger && hand.length > 5 && _rng.nextDouble() < 0.7) return null;
    if (_breaks(best, hand) > 0 && !danger && hand.length > 6 && _rng.nextDouble() < 0.4) return null;
    return best.cards;
  }
}
