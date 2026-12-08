import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_save.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';

void main() {
  group('Cursed setup', () {
    test('roles and teams', () {
      expect(Role.cursed.title, 'Cursed');
      expect(Role.cursed.team, Team.village);
      expect(Role.cursed.power, "You start as a villager. If the werewolves attack you, you don't die: you join them.");
      expect(WTheme.mafia.roleTitle(Role.cursed), 'Recruit');
      expect(WTheme.mafia.rolePower(Role.cursed), "You start in the town. If the Mafia targets you, you don't die: you join them.");
      expect(WTheme.werewolf.roleEmoji(Role.cursed), '😈');
      expect(WTheme.mafia.roleEmoji(Role.cursed), '🤝');
      expect(WTheme.werewolf.roleArt(Role.cursed), 'assets/werewolf/cursed.png');
      expect(WTheme.mafia.roleArt(Role.cursed), 'assets/mafia/cursed.png');
      for (final f in ['assets/werewolf/cursed.png', 'assets/mafia/cursed.png']) {
        expect(File(f).existsSync(), isTrue, reason: f);
      }
    });

    test('setup deals it when on', () {
      final roles = (RoleSetup()..cursed = true).roles(6);
      expect(roles.length, 6);
      expect(roles.where((r) => r == Role.cursed).length, 1);
      final off = RoleSetup();
      expect(off.cursed, isFalse);
      expect(off.roles(6), isNot(contains(Role.cursed)));
    });

    test('old setups load with it off', () {
      final old = RoleSetup().toJson()..remove('cursed');
      expect(RoleSetup.fromJson(old).cursed, isFalse);
      expect(RoleSetup.fromJson((RoleSetup()..cursed = true).toJson()).cursed, isTrue);
    });

    test('both rule books list it on the village team', () {
      for (final theme in [WTheme.werewolf, WTheme.mafia]) {
        final village = theme.roleGroups.firstWhere((g) => g.$2 == Team.village);
        expect(village.$3, contains(Role.cursed), reason: theme.title);
        expect(theme.roleRules[Role.cursed], isNotEmpty, reason: theme.title);
      }
    });

    testWidgets('both setups show the switch, off', (t) async {
      for (final theme in [WTheme.werewolf, WTheme.mafia]) {
        await t.pumpWidget(Container());
        await t.pumpWidget(MaterialApp(home: WerewolfScreen(theme: theme)));
        await t.pump(const Duration(milliseconds: 300));
        final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
        await t.scrollUntilVisible(find.byKey(const Key('ww_toggle_cursed')), 300, scrollable: list);
        expect(t.widget<SwitchListTile>(find.byKey(const Key('ww_toggle_cursed'))).value, isFalse, reason: theme.title);
      }
    });
  });

  group('Cursed at night', () {
    const names = ['A', 'B', 'C', 'D', 'E', 'F', 'G'];
    const w = Role.werewolf, c = Role.cursed, v = Role.villager;
    // Seats: 0 werewolf, 1 Cursed, 2 Doctor, 3 Seer, 4 Bodyguard, 5–6 villagers.
    WerewolfGame game({Role last = v}) =>
        WerewolfGame.dealt(names, [w, c, Role.doctor, Role.seer, Role.bodyguard, v, last]);

    /// Plays one night with [picks] per step (missing steps pick the first choice).
    void night(WerewolfGame g, Map<NightStep, int?> picks) {
      while (g.phase == WPhase.night) {
        final step = g.step!;
        expect(g.apply(Tap.night(step, picks.containsKey(step) ? picks[step] : g.choices.first)), isTrue,
            reason: '$step');
      }
    }

    void toNextNight(WerewolfGame g) {
      g.apply(const Tap.morning());
      g.apply(const Tap.vote(null));
    }

    test('the bite turns the Cursed', () {
      final g = game();
      night(g, {NightStep.wolves: 1, NightStep.bodyguard: 5, NightStep.doctor: 2, NightStep.seer: 0});
      final p = g.players[1];
      expect(p.alive, isTrue);
      expect(p.turnedNight, 1);
      expect(p.team, Team.wolves);
      expect(g.lastDeaths, isEmpty);
      final kinds = g.log.last.lines.map((l) => l.kind).toList();
      expect(kinds, containsAll([LogKind.turned, LogKind.nobodyDied]));
      expect(g.log.last.lines.firstWhere((l) => l.kind == LogKind.turned).seat, 1);
    });

    test('a Doctor save blocks the turn', () {
      final g = game();
      night(g, {NightStep.wolves: 1, NightStep.bodyguard: 5, NightStep.doctor: 1});
      expect(g.players[1].alive, isTrue);
      expect(g.players[1].turnedNight, isNull);
      expect(g.players[1].team, Team.village);
    });

    test('a Bodyguard guard blocks the turn', () {
      final g = game();
      night(g, {NightStep.wolves: 1, NightStep.bodyguard: 1, NightStep.doctor: 2});
      expect(g.players[4].alive, isFalse);
      expect(g.players[1].alive, isTrue);
      expect(g.players[1].turnedNight, isNull);

      final h = game();
      night(h, {NightStep.wolves: 1, NightStep.bodyguard: 1, NightStep.doctor: 4});
      expect(h.lastDeaths, isEmpty);
      expect(h.players[1].turnedNight, isNull);
    });

    test("another killer's pick kills the Cursed", () {
      final g = game(last: Role.vigilante);
      night(g, {NightStep.wolves: 1, NightStep.bodyguard: 5, NightStep.doctor: 2, NightStep.vigilante: 1});
      expect(g.players[1].alive, isFalse);
      expect(g.players[1].turnedNight, isNull);
    });

    test('voted out unturned, they die as a villager', () {
      final g = game();
      night(g, {NightStep.wolves: 5, NightStep.bodyguard: 5, NightStep.doctor: 2});
      g.apply(const Tap.morning());
      expect(g.apply(const Tap.vote(1)), isTrue);
      expect(g.players[1].alive, isFalse);
      expect(g.players[1].team, Team.village);
    });

    test('after turning they are a wolf everywhere', () {
      final g = game(last: Role.whiteWerewolf);
      night(g, {NightStep.wolves: 1, NightStep.bodyguard: 5, NightStep.doctor: 2, NightStep.seer: 1});
      expect(g.seerSawWolf, isFalse);
      expect(g.players[1].turnedNight, 1);
      toNextNight(g);
      expect(g.step, NightStep.wolves);
      expect(g.choices, isNot(contains(1)));
      expect(g.wolfSeats, contains(1));
      g.chooseNight(5);
      expect(g.step, NightStep.whiteWolf);
      expect(g.choices, contains(1));
      g.chooseNight(null);
      g.chooseNight(3); // Bodyguard
      g.chooseNight(2); // Doctor
      expect(g.step, NightStep.seer);
      g.chooseNight(1);
      expect(g.seerSawWolf, isTrue);
    });

    test('newlyTurned is the next night\'s wolf turn only', () {
      final g = game();
      night(g, {NightStep.wolves: 1, NightStep.bodyguard: 5, NightStep.doctor: 2});
      g.apply(const Tap.morning());
      expect(g.newlyTurned, isNull);
      g.apply(const Tap.vote(null));
      expect(g.step, NightStep.wolves);
      expect(g.newlyTurned, 1);
      g.chooseNight(5);
      expect(g.newlyTurned, isNull);
      night(g, {NightStep.bodyguard: 6, NightStep.doctor: 2});
      toNextNight(g);
      expect(g.step, NightStep.wolves);
      expect(g.newlyTurned, isNull);
    });

    test('a turn that makes the wolves as many wins for them', () {
      final g = WerewolfGame.dealt(const ['A', 'B', 'C', 'D', 'E'], const [w, c, v, v, v]);
      night(g, {NightStep.wolves: 2});
      g.apply(const Tap.morning());
      g.apply(const Tap.vote(3));
      expect(g.winner, isNull);
      night(g, {NightStep.wolves: 1});
      expect(g.players[1].turnedNight, 2);
      g.apply(const Tap.morning());
      expect(g.winner, Winner.wolves);
    });

    test('with dead roles skipped, a turned Cursed keeps the wolf turn; voting them out wins', () {
      final g = WerewolfGame.dealt(const ['A', 'B', 'C', 'D', 'E', 'F'], const [w, c, Role.doctor, v, v, v],
          skipDeadRoles: true);
      night(g, {NightStep.wolves: 1, NightStep.doctor: 2});
      g.apply(const Tap.morning());
      g.apply(const Tap.vote(0));
      expect(g.winner, isNull);
      expect(g.step, NightStep.wolves);
      night(g, {NightStep.wolves: 3, NightStep.doctor: 2});
      g.apply(const Tap.morning());
      g.apply(const Tap.vote(1));
      expect(g.winner, Winner.village);
    });

    test('undo across a turn', () {
      final g = game();
      night(g, {NightStep.wolves: 1, NightStep.bodyguard: 5, NightStep.doctor: 2});
      expect(g.players[1].turnedNight, 1);
      final back = g.undone();
      expect(back.phase, WPhase.night);
      expect(back.players[1].turnedNight, isNull);
      final again = WerewolfGame.replay(names, g.dealtRoles, g.taps);
      expect(again.players[1].turnedNight, 1);
      expect(again.players[1].team, Team.wolves);
    });
  });

  group('Cursed on screen', () {
    const names = ['A', 'B', 'C', 'D', 'E', 'F'];
    const w = Role.werewolf, v = Role.villager;

    /// Night 1: the pack bites B (the Cursed), the Doctor saves C. Ends at
    /// the morning news.
    WerewolfGame bitten() {
      final g = WerewolfGame.dealt(names, const [w, Role.cursed, Role.doctor, v, v, v]);
      g.chooseNight(1);
      g.chooseNight(2);
      expect(g.players[1].turnedNight, 1);
      return g;
    }

    Future<void> pumpPlay(WidgetTester t, WerewolfGame g, HostSpot spot, {WTheme theme = WTheme.werewolf}) async {
      await t.pumpWidget(Container());
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WThemeScope(
            theme: theme,
            child: WerewolfPlay(game: g, options: WOptions(), spot: spot, onPlayAgain: () {}, onNewPlayers: () {}),
          ),
        ),
      ));
      await t.pump();
    }

    testWidgets('the wolf turn tells the narrator to tap them', (t) async {
      for (final (theme, line) in [
        (WTheme.werewolf, "Tap B on the shoulder: they've joined you."),
        (WTheme.mafia, "Tap B on the shoulder: they've joined the Mafia."),
      ]) {
        final g = bitten()
          ..finishMorning()
          ..vote(null);
        await pumpPlay(t, g, const HostSpot(view: HostView.nightStep, day: 2), theme: theme);
        expect(find.byKey(const Key('ww_turned')), findsOneWidget, reason: theme.title);
        expect(find.text(line), findsOneWidget, reason: theme.title);
        g
          ..chooseNight(3)
          ..chooseNight(2)
          ..finishMorning()
          ..vote(null);
        expect(g.step, NightStep.wolves);
        await pumpPlay(t, g, const HostSpot(view: HostView.nightStep, day: 3), theme: theme);
        expect(find.byKey(const Key('ww_turned')), findsNothing, reason: theme.title);
      }
    });

    testWidgets('the reminder shows on a pretend-to-wait wolf turn too', (t) async {
      // 0 White Werewolf, 1 werewolf, 2 Cursed, 3 Hunter, 4 villager.
      final g = WerewolfGame.dealt(const ['A', 'B', 'C', 'D', 'E'], const [Role.whiteWerewolf, w, Role.cursed, Role.hunter, v]);
      g.chooseNight(2);
      expect(g.players[2].turnedNight, 1);
      g
        ..finishMorning()
        ..vote(3)
        ..hunterShoot(4);
      expect(g.winner, isNull);
      expect(g.step, NightStep.wolves);
      expect(g.stepNoTargets, isTrue);
      await pumpPlay(t, g, const HostSpot(view: HostView.nightStep, day: 2));
      expect(find.text("Tap C on the shoulder: they've joined you."), findsOneWidget);
    });

    testWidgets('the morning says nobody died', (t) async {
      await pumpPlay(t, bitten(), const HostSpot(view: HostView.news, day: 1));
      expect(find.text('"Nobody died last night!"'), findsOneWidget);
    });

    testWidgets('the notebook and end screen show the turn', (t) async {
      final g = bitten();
      await pumpPlay(t, g, const HostSpot(view: HostView.news, day: 1));
      await t.tap(find.byKey(const Key('ww_notebook')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Cursed → turned night 1'), findsOneWidget);
      await t.scrollUntilVisible(find.text('😈 B was bitten and turned'), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('😈 B was bitten and turned'), findsOneWidget);

      g
        ..winner = Winner.wolves
        ..phase = WPhase.over;
      await pumpPlay(t, g, const HostSpot(view: HostView.over, day: 1));
      final role = find.text('Cursed → turned night 1');
      expect(role, findsOneWidget);
      expect(t.widget<Text>(role).style!.color, WTheme.werewolf.teamTextColor(Team.wolves));
    });
  });
}
