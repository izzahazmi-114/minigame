import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_style.dart';
import 'package:minigame/games/werewolf/werewolf_suggestions.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Suggestion bands', () {
    test('sizes with the same roles share a block', () {
      expect([for (final b in suggestionBands(WTheme.werewolf)) b.label],
          ['5', '6', '7', '8', '9', '10', '11', '12', '13–16', '17–20']);
      expect([for (final b in suggestionBands(WTheme.mafia)) b.label],
          ['5', '6', '7', '8', '9', '10–12', '13–16', '17–20']);
    });

    test("a block's cards: wolf team, other roles, villagers; new roles marked", () {
      final nine = suggestionBands(WTheme.werewolf).firstWhere((b) => b.label == '9');
      expect([for (final c in nine.cards) (c.role, c.count, c.isNew)], [
        (Role.werewolf, '×2', false),
        (Role.seer, '×1', false),
        (Role.doctor, '×1', false),
        (Role.hunter, '×1', false),
        (Role.mayor, '×1', true),
        (Role.cursed, '×1', false),
        (Role.villager, '×2', false),
      ]);
      final big = suggestionBands(WTheme.werewolf).firstWhere((b) => b.label == '13–16');
      expect(big.cards.first.role, Role.whiteWerewolf);
      expect(big.cards[1], isA<SuggestionCard>().having((c) => c.count, 'count', '×3'));
      expect(big.cards.last.count, '×2–5');
      expect(big.contains(14), isTrue);
      expect(big.contains(17), isFalse);
      expect(suggestionBands(WTheme.werewolf).first.cards.any((c) => c.isNew), isFalse);
    });

    test('Mafia blocks show the Godfather and Silencer', () {
      final ten = suggestionBands(WTheme.mafia).firstWhere((b) => b.label == '10–12');
      expect(ten.cards.take(3).map((c) => c.role), [Role.godfather, Role.silencer, Role.werewolf]);
      expect(ten.cards.firstWhere((c) => c.role == Role.silencer).isNew, isTrue);
    });
  });

  group('Suggested roles page', () {
    final pageList = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

    Future<void> openFromSetup(WidgetTester t, int players, {WTheme theme = WTheme.werewolf}) async {
      SharedPreferences.setMockInitialValues({theme.namesKey: [for (var i = 0; i < players; i++) 'P$i']});
      await t.pumpWidget(MaterialApp(home: WerewolfScreen(theme: theme)));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const Key('ww_suggestions_setup')));
      await t.pumpAndSettle();
    }

    testWidgets('opens from setup at your group, with card pictures', (t) async {
      await openFromSetup(t, 9);
      expect(find.text('🃏 Suggested roles'), findsOneWidget);
      expect(find.byKey(const Key('ww_band_here_9')), findsOneWidget);
      final card = find.byKey(const Key('ww_card_9_mayor'));
      expect(card, findsOneWidget);
      expect(find.descendant(of: card, matching: find.byType(Image)), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('NEW')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('ww_card_9_werewolf')), matching: find.text('×2')), findsOneWidget);
    });

    testWidgets('the moon stays in the app bar, clear of the intro line', (t) async {
      await openFromSetup(t, 5);
      // The moon is drawn in the sky's top corner: the sky must start
      // behind the app bar, and the text below it.
      final bar = t.getRect(find.byType(AppBar));
      expect(t.getRect(find.byType(WSky)).top, bar.top);
      final intro = t.getRect(find.textContaining('A good mix of roles'));
      expect(intro.top, greaterThanOrEqualTo(bar.bottom));
    });

    testWidgets('the suggestion line opens it too, in Mafia', (t) async {
      SharedPreferences.setMockInitialValues({WTheme.mafia.namesKey: [for (var i = 0; i < 11; i++) 'P$i']});
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const Key('ww_suggestion')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ww_band_here_10')), findsOneWidget);
      expect(find.byKey(const Key('ww_card_10_godfather')), findsOneWidget);
    });

    testWidgets('fits a small phone, cards filling the width', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await openFromSetup(t, 5);
      expect(t.takeException(), isNull);
      final w = t.getSize(find.byKey(const Key('ww_card_5_seer'))).width;
      expect(w, greaterThan(60), reason: 'cards are big, not thumbnails');
      for (var i = 0; i < 30 && find.byKey(const Key('ww_card_17_villager')).evaluate().isEmpty; i++) {
        await t.drag(pageList, const Offset(0, -400));
        await t.pump();
      }
      expect(find.byKey(const Key('ww_card_17_villager')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
