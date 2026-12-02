import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/clue_cards/clue_cards_screen.dart';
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

    test('no card is hidden inside another card of the same language', () {
      List<String> tokens(String w) => w.toLowerCase().split(RegExp(r'[\s-]+'));
      bool inside(String a, String b) =>
          tokens(a).every((ta) => tokens(b).any((tb) => tb == ta || (ta.length >= 4 && tb.startsWith(ta))));
      for (final l in CardLang.values) {
        final words = {for (final c in ClueCategory.values) ...clueWords[l]![c]!};
        final clashes = [
          for (final a in words)
            for (final b in words)
              if (a != b && inside(a, b)) '$a / $b',
        ];
        expect(clashes, isEmpty, reason: '$l');
      }
    });

    test('the deck does not repeat until the category runs out, then reshuffles', () {
      final deck = ClueDeck(rng: Random(1));
      final all = clueWords[CardLang.english]![ClueCategory.animals]!;
      final seen = {
        for (var i = 0; i < all.length; i++) deck.next(LangPick.english, {ClueCategory.animals}).word,
      };
      expect(seen, all.toSet());
      expect(all, contains(deck.next(LangPick.english, {ClueCategory.animals}).word));
    });

    test('mixed draws from both languages without showing a shared word twice', () {
      final deck = ClueDeck(rng: Random(2));
      final all = {
        for (final l in CardLang.values)
          ...clueWords[l]![ClueCategory.food]!.map((w) => ClueCard(w, ClueCategory.food)),
      };
      final got = [
        for (var i = 0; i < all.length; i++) deck.next(LangPick.mixed, {ClueCategory.food}),
      ];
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

    test('a card put back can be drawn again before the reshuffle', () {
      final deck = ClueDeck(rng: Random(4));
      final all = clueWords[CardLang.english]![ClueCategory.animals]!;
      final drawn = [
        for (var i = 0; i < all.length - 1; i++) deck.next(LangPick.english, {ClueCategory.animals}),
      ];
      final last = all.toSet().difference({for (final c in drawn) c.word}).single;
      deck.putBack(drawn.last);
      final nextTwo = {
        for (var i = 0; i < 2; i++) deck.next(LangPick.english, {ClueCategory.animals}).word,
      };
      expect(nextTwo, {last, drawn.last.word});
    });
  });

  group('Clue Cards screen', () {
    Future<void> open(WidgetTester t) async {
      await t.pumpWidget(MaterialApp(home: ClueCardsScreen(rng: Random(5))));
      await t.pumpAndSettle();
    }

    String shownWord(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('clue-word'))).data!;

    Future<void> tapText(WidgetTester t, String text) async {
      await t.tap(find.text(text));
      await t.pumpAndSettle();
    }

    testWidgets('picking a category shows the hide screen, then the word', (t) async {
      await open(t);
      await tapText(t, 'Animals');
      expect(find.text('Clue-givers only!'), findsOneWidget);
      expect(find.byKey(const ValueKey('clue-word')), findsNothing);
      await tapText(t, 'Tap to show');
      expect(clueWords[CardLang.english]![ClueCategory.animals], contains(shownWord(t)));
    });

    testWidgets('Hide keeps the same word', (t) async {
      await open(t);
      await tapText(t, 'Animals');
      await tapText(t, 'Tap to show');
      final w = shownWord(t);
      await tapText(t, 'Hide');
      expect(find.text('Clue-givers only!'), findsOneWidget);
      expect(find.byKey(const ValueKey('clue-word')), findsNothing);
      await tapText(t, 'Tap to show');
      expect(shownWord(t), w);
    });

    testWidgets('Next card hides the new word until Tap to show', (t) async {
      await open(t);
      await tapText(t, 'Animals');
      await tapText(t, 'Tap to show');
      final w1 = shownWord(t);
      await tapText(t, 'Next card');
      expect(find.text('Clue-givers only!'), findsOneWidget);
      expect(find.byKey(const ValueKey('clue-word')), findsNothing);
      await tapText(t, 'Tap to show');
      expect(shownWord(t), isNot(w1));
    });

    Future<List<String>> revealAll(WidgetTester t, int count) async {
      await tapText(t, 'Animals');
      final words = <String>[];
      for (var i = 0; i < count; i++) {
        await tapText(t, 'Tap to show');
        words.add(shownWord(t));
        await tapText(t, 'Next card');
      }
      return words;
    }

    testWidgets('backing out before Tap to show does not use up the card', (t) async {
      await open(t);
      final n = clueWords[CardLang.english]![ClueCategory.animals]!.length;
      for (var i = 0; i < n - 1; i++) {
        await tapText(t, 'Animals');
        await t.tap(find.byTooltip('Back'));
        await t.pumpAndSettle();
      }
      final words = await revealAll(t, n);
      expect(words.toSet().length, n);
    });

    testWidgets('backing out after seeing the word still uses up the card', (t) async {
      await open(t);
      await tapText(t, 'Animals');
      await tapText(t, 'Tap to show');
      final seen = shownWord(t);
      await tapText(t, 'Hide');
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      final n = clueWords[CardLang.english]![ClueCategory.animals]!.length;
      expect(await revealAll(t, n - 1), isNot(contains(seen)));
    });

    testWidgets('Malay and back to another category draws from the new list', (t) async {
      await open(t);
      await tapText(t, 'Malay');
      await tapText(t, 'Food');
      await tapText(t, 'Tap to show');
      expect(clueWords[CardLang.malay]![ClueCategory.food], contains(shownWord(t)));
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      await tapText(t, 'Places');
      await tapText(t, 'Tap to show');
      expect(clueWords[CardLang.malay]![ClueCategory.places], contains(shownWord(t)));
    });

    for (final (name, size, scale) in [
      ('a phone turned sideways', const Size(760, 360), 1.0),
      ('a small landscape phone', const Size(640, 320), 1.0),
      ('large system text', const Size(320, 568), 2.0),
    ]) {
      testWidgets('the hide and card views fit $name', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await open(t);
        await t.scrollUntilVisible(find.text('Things at Home'), 100, scrollable: find.byType(Scrollable).first);
        await tapText(t, 'Things at Home');
        expect(t.takeException(), isNull);
        await t.ensureVisible(find.text('Tap to show'));
        await tapText(t, 'Tap to show');
        expect(t.takeException(), isNull);
        expect(find.byKey(const ValueKey('clue-word')), findsOneWidget);
        await t.ensureVisible(find.text('Next card'));
        await tapText(t, 'Next card');
        expect(t.takeException(), isNull);
        expect(find.text('Clue-givers only!'), findsOneWidget);
      });
    }

    testWidgets('every word fits a small phone', (t) async {
      t.view.physicalSize = const Size(360, 760);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await open(t);
      await tapText(t, 'Mixed');
      expect(t.takeException(), isNull);
      await tapText(t, 'All mixed');
      final all = {
        for (final l in CardLang.values)
          for (final c in ClueCategory.values) ...clueWords[l]![c]!.map((w) => ClueCard(w, c)),
      };
      final seen = <String>{};
      for (var i = 0; i < all.length; i++) {
        await tapText(t, 'Tap to show');
        expect(t.takeException(), isNull);
        seen.add(shownWord(t));
        await tapText(t, 'Next card');
      }
      expect(seen, containsAll(['Stesen Kereta Api', 'Pengawal Keselamatan', 'Pusat Membeli-belah']));
    });
  });
}
