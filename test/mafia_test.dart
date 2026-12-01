import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const names = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];
  WerewolfGame dealt(List<Role> roles, {int shots = 1}) =>
      WerewolfGame.dealt(names.sublist(0, roles.length), roles, vigilanteShots: shots);
  const v = Role.villager;

  /// Picks for every remaining night step, in order, by step.
  void night(WerewolfGame g, Map<NightStep, int?> picks) {
    while (g.phase == WPhase.night) {
      g.chooseNight(picks[g.step]);
    }
  }

  group('Mafia engine', () {
    test('mafia specials must fit the mafia count', () {
      expect(
        (RoleSetup()
              ..wolves = 1
              ..godfather = true
              ..silencer = true)
            .problem(6),
        isNotNull,
      );
      expect(
        (RoleSetup()
              ..wolves = 2
              ..godfather = true
              ..silencer = true)
            .problem(7),
        isNull,
      );
      final r = (RoleSetup()
            ..wolves = 2
            ..godfather = true
            ..seer = false
            ..doctor = false
            ..vigilante = true)
          .roles(7);
      expect(r.length, 7);
      expect(r.where((x) => x.team == Team.wolves).length, 2);
      expect(r, containsAll([Role.godfather, Role.werewolf, Role.vigilante]));
    });

    test('night order follows the dealt roles', () {
      final g = dealt([Role.werewolf, Role.silencer, Role.bodyguard, Role.doctor, Role.seer, Role.vigilante, v, v]);
      expect(g.steps, [
        NightStep.wolves,
        NightStep.silencer,
        NightStep.bodyguard,
        NightStep.doctor,
        NightStep.seer,
        NightStep.vigilante,
      ]);
      expect(g.wolfSeats, [0, 1]);
      expect(g.choices, isNot(contains(1)), reason: 'the Mafia cannot pick their own');
    });

    test('the godfather looks innocent to the detective', () {
      final g = dealt([Role.godfather, Role.silencer, Role.seer, v, v, v, v]);
      g.chooseNight(3); // mafia
      g.chooseNight(4); // silencer
      g.chooseNight(0); // detective checks the Godfather
      expect(g.seerSawWolf, isFalse);
      g.finishMorning();
      g.vote(null);
      g.chooseNight(5);
      g.chooseNight(5);
      g.chooseNight(1); // checks the Silencer
      expect(g.seerSawWolf, isTrue);
    });

    test('the bodyguard dies instead of the guarded player', () {
      final g = dealt([Role.werewolf, Role.bodyguard, v, v, v]);
      night(g, {NightStep.wolves: 2, NightStep.bodyguard: 2});
      expect(g.lastDeaths, [1]);
      expect(g.players[2].alive, isTrue);
      expect(g.players[1].alive, isFalse);
    });

    test('the bodyguard cannot guard themselves', () {
      final g = dealt([Role.werewolf, Role.bodyguard, v, v, v]);
      g.chooseNight(2);
      expect(g.step, NightStep.bodyguard);
      expect(g.choices, isNot(contains(1)));
    });

    test("doctor's save beats the bodyguard", () {
      final g = dealt([Role.werewolf, Role.bodyguard, Role.doctor, v, v]);
      night(g, {NightStep.wolves: 3, NightStep.bodyguard: 3, NightStep.doctor: 3});
      expect(g.lastDeaths, isEmpty);
      expect(g.players[1].alive, isTrue);
    });

    test('the vigilante shoots, may pass, and runs out of shots', () {
      final g = dealt([Role.werewolf, Role.vigilante, v, v, v, v, v]);
      g.chooseNight(3);
      expect(g.step, NightStep.vigilante);
      expect(g.stepCanPass, isTrue);
      expect(g.choices, isNot(contains(1)));
      g.chooseNight(2);
      expect(g.lastDeaths, [3, 2]);
      expect(g.shotsLeft, 0);
      g.finishMorning();
      g.vote(null);
      g.chooseNight(4);
      expect(g.stepNoShots, isTrue);
      expect(g.stepCanPass, isFalse);
      g.chooseNight(5);
      expect(g.phase, WPhase.night, reason: 'no shots: a pick is ignored');
      g.chooseNight(null);
      expect(g.lastDeaths, [4]);
    });

    test('a passing vigilante keeps the shot; two shots allowed when set', () {
      final g = dealt([Role.werewolf, Role.vigilante, v, v, v, v, v, v], shots: 2);
      g.chooseNight(3);
      g.chooseNight(null);
      expect(g.shotsLeft, 2);
      expect(g.lastDeaths, [3]);
    });

    test('a double kill counts once', () {
      final g = dealt([Role.werewolf, Role.vigilante, v, v, v, v]);
      night(g, {NightStep.wolves: 3, NightStep.vigilante: 3});
      expect(g.lastDeaths, [3]);
    });

    test('the doctor saves from the vigilante too, not the bodyguard', () {
      final g = dealt([Role.werewolf, Role.bodyguard, Role.doctor, Role.vigilante, v, v, v]);
      night(g, {NightStep.wolves: 4, NightStep.bodyguard: 5, NightStep.doctor: 5, NightStep.vigilante: 5});
      expect(g.lastDeaths, [4]);
      final h = dealt([Role.werewolf, Role.bodyguard, Role.vigilante, v, v, v, v]);
      night(h, {NightStep.wolves: 3, NightStep.bodyguard: 4, NightStep.vigilante: 4});
      expect(h.lastDeaths, [3, 4]);
      expect(h.players[1].alive, isTrue);
    });

    test('the silencer silences until the next night', () {
      final g = dealt([Role.werewolf, Role.silencer, v, v, v, v, v]);
      night(g, {NightStep.wolves: 2, NightStep.silencer: 3});
      expect(g.silenced, 3);
      g.finishMorning();
      expect(g.silenced, 3);
      g.vote(null);
      expect(g.silenced, isNull);
    });

    test('a dead player is not silenced', () {
      final g = dealt([Role.werewolf, Role.silencer, v, v, v, v, v]);
      night(g, {NightStep.wolves: 3, NightStep.silencer: 3});
      expect(g.silenced, isNull);
    });

    test('mafia team wins at parity, town when all mafia are out', () {
      final g = dealt([Role.godfather, Role.silencer, v, v, v]);
      night(g, {NightStep.wolves: 2, NightStep.silencer: 3});
      g.finishMorning();
      expect(g.winner, Winner.wolves, reason: '2 Mafia vs 2 others');

      final h = dealt([Role.godfather, Role.silencer, v, v, v, v, v]);
      night(h, {NightStep.wolves: 2, NightStep.silencer: 3});
      h.finishMorning();
      h.vote(0);
      night(h, {NightStep.wolves: 4, NightStep.silencer: 5});
      h.finishMorning();
      h.vote(1);
      expect(h.winner, Winner.village);
    });

    test('with secret roles a dead vigilante is still called; with revealed roles skipped', () {
      final secret = dealt([Role.werewolf, Role.vigilante, v, v, v, v, v]);
      secret.chooseNight(1);
      expect(secret.step, NightStep.vigilante);
      expect(secret.stepRoleDead, isFalse, reason: 'dies only at dawn');
      secret.chooseNight(null);
      secret.finishMorning();
      secret.vote(null);
      secret.chooseNight(2);
      expect(secret.step, NightStep.vigilante);
      expect(secret.stepRoleDead, isTrue);

      final shown = WerewolfGame.dealt(names.sublist(0, 7), [Role.werewolf, Role.vigilante, v, v, v, v, v], skipDeadRoles: true);
      shown.chooseNight(1);
      shown.chooseNight(null);
      shown.finishMorning();
      shown.vote(null);
      shown.chooseNight(2);
      expect(shown.phase, WPhase.morning);
    });
  });

  group('Werewolf theme', () {
    test('the werewolf theme keeps the classic words', () {
      const t = WTheme.werewolf;
      expect(t.title, 'Werewolf');
      expect([Role.werewolf, Role.seer, Role.villager].map(t.roleTitle), ['Werewolf', 'Seer', 'Villager']);
      expect(t.toggles, [Role.seer, Role.doctor, Role.hunter, Role.tanner]);
      expect(t.stepLine(NightStep.wolves), 'Werewolves, open your eyes. Choose someone to kill.');
      expect(t.teamCount(1), '1 werewolf');
      expect(t.teamCount(2), '2 werewolves');
      expect(t.roleArt(Role.seer), 'assets/werewolf/seer.png');
      expect(t.packLine(const ['B']), 'Your pack: B');
    });

    testWidgets('the screen takes a theme and shows its title', (t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.werewolf)));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('🐺 Werewolf'), findsOneWidget);
    });
  });

  group('Mafia setup', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    final pageList = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

    Future<void> show(WidgetTester t, String key) async {
      await t.scrollUntilVisible(find.byKey(Key(key)), 300, scrollable: pageList);
      await t.ensureVisible(find.byKey(Key(key)));
      await t.pump();
    }

    bool switchOn(WidgetTester t, String key) => t.widget<SwitchListTile>(find.byKey(Key(key))).value;

    testWidgets('Mafia setup offers its own roles and the vigilante shots', (t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('🕴️ Mafia'), findsOneWidget);
      await show(t, 'ww_toggle_seer');
      expect(find.text('Detective'), findsOneWidget);
      expect(switchOn(t, 'ww_toggle_seer'), isTrue);
      expect(switchOn(t, 'ww_toggle_doctor'), isTrue);
      await show(t, 'ww_toggle_godfather');
      expect(switchOn(t, 'ww_toggle_godfather'), isFalse);
      await show(t, 'ww_toggle_bodyguard');
      expect(switchOn(t, 'ww_toggle_silencer'), isFalse);
      expect(switchOn(t, 'ww_toggle_vigilante'), isFalse);
      expect(switchOn(t, 'ww_toggle_bodyguard'), isFalse);
      expect(find.byKey(const Key('ww_toggle_hunter')), findsNothing);
      expect(find.byKey(const Key('ww_toggle_tanner')), findsNothing);
      expect(find.byKey(const Key('ww_shots_plus')), findsNothing);

      await show(t, 'ww_toggle_vigilante');
      await t.tap(find.byKey(const Key('ww_toggle_vigilante')));
      await t.pump();
      await show(t, 'ww_shots_plus');
      expect(find.text('1 shot'), findsOneWidget);
      await t.tap(find.byKey(const Key('ww_shots_plus')));
      await t.pump();
      expect(find.text('2 shots'), findsOneWidget);
      expect(t.widget<IconButton>(find.byKey(const Key('ww_shots_plus'))).onPressed, isNull);
    });

    testWidgets('Mafia names are kept apart from Werewolf names', (t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      for (final n in ['Ali', 'Bob', 'Cai', 'Dee', 'Eve']) {
        await t.enterText(find.byKey(const Key('ww_name_field')), n);
        await t.tap(find.byKey(const Key('ww_add')));
        await t.pump();
      }
      await show(t, 'ww_start');
      await t.tap(find.byKey(const Key('ww_start')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Pass the phone to Ali'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('mafia_names'), ['Ali', 'Bob', 'Cai', 'Dee', 'Eve']);
      expect(prefs.getStringList('werewolf_names'), isNull);
    });

    test('the mafia theme uses Mafia words and the Civilian card', () {
      const m = WTheme.mafia;
      expect(m.title, 'Mafia');
      expect(
        [Role.werewolf, Role.godfather, Role.silencer, Role.seer, Role.doctor, Role.vigilante, Role.bodyguard, Role.villager].map(m.roleTitle),
        ['Mafia', 'Godfather', 'Silencer', 'Detective', 'Doctor', 'Vigilante', 'Bodyguard', 'Civilian'],
      );
      expect(m.roleArt(Role.villager), 'assets/imposter_word/civilian.png');
      expect(m.roleArt(Role.werewolf), isNull);
      expect(m.teamCount(2), '2 Mafia members');
      final setup = m.newSetup();
      expect([setup.seer, setup.doctor, setup.godfather, setup.silencer, setup.vigilante, setup.bodyguard], [true, true, false, false, false, false]);
    });
  });
}
