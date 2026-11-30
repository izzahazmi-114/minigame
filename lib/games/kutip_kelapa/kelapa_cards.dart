enum CardKind { number, plus, times2, hujan, ribut, tangga }

/// One card. Numbers are coconuts; plus and ×2 are bonus cards; Hujan, Ribut
/// and Tangga are the action cards.
class KCard {
  const KCard(this.kind, [this.value = 0]);
  const KCard.n(int v) : this(CardKind.number, v);
  const KCard.plus(int v) : this(CardKind.plus, v);
  const KCard.times2() : this(CardKind.times2);
  const KCard.hujan() : this(CardKind.hujan);
  const KCard.ribut() : this(CardKind.ribut);
  const KCard.tangga() : this(CardKind.tangga);

  final CardKind kind;
  final int value;

  bool get isAction => kind == CardKind.hujan || kind == CardKind.ribut || kind == CardKind.tangga;

  @override
  bool operator ==(Object other) => other is KCard && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);

  @override
  String toString() => switch (kind) {
    CardKind.number => '$value',
    CardKind.plus => '+$value',
    CardKind.times2 => 'x2',
    _ => kind.name,
  };
}

/// The 94-card deck, unshuffled.
List<KCard> buildDeck() => [
  const KCard.n(0),
  for (var v = 1; v <= 12; v++)
    for (var i = 0; i < v; i++) KCard.n(v),
  for (final v in [2, 4, 6, 8, 10]) KCard.plus(v),
  const KCard.times2(),
  for (var i = 0; i < 3; i++) ...[const KCard.hujan(), const KCard.ribut(), const KCard.tangga()],
];

enum SeatState { active, stayed, frozen, busted }

/// A player's place at the table: this round's cards and their running total.
class KSeat {
  final List<int> numbers = [];
  final List<KCard> bonuses = [];
  bool hasTangga = false;
  SeatState state = SeatState.active;
  int total = 0;

  static const int sevenBonus = 15;

  bool get sevenUnique => numbers.toSet().length >= 7;
  bool get inRound => state == SeatState.active;

  int get roundScore {
    if (state == SeatState.busted) return 0;
    var sum = numbers.fold(0, (a, b) => a + b);
    if (bonuses.any((c) => c.kind == CardKind.times2)) sum *= 2;
    for (final c in bonuses) {
      if (c.kind == CardKind.plus) sum += c.value;
    }
    if (sevenUnique) sum += sevenBonus;
    return sum;
  }

  void clearRound() {
    numbers.clear();
    bonuses.clear();
    hasTangga = false;
    state = SeatState.active;
  }
}
