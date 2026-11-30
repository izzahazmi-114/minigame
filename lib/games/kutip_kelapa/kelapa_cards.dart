enum CardKind { number, plus, times2, hujan, ribut, tangga, monyet, intai, laju, bakul, tehTarik }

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
  const KCard.monyet() : this(CardKind.monyet);
  const KCard.intai() : this(CardKind.intai);
  const KCard.laju() : this(CardKind.laju);
  const KCard.bakul() : this(CardKind.bakul);
  const KCard.tehTarik() : this(CardKind.tehTarik);

  /// The Kampung Rules cards.
  static const List<KCard> kampungCards = [KCard.monyet(), KCard.intai(), KCard.laju(), KCard.bakul(), KCard.tehTarik()];

  final CardKind kind;
  final int value;

  bool get isAction => kind != CardKind.number && kind != CardKind.plus && kind != CardKind.times2;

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

/// The 94-card deck, unshuffled. [kampung] adds two of each Kampung Rules
/// card (104 cards).
List<KCard> buildDeck({bool kampung = false}) => [
  const KCard.n(0),
  for (var v = 1; v <= 12; v++)
    for (var i = 0; i < v; i++) KCard.n(v),
  for (final v in [2, 4, 6, 8, 10]) KCard.plus(v),
  const KCard.times2(),
  for (var i = 0; i < 3; i++) ...[const KCard.hujan(), const KCard.ribut(), const KCard.tangga()],
  if (kampung)
    for (var i = 0; i < 2; i++) ...KCard.kampungCards,
];

enum SeatState { active, stayed, frozen, busted }

/// A player's place at the table: this round's cards and their running total.
class KSeat {
  final List<int> numbers = [];
  final List<KCard> bonuses = [];
  bool hasTangga = false;
  bool hasBakul = false;

  /// Points from Panjat Laju climbs survived this round.
  int extraPoints = 0;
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
    return sum + extraPoints;
  }

  void clearRound() {
    numbers.clear();
    bonuses.clear();
    hasTangga = false;
    hasBakul = false;
    extraPoints = 0;
    state = SeatState.active;
  }
}

/// What [card] does, in a sentence or two, for the tap-a-card help.
String cardHelp(KCard card) => switch (card.kind) {
  CardKind.number when card.value == 0 => 'Coconut 0. Worth nothing, but it counts toward 7 different numbers.',
  CardKind.number => 'Coconut ${card.value}. There are ${card.value} of these. Pick a second ${card.value} and you fall!',
  CardKind.plus => 'Bonus +${card.value}: adds ${card.value} to your round score. It does not count toward 7 different.',
  CardKind.times2 => 'Kelapa Emas ×2: Doubles your coconut total this round, before the + bonuses.',
  CardKind.hujan => 'Hujan: pick a player (even yourself). They bank their points now and stop for this round.',
  CardKind.ribut => 'Ribut: pick a player. They must take the next 3 cards in a row!',
  CardKind.tangga => 'Tangga: keep it. If you pick a number you already have, it saves you once.',
  CardKind.monyet => 'Monyet: pick a player. The monkey steals their highest number that you do not have yet.',
  CardKind.intai => 'Intai: peek at the next 3 cards and put them back in any order. The next players draw them!',
  CardKind.laju => 'Panjat Laju: take 2 more cards right now. Survive both and you get +5.',
  CardKind.bakul => 'Bakul: keep it. It blocks the next Monyet, Hujan or Ribut someone aims at you.',
  CardKind.tehTarik => 'Teh Tarik: throw away one of your coconuts to lower your risk, or skip.',
};
