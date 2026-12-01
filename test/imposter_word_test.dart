import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/imposter_word/imposter_words.dart';

void main() {
  group('Imposter Word pairs', () {
    test('every pack has 15 distinct pairs per language', () {
      for (final lang in WordLang.values) {
        for (final pack in Pack.values) {
          final pairs = wordPairs[lang]![pack]!;
          expect(pairs.length, 15, reason: '$lang $pack');
          for (final p in pairs) {
            expect(p.a.trim(), isNotEmpty);
            expect(p.b.trim(), isNotEmpty);
            expect(p.a.toLowerCase() == p.b.toLowerCase(), isFalse, reason: '${p.a}/${p.b}');
          }
          expect(pairs.map((p) => p.a.toLowerCase()).toSet().length, 15, reason: '$lang $pack');
        }
      }
    });

    test('the deck does not repeat until the packs run out', () {
      final deck = PairDeck(rng: Random(1));
      final seen = {for (var i = 0; i < 15; i++) deck.next(LangChoice.english, {Pack.food})};
      expect(seen.length, 15);
      expect(wordPairs[WordLang.english]![Pack.food], containsAll(seen));
      deck.next(LangChoice.english, {Pack.food});
    });

    test('mixed draws from both languages', () {
      final deck = PairDeck(rng: Random(2));
      final all = {...wordPairs[WordLang.english]![Pack.raya]!, ...wordPairs[WordLang.malay]![Pack.raya]!};
      final got = {for (var i = 0; i < all.length; i++) deck.next(LangChoice.mixed, {Pack.raya})};
      expect(got, all);
      expect(got, containsAll(wordPairs[WordLang.malay]![Pack.raya]!));
    });
  });
}
