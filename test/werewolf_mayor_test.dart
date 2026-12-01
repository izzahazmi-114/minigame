import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const names = ['A', 'B', 'C', 'D', 'E', 'F'];
  const v = Role.villager;

  /// Night 1 with no deaths: the wolves and the Doctor both pick [seat].
  void quietNight(WerewolfGame g, int seat) {
    while (g.phase == WPhase.night) {
      g.chooseNight(g.step == NightStep.seer ? g.choices.first : seat);
    }
    g.finishMorning();
  }

  group('Mayor engine', () {
    test('setup deals one mayor when on', () {
      final r = (RoleSetup()..mayor = true).roles(6);
      expect(r.where((x) => x == Role.mayor).length, 1);
      expect(Role.mayor.team, Team.village);
      expect(Role.mayor.title, 'Mayor');
      expect(RoleSetup().roles(6), isNot(contains(Role.mayor)));
    });

    test('the mayor has its own Werewolf card', () {
      expect(WTheme.werewolf.roleArt(Role.mayor), 'assets/werewolf/mayor.png');
      expect(File('assets/werewolf/mayor.png').existsSync(), isTrue);
    });

    test('the mayor reveals only by day, once', () {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.mayor, v, v, v]);
      expect(g.canRevealMayor, isFalse, reason: 'night');
      g.revealMayor();
      expect(g.revealedMayor, isNull);
      quietNight(g, 3);
      expect(g.phase, WPhase.day);
      expect(g.canRevealMayor, isTrue);
      g.revealMayor();
      expect(g.revealedMayor, 2);
      expect(g.canRevealMayor, isFalse, reason: 'already revealed');
    });

    test('the reminder ends when the Mayor dies', () {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.mayor, v, v, v]);
      quietNight(g, 3);
      g.revealMayor();
      g.vote(2);
      expect(g.revealedMayor, isNull);
    });

    test('no reveal without a mayor', () {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, v, v, v, v]);
      quietNight(g, 3);
      expect(g.canRevealMayor, isFalse);
    });
  });

  group('Mayor screens', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> tapKey(WidgetTester t, String key) async {
      final f = find.byKey(Key(key));
      if (f.hitTestable().evaluate().isEmpty) {
        await t.scrollUntilVisible(f, 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
        await t.pump(const Duration(seconds: 1));
      }
      await t.tap(f);
      await t.pump(const Duration(milliseconds: 100));
    }

    /// Plays night 1 on the narrator's screen (wolves and Doctor both pick D,
    /// so nobody dies) up to the day talk.
    Future<void> pumpDay(WidgetTester t, WerewolfGame g) async {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(body: WerewolfPlay(game: g, options: WOptions(), onPlayAgain: () {}, onNewPlayers: () {})),
      ));
      await t.pump();
      for (final k in ['ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_3', 'ww_next', 'ww_next', 'ww_next']) {
        await tapKey(t, k);
      }
      expect(find.byKey(const Key('ww_skip_talk')), findsOneWidget);
    }

    testWidgets('the narrator can reveal the Mayor and the vote screen reminds', (t) async {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.mayor, v, v, v]);
      await pumpDay(t, g);
      expect(find.byKey(const Key('ww_mayor')), findsOneWidget);
      await tapKey(t, 'ww_mayor');
      expect(find.text('"C is the Mayor!"'), findsOneWidget);
      expect(find.byKey(const Key('ww_mayor')), findsNothing);
      await tapKey(t, 'ww_skip_talk');
      expect(find.text('👑 C is the Mayor: their hand counts as two.'), findsOneWidget);
    });

    testWidgets('the Mayor can also reveal on the vote screen', (t) async {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.mayor, v, v, v]);
      await pumpDay(t, g);
      await tapKey(t, 'ww_skip_talk');
      expect(find.textContaining('is the Mayor'), findsNothing, reason: 'counts as one until revealed');
      await tapKey(t, 'ww_mayor');
      expect(find.text('👑 C is the Mayor: their hand counts as two.'), findsOneWidget);
    });

    testWidgets('no Mayor button without a Mayor', (t) async {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, v, v, v, v]);
      await pumpDay(t, g);
      expect(find.byKey(const Key('ww_mayor')), findsNothing);
      await tapKey(t, 'ww_skip_talk');
      expect(find.byKey(const Key('ww_mayor')), findsNothing);
    });

    testWidgets('Werewolf setup offers the Mayor, Mafia does not', (t) async {
      final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen()));
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(find.byKey(const Key('ww_toggle_mayor')), 300, scrollable: list);
      expect(t.widget<SwitchListTile>(find.byKey(const Key('ww_toggle_mayor'))).value, isFalse);
      expect(find.text('Mayor'), findsOneWidget);

      await t.pumpWidget(Container());
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(find.byKey(const Key('ww_start')), 300, scrollable: list);
      expect(find.byKey(const Key('ww_toggle_mayor')), findsNothing);
    });
  });
}
