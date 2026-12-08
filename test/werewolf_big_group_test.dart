import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_save.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<String> names(int n) => [for (var i = 0; i < n; i++) 'P$i'];

void main() {
  group('Up to 20 players', () {
    test('the limit is 20', () {
      expect(maxPlayers, 20);
      expect(RoleSetup().problem(20), isNull);
      expect(RoleSetup().problem(21), 'At most 20 players can play.');
    });

    test('more werewolves by default in bigger groups', () {
      expect([12, 13, 16, 17, 20].map(defaultWolves), [3, 4, 4, 5, 5]);
      expect(maxWolves(20), 9);
    });

    test('every role fits 20 players with villagers to spare', () {
      final s = RoleSetup()
        ..wolves = defaultWolves(20)
        ..hunter = true
        ..tanner = true
        ..mayor = true
        ..cursed = true
        ..whiteWerewolf = true
        ..serialKiller = true;
      expect(s.problem(20), isNull);
      final roles = s.roles(20);
      expect(roles.length, 20);
      expect(roles.where((r) => r == Role.villager).length, 8);
    });

    test('a 20-player game plays a night and a vote', () {
      final g = WerewolfGame(names: names(20), setup: RoleSetup()..wolves = 5);
      while (g.phase == WPhase.night) {
        g.chooseNight(g.choices.first);
      }
      expect(g.finishMorning(), isTrue);
      final out = g.choices.first;
      expect(g.vote(out), isTrue);
      expect(g.players[out].alive, isFalse);
    });

    testWidgets('setup takes 20 names, not 21', (t) async {
      SharedPreferences.setMockInitialValues({'werewolf_names': names(20)});
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen()));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('20 players'), findsOneWidget);
      await t.enterText(find.byKey(const Key('ww_name_field')), 'Extra');
      await t.tap(find.byKey(const Key('ww_add')));
      await t.pump();
      expect(find.text('20 players'), findsOneWidget);
      expect(find.text('At most 20 players can play.'), findsOneWidget);
    });

    Future<void> pumpNight(WidgetTester t, int players) async {
      final g = WerewolfGame.dealt(names(players), [
        Role.werewolf,
        Role.doctor,
        for (var i = 2; i < players; i++) Role.villager,
      ]);
      await t.pumpWidget(Container());
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WThemeScope(
            theme: WTheme.werewolf,
            child: WerewolfPlay(
              game: g,
              options: WOptions(),
              spot: const HostSpot(view: HostView.nightStep, day: 1),
              onPlayAgain: () {},
              onNewPlayers: () {},
            ),
          ),
        ),
      ));
      await t.pump();
    }

    testWidgets('more than 12 players pick from two columns; 12 or fewer from one', (t) async {
      await pumpNight(t, 20);
      // The werewolves pick from seats 1–19.
      final a = t.getTopLeft(find.byKey(const Key('ww_pick_1')));
      final b = t.getTopLeft(find.byKey(const Key('ww_pick_2')));
      expect(a.dy, b.dy, reason: 'side by side');
      expect(a.dx, lessThan(b.dx));

      await pumpNight(t, 12);
      final c = t.getTopLeft(find.byKey(const Key('ww_pick_1')));
      final d = t.getTopLeft(find.byKey(const Key('ww_pick_2')));
      expect(c.dx, d.dx, reason: 'one column');
      expect(c.dy, lessThan(d.dy));
    });

    testWidgets('two columns of long names fit a small phone', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await pumpNight(t, 20);
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('ww_pick_19')), findsOneWidget);
    });
  });
}
