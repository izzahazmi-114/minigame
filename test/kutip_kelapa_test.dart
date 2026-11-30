import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/kutip_kelapa/kelapa_cards.dart';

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
}
