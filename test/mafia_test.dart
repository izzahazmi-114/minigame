import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_style.dart';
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

    test('the Doctor can save a bodyguard who takes the hit', () {
      // 0 Mafia, 1 Bodyguard, 2 Doctor.
      final g = dealt([Role.werewolf, Role.bodyguard, Role.doctor, v, v]);
      night(g, {NightStep.wolves: 3, NightStep.bodyguard: 3, NightStep.doctor: 1});
      expect(g.lastDeaths, isEmpty);
      expect(g.players[1].alive, isTrue);
      expect(g.players[3].alive, isTrue);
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
      expect(t.toggles, [Role.seer, Role.doctor, Role.hunter, Role.tanner, Role.mayor, Role.cursed, Role.whiteWerewolf, Role.serialKiller]);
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

    Future<void> addNames(WidgetTester t, List<String> names) async {
      for (final n in names) {
        if (find.byKey(const Key('ww_name_field')).hitTestable().evaluate().isEmpty) {
          await t.fling(pageList, const Offset(0, 3000), 3000);
          await t.pump(const Duration(seconds: 1));
        }
        await t.enterText(find.byKey(const Key('ww_name_field')), n);
        await t.tap(find.byKey(const Key('ww_add')));
        await t.pump();
      }
    }

    testWidgets('setup problems use Mafia words', (t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      await addNames(t, ['A1', 'B2', 'C3', 'D4', 'E5', 'F6', 'G7']);
      await show(t, 'ww_wolves_plus');
      await t.tap(find.byKey(const Key('ww_wolves_plus')));
      await t.pump();
      expect(find.text('3 Mafia members'), findsOneWidget);
      await t.fling(pageList, const Offset(0, 3000), 3000);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byKey(const Key('ww_remove_6')));
      await t.pump();
      await show(t, 'ww_wolves_minus');
      expect(find.text('2 Mafia members'), findsOneWidget, reason: 'kept under half the players');
      final problem = (RoleSetup()..wolves = 3).problem(6, one: WTheme.mafia.teamOne, many: WTheme.mafia.teamMany)!;
      expect(problem, contains('Mafia'));
      expect(problem.toLowerCase(), isNot(contains('wolf')));
    });

    testWidgets('the Mafia count keeps room for the Godfather and Silencer', (t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      await addNames(t, ['A1', 'B2', 'C3', 'D4', 'E5', 'F6']);
      for (final k in ['ww_toggle_godfather', 'ww_toggle_silencer']) {
        await show(t, k);
        await t.tap(find.byKey(Key(k)));
        await t.pump();
      }
      await show(t, 'ww_wolves_plus');
      expect(find.text('2 Mafia members'), findsOneWidget, reason: 'room for both specials');
      await addNames(t, ['G7']);
      await t.fling(pageList, const Offset(0, 3000), 3000);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byKey(const Key('ww_remove_6')));
      await t.pump();
      await show(t, 'ww_wolves_plus');
      expect(find.text('2 Mafia members'), findsOneWidget);
      await show(t, 'ww_start');
      await t.tap(find.byKey(const Key('ww_start')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('ww_problem')), findsNothing);
    });

    testWidgets('special Mafia roles always leave room for a plain Mafia', (t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      await addNames(t, ['A1', 'B2', 'C3', 'D4', 'E5', 'F6', 'G7', 'H8', 'I9']);
      // Turn on any of these the 9-player suggestion left off.
      for (final k in ['ww_toggle_godfather', 'ww_toggle_silencer', 'ww_toggle_vigilante', 'ww_toggle_bodyguard']) {
        await show(t, k);
        if (t.widget<SwitchListTile>(find.byKey(Key(k))).value) continue;
        await t.tap(find.byKey(Key(k)));
        await t.pump();
      }
      await show(t, 'ww_wolves_minus');
      expect(find.text('3 Mafia members'), findsOneWidget);
      expect(t.widget<IconButton>(find.byKey(const Key('ww_wolves_minus'))).onPressed, isNull, reason: 'cannot squeeze out the plain Mafia');
      await t.tap(find.byKey(const Key('ww_toggle_silencer')));
      await t.pump();
      await show(t, 'ww_wolves_minus');
      expect(find.text('2 Mafia members'), findsOneWidget, reason: 'Godfather + Mafia');
    });

    testWidgets('a small group still fits both Mafia specials', (t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      await addNames(t, ['A1', 'B2', 'C3', 'D4', 'E5']);
      for (final k in ['ww_toggle_godfather', 'ww_toggle_silencer']) {
        await show(t, k);
        await t.tap(find.byKey(Key(k)));
        await t.pump();
      }
      await show(t, 'ww_wolves_minus');
      expect(find.text('2 Mafia members'), findsOneWidget, reason: 'fewer than half of 5');
    });

    test('the mafia theme uses Mafia words and the Civilian card', () {
      const m = WTheme.mafia;
      expect(m.title, 'Mafia');
      expect(
        [Role.werewolf, Role.godfather, Role.silencer, Role.seer, Role.doctor, Role.vigilante, Role.bodyguard, Role.villager].map(m.roleTitle),
        ['Mafia', 'Godfather', 'Silencer', 'Detective', 'Doctor', 'Vigilante', 'Bodyguard', 'Civilian'],
      );
      for (final r in m.toggles.followedBy(const [Role.werewolf, Role.villager])) {
        final art = m.roleArt(r);
        expect(art, 'assets/mafia/${r.name}.png');
        expect(File(art!).existsSync(), isTrue, reason: art);
      }
      expect(m.artAspect, 0.5);
      expect(File('pubspec.yaml').readAsStringSync(), contains('assets/mafia/'));
      expect(m.teamCount(2), '2 Mafia members');
      final setup = m.newSetup();
      expect([setup.seer, setup.doctor, setup.godfather, setup.silencer, setup.vigilante, setup.bodyguard], [true, true, false, false, false, false]);
    });
  });

  group('Mafia host', () {
    final werewolfWords = RegExp(r'wolf|village|villager|seer|pack|moon|narrator', caseSensitive: false);

    Future<void> pumpPlay(WidgetTester t, WerewolfGame g) async {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WThemeScope(
            theme: WTheme.mafia,
            child: WerewolfPlay(key: UniqueKey(), game: g, options: WOptions(), onPlayAgain: () {}, onNewPlayers: () {}),
          ),
        ),
      ));
      await t.pump();
    }

    Future<void> tapKey(WidgetTester t, String key) async {
      final f = find.byKey(Key(key));
      if (f.hitTestable().evaluate().isEmpty) {
        await t.scrollUntilVisible(f, 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
        await t.pump(const Duration(seconds: 1));
      }
      await t.tap(f);
      await t.pump(const Duration(milliseconds: 100));
    }

    testWidgets('a whole Mafia game plays through to the town winning', (t) async {
      await pumpPlay(t, dealt([Role.godfather, Role.seer, Role.doctor, v, v]));
      await tapKey(t, 'ww_next');
      expect(find.text('"Mafia, open your eyes. Choose someone to eliminate."'), findsOneWidget);
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      expect(find.text('"Detective, open your eyes. Choose someone to investigate."'), findsOneWidget);
      await tapKey(t, 'ww_pick_0');
      expect(find.text('👎 Innocent'), findsOneWidget);
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      expect(find.text('"Nobody died last night!"'), findsOneWidget);
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_skip_talk');
      await tapKey(t, 'ww_pick_0');
      await tapKey(t, 'ww_words_skip'); // last words
      await tapKey(t, 'ww_next');
      expect(find.text('The town wins!'), findsOneWidget);
      expect(find.text('Godfather'), findsOneWidget);
    });

    testWidgets('the vigilante can pass or shoot', (t) async {
      await pumpPlay(t, dealt([Role.werewolf, Role.vigilante, v, v, v, v]));
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_2');
      await tapKey(t, 'ww_next');
      expect(find.byKey(const Key('ww_pass')), findsOneWidget);
      await tapKey(t, 'ww_pass');
      await tapKey(t, 'ww_next'); // vigilante closes
      await tapKey(t, 'ww_next'); // wake
      expect(find.textContaining('Last night, C was killed.'), findsOneWidget);
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_skip_talk');
      await tapKey(t, 'ww_no_one');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_4');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      expect(find.textContaining('Last night, D and E'), findsOneWidget);
    });

    testWidgets('a vigilante out of shots is still called with a countdown', (t) async {
      final g = dealt([Role.werewolf, Role.vigilante, v, v, v, v, v]);
      await pumpPlay(t, g);
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_2');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_skip_talk');
      await tapKey(t, 'ww_no_one');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_4');
      await tapKey(t, 'ww_next');
      expect(find.byKey(const Key('ww_pretend')), findsOneWidget);
      expect(find.textContaining('dead'), findsNothing, reason: 'must not say the Vigilante is dead');
      await t.pump(const Duration(seconds: 9));
      await tapKey(t, 'ww_next');
      expect(find.text('"Vigilante, close your eyes."'), findsOneWidget);
      expect(g.lastDeaths, [4], reason: 'no shot was fired');
    });

    testWidgets('the morning names who may not speak', (t) async {
      await pumpPlay(t, dealt([Role.werewolf, Role.silencer, v, v, v, v, v]));
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_2');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      expect(find.text('"C may not speak today."'), findsOneWidget);

      await pumpPlay(t, dealt([Role.werewolf, Role.silencer, v, v, v, v, v]));
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      expect(find.textContaining('may not speak'), findsNothing);
    });

    testWidgets("the host's notebook shows the Mafia cards", (t) async {
      await pumpPlay(t, dealt([Role.godfather, Role.silencer, Role.vigilante, Role.bodyguard, Role.seer, Role.doctor, v, v]));
      await tapKey(t, 'ww_notebook');
      await t.pump(const Duration(milliseconds: 500));
      final assets = t
          .widgetList<Image>(find.byType(Image))
          .map((i) => i.image)
          .whereType<AssetImage>()
          .map((a) => a.assetName)
          .toSet();
      expect(assets.where((a) => !a.startsWith('assets/mafia/')), isEmpty, reason: 'no Werewolf pictures');
      expect(
        assets,
        containsAll(['assets/mafia/godfather.png', 'assets/mafia/silencer.png', 'assets/mafia/vigilante.png', 'assets/mafia/bodyguard.png']),
      );
      expect(find.text('Godfather'), findsOneWidget);
      expect(find.text('Detective'), findsOneWidget);
    });

    testWidgets('no Werewolf words in a Mafia game', (t) async {
      SharedPreferences.setMockInitialValues({'mafia_names': ['Ali', 'Bob', 'Cai', 'Dee', 'Eve']});
      void clean(String where) => expect(find.textContaining(werewolfWords), findsNothing, reason: where);
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      final pageList = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
      clean('setup top');
      await t.scrollUntilVisible(find.byKey(const Key('ww_start')), 300, scrollable: pageList);
      clean('setup bottom');
      await t.ensureVisible(find.byKey(const Key('ww_start')));
      await t.pump();
      await t.tap(find.byKey(const Key('ww_start')));
      await t.pump(const Duration(milliseconds: 300));
      for (var i = 0; i < 5; i++) {
        await t.tap(find.byKey(const Key('ww_im')));
        await t.pump();
        final hold = await t.startGesture(t.getCenter(find.byKey(const Key('ww_hold'))));
        await t.pump();
        clean('role card $i');
        await hold.up();
        await t.pump();
        await t.tap(find.byKey(const Key('ww_got_it')));
        await t.pump();
      }
      clean('back to host');
      await t.tap(find.byKey(const Key('ww_back_to_narrator')));
      await t.pump(const Duration(milliseconds: 300));
      var undoSeen = false;
      for (var i = 0; i < 12 && find.byKey(const Key('ww_skip_talk')).evaluate().isEmpty; i++) {
        clean('night card $i');
        undoSeen |= find.textContaining('↶ Undo: ').evaluate().isNotEmpty;
        final pick = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('ww_pick_'));
        if (find.byKey(const Key('ww_pretend')).evaluate().isNotEmpty) await t.pump(const Duration(seconds: 9));
        if (pick.evaluate().isNotEmpty) {
          await t.tap(pick.first);
        } else {
          await t.tap(find.byKey(const Key('ww_next')));
        }
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(undoSeen, isTrue, reason: 'an undo label after a night pick');
      clean('day');
      await t.tap(find.byKey(const Key('ww_notebook')));
      await t.pump(const Duration(milliseconds: 500));
      clean('notebook');
    });
  });

  testWidgets('Mafia screens fit a small phone', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull, reason: 'setup');
    final g = dealt([Role.godfather, Role.silencer, Role.seer, Role.doctor, Role.vigilante, Role.bodyguard, v, v]);
    for (final r in [Role.godfather, Role.vigilante, Role.villager]) {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(body: WThemeScope(theme: WTheme.mafia, child: SingleChildScrollView(child: RoleCard(role: r)))),
      ));
      expect(t.takeException(), isNull, reason: 'card $r');
    }
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: WThemeScope(
          theme: WTheme.mafia,
          child: WerewolfPlay(game: g, options: WOptions(), onPlayAgain: () {}, onNewPlayers: () {}),
        ),
      ),
    ));
    for (var i = 0; i < 14 && g.phase == WPhase.night; i++) {
      final pick = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('ww_pick_'));
      if (pick.evaluate().isNotEmpty) {
        await t.ensureVisible(pick.first);
        await t.pump();
        await t.tap(pick.first);
        await t.pump(const Duration(seconds: 1)); // let the list spring back to the shorter card
      } else {
        await t.tap(find.byKey(const Key('ww_next')));
      }
      await t.pump(const Duration(milliseconds: 200));
      expect(t.takeException(), isNull, reason: 'night card $i');
    }
  });

  testWidgets('every Mafia card fills its frame with no see-through edges', (t) async {
    for (final f in Directory('assets/mafia').listSync().whereType<File>()) {
      final ok = await t.runAsync(() async {
        final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
        final img = (await codec.getNextFrame()).image;
        final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        int alpha(int x, int y) => data.getUint8((y * img.width + x) * 4 + 3);
        final edges = [
          for (var x = 0; x < img.width; x += 8) ...[alpha(x, 0), alpha(x, img.height - 1)],
          for (var y = 0; y < img.height; y += 8) ...[alpha(0, y), alpha(img.width - 1, y)],
        ];
        return img.width * 2 == img.height && edges.every((a) => a == 255);
      });
      expect(ok, isTrue, reason: f.path);
    }
  });

  test('Mafia and Werewolf text is readable on every background', () {
    double lum(Color c) {
      double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }

    double contrast(Color a, Color b) {
      final x = lum(a), y = lum(b);
      return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
    }

    for (final m in [WTheme.mafia, WTheme.werewolf]) {
      for (final bg in [...m.daySky, ...m.nightSky]) {
        expect(contrast(Colors.white, bg), greaterThanOrEqualTo(4.5), reason: '${m.title}: white on $bg');
      }
      for (final team in Team.values) {
        for (final bg in [m.sheet, ...m.nightSky, ...m.daySky]) {
          expect(contrast(m.teamTextColor(team), bg), greaterThanOrEqualTo(4.5), reason: '${m.title}: $team on $bg');
        }
      }
    }
  });
}
