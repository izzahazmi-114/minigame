import 'kelapa_cards.dart';
import 'kelapa_logic.dart';

/// The tutorial tips, each shown the first time it comes up.
enum TipKind { start, bonus, times2, hujan, ribut, tangga, bust, seven, monyet, intai, laju, bakul, tehTarik }

String tipTitle(TipKind t) => switch (t) {
  TipKind.start => '🥥 How to play',
  TipKind.bonus => '🍈 Bonus card',
  TipKind.times2 => '✨ Kelapa Emas ×2',
  TipKind.hujan => '🌧️ Hujan',
  TipKind.ribut => '⛈️ Ribut',
  TipKind.tangga => '🪜 Tangga',
  TipKind.bust => '😱 Jatuh!',
  TipKind.seven => '🎉 Panjat Juara!',
  TipKind.monyet => '🐒 Monyet',
  TipKind.intai => '👀 Intai',
  TipKind.laju => '🌴 Panjat Laju',
  TipKind.bakul => '🧺 Bakul',
  TipKind.tehTarik => '🍵 Teh Tarik',
};

String tipBody(TipKind t) => switch (t) {
  TipKind.start =>
    'Petik takes a coconut. Turun banks your points for the round. Pick the same number twice and you fall: 0 this round. Collect 7 different numbers for +15!',
  TipKind.bonus => 'Bonus cards add +2 to +10 to your round score. They do not count toward 7 different numbers.',
  TipKind.times2 => 'Doubles your coconut total this round. The + bonuses are added after the doubling.',
  TipKind.hujan => 'Whoever draws it picks a player, even themselves. That player banks their points now and stops for this round.',
  TipKind.ribut => 'Whoever draws it picks a player, who must take the next 3 cards in a row. Scary!',
  TipKind.tangga => 'Keep it in front of you. If you pick a number you already have, the Tangga saves you once.',
  TipKind.bust => 'Same number twice: that player falls and scores 0 this round. Keep an eye on the risk meter!',
  TipKind.seven => '7 different numbers: +15 bonus, and the round ends for everyone at once.',
  TipKind.monyet => 'Pick a player still in. The monkey steals their highest coconut that you do not have yet.',
  TipKind.intai => 'Peek at the next 3 cards and put them back in any order. The next players draw them, so you can set a trap!',
  TipKind.laju => 'You must take 2 more cards right now. Survive both and you get +5 points.',
  TipKind.bakul => 'Keep it in front of you. It blocks the next Monyet, Hujan or Ribut that another player aims at you.',
  TipKind.tehTarik => 'Throw away one of your coconuts to make falling less likely, or skip if you want to keep them all.',
};

/// The tip a draw should show the first time, if any.
TipKind? tipFor(KDraw d) {
  if (d.outcome == DrawOutcome.bust) return TipKind.bust;
  if (d.outcome == DrawOutcome.seven) return TipKind.seven;
  return switch (d.card.kind) {
    CardKind.plus => TipKind.bonus,
    CardKind.times2 => TipKind.times2,
    CardKind.hujan => TipKind.hujan,
    CardKind.ribut => TipKind.ribut,
    CardKind.tangga => TipKind.tangga,
    CardKind.monyet => TipKind.monyet,
    CardKind.intai => TipKind.intai,
    CardKind.laju => TipKind.laju,
    CardKind.bakul => TipKind.bakul,
    CardKind.tehTarik => TipKind.tehTarik,
    CardKind.number => null,
  };
}
