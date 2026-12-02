import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/clue_cards/clue_words.dart';

void main() {
  group('Clue Cards deck', () {
    test('every category has at least 30 distinct words per language', () {
      for (final l in CardLang.values) {
        for (final c in ClueCategory.values) {
          final words = clueWords[l]![c]!;
          expect(words.toSet().length, words.length, reason: '$l $c has a repeat');
          expect(words.length, greaterThanOrEqualTo(30), reason: '$l $c');
        }
      }
    });

    test('the deck does not repeat until the category runs out, then reshuffles', () {
      final deck = ClueDeck(rng: Random(1));
      final all = clueWords[CardLang.english]![ClueCategory.animals]!;
      final seen = {for (var i = 0; i < all.length; i++) deck.next(LangPick.english, {ClueCategory.animals}).word};
      expect(seen, all.toSet());
      expect(all, contains(deck.next(LangPick.english, {ClueCategory.animals}).word));
    });

    test('mixed draws from both languages without showing a shared word twice', () {
      final deck = ClueDeck(rng: Random(2));
      final all = {
        for (final l in CardLang.values) ...clueWords[l]![ClueCategory.food]!.map((w) => ClueCard(w, ClueCategory.food)),
      };
      final got = [for (var i = 0; i < all.length; i++) deck.next(LangPick.mixed, {ClueCategory.food})];
      expect(got.toSet(), all);
      expect(got.length, got.toSet().length);
    });

    test('all mixed cards carry their own category', () {
      final deck = ClueDeck(rng: Random(3));
      final cats = <ClueCategory>{};
      for (var i = 0; i < 200; i++) {
        final card = deck.next(LangPick.english, ClueCategory.values.toSet());
        expect(clueWords[CardLang.english]![card.category], contains(card.word));
        cats.add(card.category);
      }
      expect(cats, ClueCategory.values.toSet());
    });
  });
}
