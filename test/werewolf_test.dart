import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_reveal.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_style.dart';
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
      expect((RoleSetup()..wolves = 1).problem(21), isNotNull);
      expect((RoleSetup()..wolves = 3).problem(6), isNotNull);
      expect((RoleSetup()..wolves = 0).problem(6), isNotNull);
      final crowded = RoleSetup()
        ..wolves = 2
        ..hunter = true
        ..tanner = true;
      expect(crowded.problem(5), isNotNull, reason: '2 wolves + 4 specials > 5');
    });

    test('teams and names are the originals', () {
      expect(werewolfRoles.map((r) => r.title), ['Werewolf', 'Seer', 'Doctor', 'Hunter', 'Villager', 'Tanner']);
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
      await t.ensureVisible(find.byKey(const Key('ww_start')));
      await t.pump();
      await t.tap(find.byKey(const Key('ww_start')));
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('setup needs at least 5 unique names', (t) async {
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
      await t.ensureVisible(find.byKey(const Key('ww_wolves_minus')));
      await t.pump();
      await t.tap(find.byKey(const Key('ww_wolves_minus')));
      await t.pump();
      expect(find.text('1 werewolf'), findsOneWidget);
      await addName(t, 'H8');
      await addName(t, 'I9');
      await addName(t, 'J10');
      await t.scrollUntilVisible(find.byKey(const Key('ww_wolves_minus')), 200, scrollable: pageList);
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
      Finder card(Role r) => find.byKey(Key('ww_role_${r.name}'));
      expect(find.text('Pass the phone to A'), findsOneWidget);
      expect(card(Role.werewolf), findsNothing);
      await t.tap(find.byKey(const Key('ww_im')));
      await t.pump();
      expect(card(Role.werewolf), findsNothing);
      expect(find.byKey(const Key('ww_got_it')), findsNothing, reason: 'look first');
      await hold(t, () => expect(card(Role.werewolf), findsOneWidget));
      expect(card(Role.werewolf), findsNothing, reason: 'hidden again after letting go');
      await t.tap(find.byKey(const Key('ww_got_it')));
      await t.pump();
      expect(find.text('Pass the phone to B'), findsOneWidget);
      for (final (name, role) in [('B', Role.seer), ('C', Role.doctor), ('D', Role.villager), ('E', Role.villager)]) {
        expect(find.text('Pass the phone to $name'), findsOneWidget);
        await t.tap(find.byKey(const Key('ww_im')));
        await t.pump();
        await hold(t, () => expect(card(role), findsOneWidget));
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

  group('Werewolf narrator', () {
    const names = ['A', 'B', 'C', 'D', 'E'];
    const roles = [Role.werewolf, Role.seer, Role.doctor, Role.villager, Role.villager];

    Future<void> pumpPlay(WidgetTester t, WerewolfGame g, {WOptions? options, VoidCallback? onPlayAgain}) async {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(body: WerewolfPlay(game: g, options: options ?? WOptions(), onPlayAgain: onPlayAgain ?? () {}, onNewPlayers: () {})),
      ));
      await t.pump();
    }

    Future<void> tapKey(WidgetTester t, String key) async {
      final f = find.byKey(Key(key));
      if (f.hitTestable().evaluate().isEmpty) {
        await t.scrollUntilVisible(f, 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
        await t.pump(const Duration(seconds: 1)); // let the list stop gliding
      }
      await t.tap(f);
      await t.pump(const Duration(milliseconds: 100));
    }

    /// Night 1 from the intro to the start of the day: wolves pick
    /// [kill], the Doctor [save], the Seer [check].
    Future<void> playNight(WidgetTester t, {required int kill, required int save, required int check, bool seerDead = false}) async {
      await tapKey(t, 'ww_next'); // everyone close your eyes
      await tapKey(t, 'ww_pick_$kill');
      await tapKey(t, 'ww_next'); // werewolves close
      await tapKey(t, 'ww_pick_$save');
      await tapKey(t, 'ww_next'); // doctor closes
      if (seerDead) {
        expect(find.byKey(const Key('ww_pretend')), findsOneWidget);
        await t.pump(const Duration(seconds: 9));
        await tapKey(t, 'ww_next');
      } else {
        await tapKey(t, 'ww_pick_$check');
        await tapKey(t, 'ww_next'); // the answer
      }
      await tapKey(t, 'ww_next'); // seer closes
      await tapKey(t, 'ww_next'); // everyone wake up
    }

    testWidgets('a whole game plays through to the village winning', (t) async {
      var again = false;
      await pumpPlay(t, WerewolfGame.dealt(names, roles), onPlayAgain: () => again = true);
      expect(find.text('"Everyone, close your eyes."'), findsOneWidget);
      await tapKey(t, 'ww_next');
      expect(find.byKey(const Key('ww_pick_0')), findsNothing, reason: 'wolves cannot pick a wolf');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_0');
      expect(find.text('👍 Werewolf'), findsOneWidget);
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_next');
      expect(find.text('"Everyone, wake up!"'), findsOneWidget);
      await tapKey(t, 'ww_next');
      expect(find.text('"Nobody died last night!"'), findsOneWidget);
      await tapKey(t, 'ww_next');
      expect(find.byKey(const Key('ww_timer')), findsOneWidget);
      await tapKey(t, 'ww_skip_talk');
      await tapKey(t, 'ww_pick_0');
      await tapKey(t, 'ww_words_skip'); // last words
      expect(find.textContaining('A was voted out'), findsOneWidget);
      await tapKey(t, 'ww_next');
      expect(find.text('The village wins!'), findsOneWidget);
      for (final n in names) {
        expect(find.textContaining(n), findsWidgets);
      }
      await tapKey(t, 'ww_play_again');
      expect(again, isTrue);
    });

    testWidgets('the morning names who died and their role', (t) async {
      await pumpPlay(t, WerewolfGame.dealt(names, roles));
      await playNight(t, kill: 3, save: 2, check: 4);
      expect(find.textContaining('D was killed'), findsOneWidget);
      expect(find.textContaining('Villager'), findsWidgets);
    });

    testWidgets('in secret mode a dead Seer is still called with a countdown', (t) async {
      await pumpPlay(t, WerewolfGame.dealt(names, roles), options: WOptions()..revealOnDeath = false);
      await playNight(t, kill: 1, save: 3, check: 0);
      await tapKey(t, 'ww_next'); // news
      await tapKey(t, 'ww_skip_talk');
      await tapKey(t, 'ww_no_one');
      expect(find.textContaining('Nobody was voted out'), findsOneWidget);
      await tapKey(t, 'ww_next');
      await playNight(t, kill: 4, save: 4, check: 0, seerDead: true);
      expect(find.text('"Everyone, wake up!"'), findsNothing);
    });

    testWidgets('the timer counts down and can be extended', (t) async {
      await pumpPlay(t, WerewolfGame.dealt(names, roles), options: WOptions()..talkMinutes = 1);
      await playNight(t, kill: 3, save: 3, check: 4);
      await tapKey(t, 'ww_next');
      expect(find.text('1:00'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
      expect(find.text('0:50'), findsOneWidget);
      await tapKey(t, 'ww_more_time');
      expect(find.text('1:50'), findsOneWidget);
      await t.pump(const Duration(seconds: 111));
      expect(find.byKey(const Key('ww_no_one')), findsOneWidget, reason: 'time up: vote');
    });

    testWidgets('a Hunter killed at night shoots in the morning', (t) async {
      await pumpPlay(t, WerewolfGame.dealt(names, const [Role.werewolf, Role.seer, Role.doctor, Role.hunter, Role.villager]));
      await playNight(t, kill: 3, save: 2, check: 4);
      await tapKey(t, 'ww_next');
      expect(find.textContaining('Hunter, choose who to shoot'), findsOneWidget);
      await tapKey(t, 'ww_pick_0');
      expect(find.textContaining('A was shot'), findsOneWidget);
      await tapKey(t, 'ww_next');
      expect(find.text('The village wins!'), findsOneWidget);
    });


  });

  group('Werewolf leaving and replaying', () {
    setUp(() => SharedPreferences.setMockInitialValues({
      'werewolf_names': ['Ali', 'Bob', 'Cai', 'Dee', 'Eve'],
    }));

    /// Opens Werewolf as its own page, like the home screen does.
    Future<void> openGame(WidgetTester t) async {
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const WerewolfScreen())),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    Future<void> startGame(WidgetTester t) async {
      final start = find.byKey(const Key('ww_start'));
      await t.scrollUntilVisible(start, 300, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
      await t.ensureVisible(start);
      await t.pump();
      await t.tap(start);
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> pressBack(WidgetTester t) async {
      await t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('back during the role reveal asks first', (t) async {
      await openGame(t);
      await startGame(t);
      expect(find.byType(WerewolfReveal), findsOneWidget);
      await pressBack(t);
      expect(find.text('Quit this game?'), findsOneWidget);
      await t.tap(find.text('Keep playing'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(WerewolfReveal), findsOneWidget);
      await pressBack(t);
      await pressBack(t); // back again closes the question: same as Keep playing
      expect(find.text('Quit this game?'), findsNothing);
      expect(find.byType(WerewolfReveal), findsOneWidget);
    });

    testWidgets('back during the narrator\'s turn asks first, and Quit leaves', (t) async {
      await openGame(t);
      await startGame(t);
      for (var i = 0; i < 5; i++) {
        await t.tap(find.byKey(const Key('ww_im')));
        await t.pump();
        final g = await t.startGesture(t.getCenter(find.byKey(const Key('ww_hold'))));
        await t.pump();
        await g.up();
        await t.pump();
        await t.tap(find.byKey(const Key('ww_got_it')));
        await t.pump();
      }
      await t.tap(find.byKey(const Key('ww_back_to_narrator')));
      await t.pump();
      expect(find.byType(WerewolfPlay), findsOneWidget);
      await pressBack(t);
      expect(find.text('Quit this game?'), findsOneWidget);
      await t.tap(find.text('Quit'));
      await t.pumpAndSettle();
      expect(find.byType(WerewolfScreen), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('setup itself can be left freely', (t) async {
      await openGame(t);
      await pressBack(t);
      await t.pumpAndSettle();
      expect(find.byType(WerewolfScreen), findsNothing);
    });

    testWidgets('new players get the right werewolf count again', (t) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: WerewolfSetup(onStart: (a, b, c) {}, setup: RoleSetup()..wolves = 2))));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('5 players'), findsOneWidget);
      expect(find.text('1 werewolf'), findsOneWidget);
    });
  });

  group('Werewolf dead roles', () {
    const names = ['A', 'B', 'C', 'D', 'E', 'F'];
    const six = [Role.werewolf, Role.seer, Role.doctor, Role.hunter, Role.villager, Role.tanner];

    /// Night 1 kills the Seer (B); then on to night 2's Doctor step.
    WerewolfGame seerKilled({required bool skipDeadRoles}) {
      final g = WerewolfGame.dealt(names, six, skipDeadRoles: skipDeadRoles);
      g.chooseNight(1);
      g.chooseNight(3);
      g.chooseNight(0);
      g.finishMorning();
      g.vote(null);
      g.chooseNight(4);
      g.chooseNight(4);
      return g;
    }

    test('when roles are revealed, a dead role is not called at all', () {
      final g = seerKilled(skipDeadRoles: true);
      expect(g.phase, WPhase.morning, reason: 'the dead Seer is skipped');
    });

    test('when roles are secret, a dead role is still called', () {
      final g = seerKilled(skipDeadRoles: false);
      expect(g.step, NightStep.seer);
      expect(g.stepRoleDead, isTrue);
    });

    test('skipping also works for a dead Doctor in the middle', () {
      final g = WerewolfGame.dealt(names, six, skipDeadRoles: true);
      g.chooseNight(2); // the Doctor is killed
      g.chooseNight(3);
      g.chooseNight(0);
      g.finishMorning();
      g.vote(null);
      g.chooseNight(4);
      expect(g.step, NightStep.seer, reason: 'straight from the wolves to the Seer');
    });

    testWidgets('the screen follows the reveal setting', (t) async {
      SharedPreferences.setMockInitialValues({'werewolf_names': ['Ali', 'Bob', 'Cai', 'Dee', 'Eve']});
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen()));
      await t.pump(const Duration(milliseconds: 300));
      final start = find.byKey(const Key('ww_start'));
      await t.scrollUntilVisible(start, 300, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
      await t.ensureVisible(start);
      await t.pump();
      await t.tap(start);
      await t.pump(const Duration(milliseconds: 300));
      final reveal = t.widget<WerewolfReveal>(find.byType(WerewolfReveal));
      expect(reveal.game.skipDeadRoles, isTrue, reason: 'reveal on by default, so dead roles are skipped');
    });
  });

  group('Werewolf role art', () {
    testWidgets('every role card shows its picture, named for screen readers', (t) async {
      for (final r in werewolfRoles) {
        await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: RoleCard(role: r)))));
        final img = t.widget<Image>(find.byKey(Key('ww_role_${r.name}')));
        expect((img.image as AssetImage).assetName, 'assets/werewolf/${r.name}.png');
        expect(img.semanticLabel, r.title);
        expect(find.text(r.power), findsOneWidget);
      }
    });

    test('every role picture is in the app', () {
      for (final r in werewolfRoles) {
        expect(File('assets/werewolf/${r.name}.png').existsSync(), isTrue, reason: r.name);
      }
      expect(File('pubspec.yaml').readAsStringSync(), contains('assets/werewolf/'));
    });
  });

  group('Werewolf narrator extras', () {
    const names = ['A', 'B', 'C', 'D', 'E'];
    const roles = [Role.werewolf, Role.seer, Role.doctor, Role.villager, Role.villager];

    Future<void> pumpPlay(WidgetTester t, WerewolfGame g) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: WerewolfPlay(game: g, options: WOptions(), onPlayAgain: () {}, onNewPlayers: () {}))));
      await t.pump();
    }

    Future<void> tapKey(WidgetTester t, String key) async {
      await t.tap(find.byKey(Key(key)));
      await t.pump(const Duration(milliseconds: 100));
    }

    testWidgets('the notebook shows every role and who is alive', (t) async {
      await pumpPlay(t, WerewolfGame.dealt(names, roles));
      for (final k in ['ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_2', 'ww_next', 'ww_pick_4', 'ww_next', 'ww_next', 'ww_next']) {
        await tapKey(t, k);
      }
      expect(find.textContaining('D was killed'), findsOneWidget);
      await tapKey(t, 'ww_notebook');
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text("Narrator's notebook"), findsOneWidget);
      for (final (i, r) in roles.indexed) {
        expect(find.byKey(Key('ww_note_$i')), findsOneWidget);
        expect(find.descendant(of: find.byKey(Key('ww_note_$i')), matching: find.text(r.title)), findsOneWidget);
      }
      expect(find.descendant(of: find.byKey(const Key('ww_note_3')), matching: find.text('Dead')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('ww_note_4')), matching: find.text('Alive')), findsOneWidget);
    });

    testWidgets('the voted-out card still says it is day 1', (t) async {
      await pumpPlay(t, WerewolfGame.dealt(names, roles));
      for (final k in ['ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_4', 'ww_next', 'ww_next', 'ww_next', 'ww_next', 'ww_skip_talk', 'ww_pick_4', 'ww_words_skip']) {
        await tapKey(t, k);
      }
      expect(find.textContaining('E was voted out'), findsOneWidget);
      expect(find.text('Day 1 · 4 alive'), findsOneWidget);
      await tapKey(t, 'ww_next');
      expect(find.text('Night 2 · 4 alive'), findsOneWidget);
    });

    testWidgets('a blank name gets a message', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(const MaterialApp(home: Scaffold(body: WerewolfSetup(onStart: _ignoreStart))));
      await t.pump(const Duration(milliseconds: 300));
      await t.enterText(find.byKey(const Key('ww_name_field')), '   ');
      await t.tap(find.byKey(const Key('ww_add')));
      await t.pump();
      expect(find.byKey(const Key('ww_name_problem')), findsOneWidget);
      expect(find.text('0 players'), findsOneWidget);
    });
  });
}

void _ignoreStart(List<String> names, RoleSetup setup, WOptions options) {}
