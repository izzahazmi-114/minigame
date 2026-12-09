import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_rules.dart';
import 'package:minigame/games/werewolf/werewolf_save.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_style.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';

void main() {
  Future<void> pumpRules(WidgetTester t, WTheme theme) async {
    // A fresh page each time, scrolled to the top.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(home: WThemeScope(theme: theme, child: const RulesScreen())));
    await t.pump();
  }

  Finder scrollable() => find.byType(Scrollable).first;

  /// Every text on the page, scrolling from top to bottom.
  Future<Set<String>> allTexts(WidgetTester t) async {
    final seen = <String>{};
    void collect() {
      for (final w in t.widgetList<Text>(find.byType(Text))) {
        final d = w.data ?? w.textSpan?.toPlainText();
        if (d != null) seen.add(d);
      }
    }

    collect();
    for (var i = 0; i < 60; i++) {
      await t.drag(scrollable(), const Offset(0, -300));
      await t.pump();
      collect();
    }
    return seen;
  }

  group('Rules page', () {
    testWidgets('lists every Werewolf role and no other', (t) async {
      await pumpRules(t, WTheme.werewolf);
      expect(find.text('❔ Werewolf rules'), findsOneWidget);
      final texts = await allTexts(t);
      for (final r in [
        Role.villager,
        Role.seer,
        Role.doctor,
        Role.hunter,
        Role.mayor,
        Role.werewolf,
        Role.whiteWerewolf,
        Role.tanner,
        Role.serialKiller,
      ]) {
        expect(texts, contains(WTheme.werewolf.roleTitle(r)), reason: '$r');
      }
      for (final other in ['Godfather', 'Detective', 'Civilian']) {
        expect(texts, isNot(contains(other)));
      }
      expect(texts, contains('Not every role is in every game. The narrator chooses which roles to use.'));
    });

    testWidgets('lists every Mafia role in Mafia words', (t) async {
      await pumpRules(t, WTheme.mafia);
      expect(find.text('❔ Mafia rules'), findsOneWidget);
      final texts = await allTexts(t);
      for (final r in [
        Role.villager,
        Role.seer,
        Role.doctor,
        Role.vigilante,
        Role.bodyguard,
        Role.werewolf,
        Role.godfather,
        Role.silencer,
      ]) {
        expect(texts, contains(WTheme.mafia.roleTitle(r)), reason: '$r');
      }
      for (final text in texts) {
        for (final word in ['wolf', 'Wolf', 'village', 'Village', 'Seer', 'narrator']) {
          expect(text.contains(word), isFalse, reason: '"$word" in "$text"');
        }
      }
      expect(texts, contains('Not every role is in every game. The host chooses which roles to use.'));
    });

    test('the werewolves only win once nobody who plays alone is left', () {
      final winning = WTheme.werewolf.howToPlay.firstWhere((h) => h.$1 == 'Winning').$2;
      expect(winning, contains('once the White Werewolf and the Serial Killer (if in the game) are gone'));
      expect(WTheme.werewolf.roleRules[Role.werewolf],
          contains('once the White Werewolf and the Serial Killer (if in the game) are gone'));
    });

    test('every role has rules text, once', () {
      for (final theme in [WTheme.werewolf, WTheme.mafia]) {
        final roles = [for (final g in theme.roleGroups) ...g.$3];
        expect(roles.toSet().length, roles.length, reason: theme.title);
        for (final r in roles) {
          expect(theme.roleRules[r], isNotNull, reason: '${theme.title} $r');
          expect(theme.roleRules[r], isNotEmpty);
        }
      }
      expect([for (final g in WTheme.werewolf.roleGroups) ...g.$3].length, 10);
      expect([for (final g in WTheme.mafia.roleGroups) ...g.$3].length, 9);
    });

    testWidgets('night order and the all-kills line are there', (t) async {
      await pumpRules(t, WTheme.werewolf);
      final w = await allTexts(t);
      expect(w, contains('Night order'));
      expect(w.any((s) => s.contains('Werewolves → White Werewolf')), isTrue);
      expect(w.any((s) => s.contains('All kills happen in the morning')), isTrue);
      await pumpRules(t, WTheme.mafia);
      final m = await allTexts(t);
      expect(m.any((s) => s.contains('Mafia → Silencer')), isTrue);
    });

    testWidgets('fits a small phone', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final theme in [WTheme.werewolf, WTheme.mafia]) {
        await pumpRules(t, theme);
        await allTexts(t);
        expect(t.takeException(), isNull, reason: theme.title);
      }
    });

    testWidgets('the moon stays in the app bar, clear of the text', (t) async {
      for (final theme in [WTheme.werewolf, WTheme.mafia]) {
        await pumpRules(t, theme);
        // The moon is drawn in the sky's top corner: the sky must start
        // behind the app bar, and the text below it.
        final bar = t.getRect(find.byType(AppBar));
        expect(t.getRect(find.byType(WSky)).top, bar.top, reason: theme.title);
        final first = t.getRect(find.text('How to play'));
        expect(first.top, greaterThanOrEqualTo(bar.bottom), reason: theme.title);
      }
    });

    test('group headings are readable on the night sky', () {
      double lum(Color c) {
        double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
        return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
      }

      double contrast(Color a, Color b) {
        final x = lum(a), y = lum(b);
        return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
      }

      for (final theme in [WTheme.werewolf, WTheme.mafia]) {
        for (final g in theme.roleGroups) {
          for (final bg in theme.nightSky) {
            expect(contrast(theme.teamTextColor(g.$2), bg), greaterThanOrEqualTo(4.5), reason: '${theme.title} ${g.$1}');
          }
        }
      }
    });
  });

  group('Opening the rules', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    const names = ['Ana', 'Ben', 'Cai', 'Dee', 'Eli', 'Fay'];

    Future<void> tapKey(WidgetTester t, String key) async {
      final f = find.byKey(Key(key));
      if (f.hitTestable().evaluate().isEmpty) {
        await t.scrollUntilVisible(f, 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
        await t.pump(const Duration(seconds: 1));
      }
      await t.tap(f);
      await t.pumpAndSettle(const Duration(milliseconds: 100));
    }

    Future<void> pumpPlay(WidgetTester t, WerewolfGame g, {WTheme theme = WTheme.werewolf, HostSpot? spot}) async {
      await t.pumpWidget(MaterialApp(
        home: WThemeScope(
          theme: theme,
          child: Scaffold(
            body: WerewolfPlay(game: g, options: WOptions(), spot: spot, onPlayAgain: () {}, onNewPlayers: () {}),
          ),
        ),
      ));
      await t.pump();
    }

    testWidgets('setup opens the rules for its own game', (t) async {
      for (final (theme, title) in [(WTheme.werewolf, '❔ Werewolf rules'), (WTheme.mafia, '❔ Mafia rules')]) {
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(MaterialApp(home: WerewolfScreen(theme: theme)));
        await t.pump(const Duration(milliseconds: 300));
        await tapKey(t, 'ww_rules_setup');
        expect(find.text(title), findsOneWidget);
        await t.pageBack();
        await t.pumpAndSettle();
        expect(find.text(title), findsNothing);
        expect(find.byKey(const Key('ww_rules_setup')), findsOneWidget);
      }
    });

    testWidgets('the narrator can open the rules mid-game and come back to the same spot', (t) async {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.seer, Role.villager, Role.villager, Role.villager]);
      await pumpPlay(t, g);
      await tapKey(t, 'ww_next');
      final line = '"${WTheme.werewolf.stepLine(NightStep.wolves)}"';
      expect(find.text(line), findsOneWidget);
      final taps = g.taps.length;
      await tapKey(t, 'ww_rules');
      expect(find.text('❔ Werewolf rules'), findsOneWidget);
      for (final n in names) {
        expect(find.text(n), findsNothing, reason: n);
      }
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text(line), findsOneWidget);
      expect(g.taps.length, taps);
      expect(g.step, NightStep.wolves);
    });

    testWidgets('the rules button sits on the left, clear of the moon', (t) async {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.seer, Role.villager, Role.villager, Role.villager]);
      await pumpPlay(t, g);
      final width = t.view.physicalSize.width / t.view.devicePixelRatio;
      expect(t.getCenter(find.byKey(const Key('ww_rules'))).dx, lessThan(width / 2));
    });

    testWidgets("Rules never uses the notebook's book symbol", (t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen()));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('❔ Rules'), findsOneWidget);
      expect(WTheme.werewolf.rulesTitle, '❔ Werewolf rules');
      expect(WTheme.mafia.rulesTitle, '❔ Mafia rules');
    });

    testWidgets('the rules use the game being played', (t) async {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.seer, Role.villager, Role.villager, Role.villager]);
      await pumpPlay(t, g, theme: WTheme.mafia);
      await tapKey(t, 'ww_rules');
      expect(find.text('❔ Mafia rules'), findsOneWidget);
    });

    testWidgets('the rules button hides with the notebook on the end screen', (t) async {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.seer, Role.villager, Role.villager, Role.villager])
        ..winner = Winner.village
        ..phase = WPhase.over;
      await pumpPlay(t, g, spot: const HostSpot(view: HostView.over, day: 1));
      expect(find.byKey(const Key('ww_notebook')), findsNothing);
      expect(find.byKey(const Key('ww_rules')), findsNothing);
    });
  });
}
