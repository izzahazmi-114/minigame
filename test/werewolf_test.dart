import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_reveal.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';

void main() {
  group('Werewolf roles', () {
    test('default werewolves by group size', () {
      expect([5, 6, 7, 9, 10, 12].map(defaultWolves), [1, 1, 2, 2, 3, 3]);
      expect(maxWolves(5), 2);
      expect(maxWolves(8), 3);
    });

    test('roles fill up with villagers', () {
      final r = (RoleSetup()
            ..wolves = 2
            ..hunter = true)
          .roles(8);
      expect(r.length, 8);
      expect(r.where((x) => x == Role.werewolf).length, 2);
      expect(r, containsAll([Role.seer, Role.doctor, Role.hunter]));
      expect(r, isNot(contains(Role.tanner)));
      expect(r.where((x) => x == Role.villager).length, 3);
    });

    test('setup problems are explained', () {
      expect((RoleSetup()..wolves = 1).problem(5), isNull);
      expect((RoleSetup()..wolves = 1).problem(4), isNotNull);
      expect((RoleSetup()..wolves = 1).problem(13), isNotNull);
      expect((RoleSetup()..wolves = 3).problem(6), isNotNull);
      expect((RoleSetup()..wolves = 0).problem(6), isNotNull);
      final crowded = RoleSetup()
        ..wolves = 2
        ..hunter = true
        ..tanner = true;
      expect(crowded.problem(5), isNotNull, reason: '2 wolves + 4 specials > 5');
    });

    test('teams and names are the originals', () {
      expect(Role.values.map((r) => r.title), ['Werewolf', 'Seer', 'Doctor', 'Hunter', 'Villager', 'Tanner']);
      expect(Role.werewolf.team, Team.wolves);
      expect(Role.tanner.team, Team.tanner);
      expect(Role.hunter.team, Team.village);
      for (final r in Role.values) {
        expect(r.power, isNotEmpty);
      }
    });
  });

  group('Werewolf game', () {
    const names = ['A', 'B', 'C', 'D', 'E', 'F'];
    const six = [Role.werewolf, Role.seer, Role.doctor, Role.hunter, Role.villager, Role.tanner];
    WerewolfGame game() => WerewolfGame.dealt(names, six);

    /// Plays night 1 with nobody dying (the Doctor saves the wolves' pick)
    /// and moves to the day.
    WerewolfGame atDay() {
      final g = game();
      g.chooseNight(4);
      g.chooseNight(4);
      g.chooseNight(4);
      g.finishMorning();
      return g;
    }

    test('dealing shuffles every role to someone', () {
      final g = WerewolfGame(names: names, setup: RoleSetup()..tanner = true, rng: Random(3));
      expect(g.players.map((p) => p.name), names);
      expect(g.players.map((p) => p.role).toList()..sort((a, b) => a.index - b.index), [Role.werewolf, Role.seer, Role.doctor, Role.villager, Role.villager, Role.tanner]);
      expect(g.phase, WPhase.night);
      expect(g.night, 1);
    });

    test('night order and choices', () {
      final g = game();
      expect(g.steps, [NightStep.wolves, NightStep.doctor, NightStep.seer]);
      expect(g.step, NightStep.wolves);
      expect(g.choices, [1, 2, 3, 4, 5]);
      g.chooseNight(1);
      expect(g.step, NightStep.doctor);
      expect(g.choices, [0, 1, 2, 3, 4, 5]);
      g.chooseNight(1);
      expect(g.step, NightStep.seer);
      expect(g.choices, [0, 2, 3, 4, 5]);
      g.chooseNight(0);
      expect(g.seerSawWolf, isTrue);
      expect(g.phase, WPhase.morning);
      expect(g.lastDeaths, isEmpty);
    });

    test('the wolf kill happens when not protected', () {
      final g = game();
      g.chooseNight(4);
      g.chooseNight(1);
      g.chooseNight(4);
      expect(g.seerSawWolf, isFalse);
      expect(g.lastDeaths, [4]);
      expect(g.players[4].alive, isFalse);
    });

    test('a game without a Doctor skips that step', () {
      final g = WerewolfGame.dealt(['A', 'B', 'C', 'D', 'E'], const [Role.werewolf, Role.seer, Role.villager, Role.villager, Role.villager]);
      expect(g.steps, [NightStep.wolves, NightStep.seer]);
    });

    test('a dead role is still called and passes with no pick', () {
      final g = game();
      g.chooseNight(1);
      g.chooseNight(3);
      g.chooseNight(0);
      expect(g.lastDeaths, [1]);
      g.finishMorning();
      g.vote(null);
      expect(g.night, 2);
      g.chooseNight(4);
      g.chooseNight(4);
      expect(g.step, NightStep.seer);
      expect(g.stepRoleDead, isTrue);
      g.chooseNight(null);
      expect(g.phase, WPhase.morning);
    });

    test('picks outside the choices are ignored', () {
      final g = game();
      g.chooseNight(0);
      expect(g.step, NightStep.wolves);
      g.chooseNight(null);
      expect(g.step, NightStep.wolves, reason: 'only a dead role may skip');
      g.chooseNight(4);
      g.chooseNight(1);
      g.chooseNight(2);
      g.finishMorning();
      g.vote(4);
      expect(g.phase, WPhase.day, reason: 'E is already dead');
    });

    test('the Doctor can protect the same player two nights running', () {
      final g = atDay();
      g.vote(null);
      g.chooseNight(4);
      g.chooseNight(4);
      g.chooseNight(1);
      expect(g.lastDeaths, isEmpty);
    });

    test('hunter shoots before the win is decided', () {
      final g = WerewolfGame.dealt(['A', 'B', 'C'], const [Role.werewolf, Role.hunter, Role.villager]);
      expect(g.steps, [NightStep.wolves]);
      g.chooseNight(1);
      expect(g.lastDeaths, [1]);
      expect(g.winner, isNull);
      g.finishMorning();
      expect(g.phase, WPhase.hunter);
      expect(g.hunter, 1);
      expect(g.choices, [0, 2]);
      g.hunterShoot(0);
      expect(g.winner, Winner.village);
      expect(g.phase, WPhase.over);
    });

    test('a Hunter voted out shoots, then night falls', () {
      final g = atDay();
      g.vote(3);
      expect(g.phase, WPhase.hunter);
      g.hunterShoot(4);
      expect(g.players[4].alive, isFalse);
      expect(g.phase, WPhase.night);
      expect(g.night, 2);
    });

    test('voting out the Tanner makes the Tanner win', () {
      final g = atDay();
      g.vote(5);
      expect(g.winner, Winner.tanner);
      expect(g.phase, WPhase.over);
    });

    test('a tied vote sends everyone to night', () {
      final g = atDay();
      g.vote(null);
      expect(g.phase, WPhase.night);
      expect(g.night, 2);
      expect(g.step, NightStep.wolves);
      expect(g.players.every((p) => p.alive), isTrue);
    });

    test('killing the last wolf wins for the village', () {
      final g = atDay();
      g.vote(0);
      expect(g.winner, Winner.village);
      expect(g.lastDeaths, [0]);
    });

    test('wolves win when they equal everyone else', () {
      final g = WerewolfGame.dealt(['A', 'B', 'C'], const [Role.werewolf, Role.villager, Role.villager]);
      g.chooseNight(1);
      g.finishMorning();
      expect(g.winner, Winner.wolves);
      expect(g.phase, WPhase.over);
      expect(g.wolfSeats, [0]);
    });
  });

  group('Werewolf setup', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    /// The setup page's own scroll area (not the name box's).
    final pageList = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

    Future<void> addName(WidgetTester t, String name) async {
      // Back to the top, where the name box is.
      if (find.byKey(const Key('ww_name_field')).hitTestable().evaluate().isEmpty) {
        await t.fling(pageList, const Offset(0, 3000), 3000);
        await t.pump(const Duration(seconds: 1));
      }
      await t.enterText(find.byKey(const Key('ww_name_field')), name);
      await t.tap(find.byKey(const Key('ww_add')));
      await t.pump();
    }

    Future<void> pumpScreen(WidgetTester t) async {
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen()));
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> tapStart(WidgetTester t) async {
      await t.scrollUntilVisible(find.byKey(const Key('ww_start')), 300, scrollable: pageList);
      await t.tap(find.byKey(const Key('ww_start')));
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('setup needs 5 to 12 unique names', (t) async {
      await pumpScreen(t);
      for (final n in ['Ali', 'Bob', 'Cai', 'Dee']) {
        await addName(t, n);
      }
      await tapStart(t);
      expect(find.byKey(const Key('ww_problem')), findsOneWidget);
      expect(find.text('Pass the phone to Ali'), findsNothing);

      await addName(t, '  ');
      expect(find.text('4 players'), findsOneWidget, reason: 'blank names are not added');
      await addName(t, ' ali ');
      expect(find.text('4 players'), findsOneWidget, reason: 'no duplicate names');
      expect(find.byKey(const Key('ww_name_problem')), findsOneWidget);

      await addName(t, 'Eve');
      expect(find.text('5 players'), findsOneWidget);
      await tapStart(t);
      expect(find.text('Pass the phone to Ali'), findsOneWidget);
    });

    testWidgets('names can be removed, and are remembered', (t) async {
      await pumpScreen(t);
      for (final n in ['Ali', 'Bob', 'Cai', 'Dee', 'Eve', 'Fay']) {
        await addName(t, n);
      }
      await t.tap(find.byKey(const Key('ww_remove_5')));
      await t.pump();
      expect(find.text('Fay'), findsNothing);
      await tapStart(t);
      await t.pumpWidget(Container());
      await pumpScreen(t);
      expect(find.text('Ali'), findsOneWidget);
      expect(find.text('Eve'), findsOneWidget);
      expect(find.text('Fay'), findsNothing);
    });

    testWidgets('the werewolf count follows the group size until changed', (t) async {
      await pumpScreen(t);
      for (final n in ['A1', 'B2', 'C3', 'D4', 'E5', 'F6', 'G7']) {
        await addName(t, n);
      }
      expect(find.text('2 werewolves'), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const Key('ww_wolves_minus')), 200, scrollable: pageList);
      await t.tap(find.byKey(const Key('ww_wolves_minus')));
      await t.pump();
      expect(find.text('1 werewolf'), findsOneWidget);
      await addName(t, 'H8');
      await addName(t, 'I9');
      await addName(t, 'J10');
      expect(find.text('1 werewolf'), findsOneWidget, reason: 'the narrator chose');
    });

    testWidgets('the Friends tab lists Werewolf', (t) async {
      await t.pumpWidget(const MiniGamesApp());
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Friends'));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Werewolf'), findsOneWidget);
    });
  });

  group('Werewolf role reveal', () {
    Future<void> pumpReveal(WidgetTester t, WerewolfGame g, VoidCallback onDone) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: WerewolfReveal(game: g, onDone: onDone))));
      await t.pump();
    }

    Future<void> hold(WidgetTester t, void Function() whileHeld) async {
      final gesture = await t.startGesture(t.getCenter(find.byKey(const Key('ww_hold'))));
      await t.pump();
      whileHeld();
      await gesture.up();
      await t.pump();
    }

    testWidgets('each player sees their role only while holding', (t) async {
      final g = WerewolfGame.dealt(['A', 'B', 'C', 'D', 'E'], const [Role.werewolf, Role.seer, Role.doctor, Role.villager, Role.villager]);
      var done = false;
      await pumpReveal(t, g, () => done = true);
      expect(find.text('Pass the phone to A'), findsOneWidget);
      expect(find.text('Werewolf'), findsNothing);
      await t.tap(find.byKey(const Key('ww_im')));
      await t.pump();
      expect(find.text('Werewolf'), findsNothing);
      expect(find.byKey(const Key('ww_got_it')), findsNothing, reason: 'look first');
      await hold(t, () => expect(find.text('Werewolf'), findsOneWidget));
      expect(find.text('Werewolf'), findsNothing, reason: 'hidden again after letting go');
      await t.tap(find.byKey(const Key('ww_got_it')));
      await t.pump();
      expect(find.text('Pass the phone to B'), findsOneWidget);
      for (final (name, role) in [('B', 'Seer'), ('C', 'Doctor'), ('D', 'Villager'), ('E', 'Villager')]) {
        expect(find.text('Pass the phone to $name'), findsOneWidget);
        await t.tap(find.byKey(const Key('ww_im')));
        await t.pump();
        await hold(t, () => expect(find.text(role), findsOneWidget));
        await t.tap(find.byKey(const Key('ww_got_it')));
        await t.pump();
      }
      expect(done, isFalse);
      await t.tap(find.byKey(const Key('ww_back_to_narrator')));
      expect(done, isTrue);
    });

    testWidgets('werewolves see their pack', (t) async {
      final g = WerewolfGame.dealt(['A', 'B', 'C', 'D', 'E'], const [Role.werewolf, Role.werewolf, Role.villager, Role.villager, Role.villager]);
      await pumpReveal(t, g, () {});
      await t.tap(find.byKey(const Key('ww_im')));
      await t.pump();
      await hold(t, () => expect(find.text('Your pack: B'), findsOneWidget));
    });
  });
}
