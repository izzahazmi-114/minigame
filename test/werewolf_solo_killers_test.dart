import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_save.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Solo killers setup', () {
    test('roles and teams', () {
      expect(Role.whiteWerewolf.title, 'White Werewolf');
      expect(Role.serialKiller.title, 'Serial Killer');
      expect(Role.whiteWerewolf.power,
          'You kill with the werewolves each night. Every second night you may also kill one of them. You win alone.');
      expect(Role.serialKiller.power,
          "Each night, kill anyone you like. The werewolves can't kill you. You win alone.");
      expect(Role.whiteWerewolf.team, Team.wolves);
      expect(Role.serialKiller.team, Team.solo);
    });

    test('setup deals them when on', () {
      final roles = (RoleSetup()
            ..wolves = 2
            ..whiteWerewolf = true
            ..serialKiller = true)
          .roles(8);
      expect(roles.length, 8);
      expect(roles.where((r) => r == Role.whiteWerewolf).length, 1);
      expect(roles.where((r) => r == Role.serialKiller).length, 1);
      expect(roles.where((r) => r == Role.werewolf).length, 1);
      final off = RoleSetup();
      expect(off.whiteWerewolf, isFalse);
      expect(off.serialKiller, isFalse);
      expect(off.roles(8), isNot(contains(Role.whiteWerewolf)));
      expect(off.roles(8), isNot(contains(Role.serialKiller)));
    });

    test('the White Werewolf has its own Werewolf card', () {
      expect(WTheme.werewolf.roleArt(Role.whiteWerewolf), 'assets/werewolf/white_werewolf.png');
      expect(File('assets/werewolf/white_werewolf.png').existsSync(), isTrue);
    });

    test('the Serial Killer has its own Werewolf card', () {
      expect(WTheme.werewolf.roleArt(Role.serialKiller), 'assets/werewolf/serial_killer.png');
      expect(File('assets/werewolf/serial_killer.png').existsSync(), isTrue);
    });

    test('the White Werewolf needs 2 werewolves', () {
      final s = RoleSetup()
        ..wolves = 1
        ..whiteWerewolf = true;
      expect(s.problem(6), 'The White Werewolf needs at least 2 werewolves.');
      s.wolves = 2;
      expect(s.problem(6), isNull);
    });

    test('old setups load with both off', () {
      final old = RoleSetup().toJson()
        ..remove('whiteWerewolf')
        ..remove('serialKiller');
      final loaded = RoleSetup.fromJson(old);
      expect(loaded.whiteWerewolf, isFalse);
      expect(loaded.serialKiller, isFalse);
      final on = RoleSetup.fromJson((RoleSetup()
            ..wolves = 2
            ..whiteWerewolf = true
            ..serialKiller = true)
          .toJson());
      expect(on.whiteWerewolf, isTrue);
      expect(on.serialKiller, isTrue);
    });
  });

  group('Solo killers at night', () {
    const names = ['A', 'B', 'C', 'D', 'E', 'F', 'G'];
    const w = Role.werewolf, ww = Role.whiteWerewolf, sk = Role.serialKiller, v = Role.villager;
    // Seats: 0 werewolf, 1 White Werewolf, 2 Serial Killer, 3 Doctor, 4 Seer, 5–6 villagers.
    WerewolfGame game() => WerewolfGame.dealt(names, const [w, ww, sk, Role.doctor, Role.seer, v, v]);

    /// Plays one night with [picks] per step (missing steps pick the first
    /// choice); returns the steps called, in order.
    List<NightStep> night(WerewolfGame g, Map<NightStep, int?> picks) {
      final called = <NightStep>[];
      while (g.phase == WPhase.night) {
        final step = g.step!;
        called.add(step);
        expect(g.apply(Tap.night(step, picks.containsKey(step) ? picks[step] : g.choices.first)), isTrue,
            reason: '$step');
      }
      return called;
    }

    /// Morning news, then nobody voted out, then the next night.
    void toNextNight(WerewolfGame g) {
      g.apply(const Tap.morning());
      g.apply(const Tap.vote(null));
    }

    test('odd nights skip the White Werewolf; even nights call it after the pack', () {
      final g = game();
      expect(night(g, {NightStep.wolves: 5, NightStep.serialKiller: 6, NightStep.doctor: 5}),
          [NightStep.wolves, NightStep.serialKiller, NightStep.doctor, NightStep.seer]);
      toNextNight(g);
      expect(g.night, 2);
      expect(night(g, {NightStep.wolves: 5, NightStep.whiteWolf: null, NightStep.doctor: 5}),
          [NightStep.wolves, NightStep.whiteWolf, NightStep.serialKiller, NightStep.doctor, NightStep.seer]);
    });

    test('the White Werewolf may pass or kill another werewolf only', () {
      final g = game();
      night(g, {NightStep.wolves: 5, NightStep.serialKiller: 6, NightStep.doctor: 5});
      toNextNight(g);
      g.chooseNight(5);
      expect(g.step, NightStep.whiteWolf);
      expect(g.choices, [0]);
      expect(g.stepCanPass, isTrue);
      expect(g.chooseNight(null), isTrue);
      expect(g.log.last.lines.any((l) => l.kind == LogKind.whitePass), isTrue);

      final h = game();
      night(h, {NightStep.wolves: 5, NightStep.serialKiller: 6, NightStep.doctor: 5});
      toNextNight(h);
      night(h, {NightStep.wolves: 4, NightStep.whiteWolf: 0, NightStep.serialKiller: 5, NightStep.doctor: 4});
      expect(h.players[0].alive, isFalse);
      expect(h.lastDeaths, containsAll([0, 5]));
      expect(h.log.last.lines.any((l) => l.kind == LogKind.whiteKill && l.seat == 0), isTrue);
    });

    test('the werewolves cannot kill the Serial Killer', () {
      final g = game();
      expect(g.choices, contains(2), reason: 'the pack may still pick it');
      night(g, {NightStep.wolves: 2, NightStep.serialKiller: 5, NightStep.doctor: 5});
      expect(g.lastDeaths, isEmpty);
      expect(g.players[2].alive, isTrue);
      expect(g.log.last.lines.any((l) => l.kind == LogKind.nobodyDied), isTrue);
    });

    test('the Serial Killer kills anyone; the Doctor can save from it', () {
      final g = game();
      expect(g.choices, isNot(contains(0)));
      night(g, {NightStep.wolves: 5, NightStep.serialKiller: 0, NightStep.doctor: 5});
      expect(g.lastDeaths, [0]);
      expect(g.log.last.lines.any((l) => l.kind == LogKind.killerKill && l.seat == 0), isTrue);

      final h = game();
      night(h, {NightStep.wolves: 5, NightStep.serialKiller: 6, NightStep.doctor: 6});
      expect(h.lastDeaths, [5]);
      expect(h.players[6].alive, isTrue);
    });

    test('the Serial Killer may not pick itself', () {
      final g = game();
      g.chooseNight(5);
      expect(g.step, NightStep.serialKiller);
      expect(g.choices, isNot(contains(2)));
      expect(g.stepCanPass, isFalse);
      expect(g.chooseNight(null), isFalse);
    });

    test('the Seer sees the White Werewolf as a werewolf and the Serial Killer as not', () {
      final g = game();
      night(g, {NightStep.wolves: 5, NightStep.serialKiller: 6, NightStep.doctor: 5, NightStep.seer: 1});
      expect(g.seerSawWolf, isTrue);
      final h = game();
      night(h, {NightStep.wolves: 5, NightStep.serialKiller: 6, NightStep.doctor: 5, NightStep.seer: 2});
      expect(h.seerSawWolf, isFalse);
    });

    test('a night with only werewolves left does not freeze', () {
      for (final skip in [false, true]) {
        // 0 werewolf, 1 White Werewolf, 2 Doctor, 3–4 villagers.
        final g = WerewolfGame.dealt(
            const ['A', 'B', 'C', 'D', 'E'], const [w, ww, Role.doctor, v, v],
            skipDeadRoles: skip);
        night(g, {NightStep.wolves: 3, NightStep.doctor: 3});
        g.finishMorning();
        for (final i in [2, 3, 4]) {
          g.players[i].alive = false;
        }
        g.vote(null);
        expect(g.phase, WPhase.night);
        if (!skip) {
          expect(g.step, NightStep.wolves);
          expect(g.choices, isEmpty);
          expect(g.stepNoTargets, isTrue);
          expect(g.chooseNight(null), isTrue);
        }
        expect(g.step, NightStep.whiteWolf, reason: 'skipDeadRoles $skip');
        expect(g.chooseNight(null), isTrue);
        while (g.phase == WPhase.night) {
          expect(g.chooseNight(null), isTrue);
        }
        expect(g.phase, WPhase.morning);
      }
    });

    test('a White Werewolf with no werewolves left to kill pretends, like a dead role', () {
      // 0 werewolf, 1 White Werewolf, 2 Doctor, 3–4 villagers.
      final g = WerewolfGame.dealt(const ['A', 'B', 'C', 'D', 'E'], const [w, ww, Role.doctor, v, v]);
      night(g, {NightStep.wolves: 3, NightStep.doctor: 3});
      g.finishMorning();
      g.players[0].alive = false;
      g.vote(null);
      g.chooseNight(3);
      expect(g.step, NightStep.whiteWolf);
      expect(g.choices, isEmpty);
      expect(g.stepNoTargets, isTrue);
      expect(g.chooseNight(null), isTrue);
    });

    test('undo across the new steps rebuilds the same game', () {
      final g = game();
      night(g, {NightStep.wolves: 5, NightStep.serialKiller: 6, NightStep.doctor: 5});
      toNextNight(g);
      for (final pick in [4, null, 0, 4, 3]) {
        g.apply(Tap.night(g.step!, pick));
      }
      expect(g.phase, WPhase.morning);
      final last = g.taps.last;
      final back = g.undone()..apply(last);
      expect(back.lastDeaths, g.lastDeaths);
      expect(back.log.last.lines.length, g.log.last.lines.length);
      expect([for (final p in back.players) p.alive], [for (final p in g.players) p.alive]);
    });
  });

  group('Solo killers win rules', () {
    const d = Role.doctor, v = Role.villager, w = Role.werewolf, ww = Role.whiteWerewolf, sk = Role.serialKiller;
    const hunter = Role.hunter, mayor = Role.mayor;

    /// Deals [roles] (seat 0 the Doctor, seat 1 a villager every killer
    /// aims at and the Doctor saves) and plays a quiet first night to day 1.
    WerewolfGame atDay(List<Role> roles) {
      final g = WerewolfGame.dealt([for (var i = 0; i < roles.length; i++) 'P$i'], roles);
      while (g.phase == WPhase.night) {
        final c = g.choices;
        g.chooseNight(g.step != NightStep.seer && c.contains(1) ? 1 : (c.isEmpty ? null : c.first));
      }
      expect(g.lastDeaths, isEmpty);
      g.finishMorning();
      expect(g.phase, WPhase.day);
      return g;
    }

    /// Marks [dead] dead, then votes out [out] so the win check runs.
    WerewolfGame end(List<Role> roles, List<int> dead, int out) {
      final g = atDay(roles);
      for (final i in dead) {
        g.players[i].alive = false;
      }
      expect(g.vote(out), isTrue);
      return g;
    }

    void goesOn(WerewolfGame g) {
      expect(g.winner, isNull);
      expect(g.phase, isNot(WPhase.over));
    }

    test('the Serial Killer wins against one helpless player', () {
      expect(end(const [d, v, sk, w, v], [0, 1], 3).winner, Winner.serialKiller, reason: 'vs villager');
      expect(end(const [d, v, sk, w, v], [0, 1], 4).winner, Winner.serialKiller, reason: 'vs werewolf');
    });

    test('the Serial Killer against the Hunter or Mayor goes on', () {
      goesOn(end(const [d, v, sk, w, hunter], [0, 1], 3));
      goesOn(end(const [d, v, sk, w, mayor], [0, 1], 3));
    });

    test('the White Werewolf wins against one helpless player, even one werewolf', () {
      expect(end(const [d, v, ww, w, v], [0, 1], 3).winner, Winner.whiteWerewolf, reason: 'vs villager');
      expect(end(const [d, v, ww, w, v], [0, 1], 4).winner, Winner.whiteWerewolf, reason: 'vs werewolf');
    });

    test('the White Werewolf against two werewolves or the Serial Killer goes on', () {
      goesOn(end(const [d, v, ww, w, w, v], [0, 1], 5));
      goesOn(end(const [d, v, ww, w, sk], [0, 1], 3));
    });

    test('the werewolves cannot win while a solo killer lives', () {
      goesOn(end(const [d, v, w, w, sk, v], [0, 1], 5));
      goesOn(end(const [d, v, w, ww, v, v], [0, 1], 5));
    });

    test('the village needs the Serial Killer dead too', () {
      expect(end(const [d, v, w, sk, v, v], [2], 3).winner, Winner.village);
      goesOn(end(const [d, v, w, sk, v], [], 2));
    });

    test('nobody wins when the last two kill each other', () {
      // 0 Doctor, 1 villager, 2 Serial Killer, 3 Hunter; no werewolves.
      final g = atDay(const [d, v, sk, hunter]);
      g.players[0].alive = false;
      g.players[1].alive = false;
      g.vote(null);
      while (g.phase == WPhase.night) {
        g.chooseNight(g.step == NightStep.serialKiller ? 3 : null);
      }
      expect(g.lastDeaths, [3]);
      g.finishMorning();
      expect(g.phase, WPhase.hunter);
      expect(g.hunterShoot(2), isTrue);
      expect(g.winner, Winner.nobody);
      expect(g.phase, WPhase.over);
    });

    test('with both roles off the old wins still happen', () {
      expect(end(const [d, v, w, v, v], [], 2).winner, Winner.village);
      expect(end(const [d, v, w, w, v], [0], 1).winner, Winner.wolves);
    });
  });

  group('Solo killers screens', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    const names = ['A', 'B', 'C', 'D', 'E', 'F'];
    const w = Role.werewolf, v = Role.villager;

    Future<void> tapKey(WidgetTester t, String key) async {
      final f = find.byKey(Key(key));
      if (f.hitTestable().evaluate().isEmpty) {
        await t.scrollUntilVisible(f, 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
        await t.pump(const Duration(seconds: 1));
      }
      await t.tap(f);
      await t.pump(const Duration(milliseconds: 100));
    }

    Future<void> pumpPlay(WidgetTester t, WerewolfGame g, {HostSpot? spot}) async {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WerewolfPlay(game: g, options: WOptions(), spot: spot, onPlayAgain: () {}, onNewPlayers: () {}),
        ),
      ));
      await t.pump();
    }

    /// Night 1 nobody dies (every pick and the Doctor's save on seat 3),
    /// then nobody is voted out: the game is at night 2. Direct calls, so no
    /// taps are recorded (the screen starts fresh here).
    void toNightTwo(WerewolfGame g) {
      while (g.phase == WPhase.night) {
        g.chooseNight(g.choices.contains(3) ? 3 : g.choices.first);
      }
      g.finishMorning();
      g.vote(null);
      expect(g.night, 2);
    }

    testWidgets('Werewolf setup shows both switches; Mafia does not', (t) async {
      final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen()));
      await t.pump(const Duration(milliseconds: 300));
      for (final key in ['ww_toggle_whiteWerewolf', 'ww_toggle_serialKiller']) {
        await t.scrollUntilVisible(find.byKey(Key(key)), 300, scrollable: list);
        expect(t.widget<SwitchListTile>(find.byKey(Key(key))).value, isFalse);
      }
      await t.pumpWidget(Container());
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen(theme: WTheme.mafia)));
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(find.byKey(const Key('ww_start')), 300, scrollable: list);
      expect(find.byKey(const Key('ww_toggle_whiteWerewolf')), findsNothing);
      expect(find.byKey(const Key('ww_toggle_serialKiller')), findsNothing);
    });

    testWidgets("the Serial Killer's night line and picks show", (t) async {
      // 0 werewolf, 1 Serial Killer, 2 Doctor.
      final g = WerewolfGame.dealt(names, const [w, Role.serialKiller, Role.doctor, v, v, v]);
      await pumpPlay(t, g);
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      expect(find.text('"Serial Killer, open your eyes. Choose someone to kill."'), findsOneWidget);
      expect(find.byKey(const Key('ww_pick_1')), findsNothing);
      for (final i in [0, 2, 3, 4, 5]) {
        expect(find.byKey(Key('ww_pick_$i')), findsOneWidget);
      }
      expect(find.byKey(const Key('ww_pass')), findsNothing);
    });

    testWidgets('the White Werewolf can choose no one', (t) async {
      // 0 werewolf, 1 White Werewolf, 2 Doctor.
      final g = WerewolfGame.dealt(names, const [w, Role.whiteWerewolf, Role.doctor, v, v, v]);
      toNightTwo(g);
      await pumpPlay(t, g, spot: const HostSpot(view: HostView.nightIntro, day: 2));
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      expect(find.text('"${WTheme.werewolf.stepLine(NightStep.whiteWolf)}"'), findsOneWidget);
      expect(find.text('No one tonight'), findsOneWidget);
      await tapKey(t, 'ww_pass');
      expect(g.step, NightStep.doctor);
      await tapKey(t, 'ww_notebook');
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(find.text('White Werewolf chose no one'), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('White Werewolf chose no one'), findsOneWidget);
    });

    testWidgets('the end screen names the solo winners', (t) async {
      for (final (winner, line) in [
        (Winner.whiteWerewolf, 'The White Werewolf wins alone!'),
        (Winner.serialKiller, 'The Serial Killer wins!'),
        (Winner.nobody, 'Nobody wins.'),
      ]) {
        final g = WerewolfGame.dealt(names, const [w, Role.whiteWerewolf, Role.serialKiller, v, v, v])
          ..winner = winner
          ..phase = WPhase.over;
        await t.pumpWidget(Container());
        await pumpPlay(t, g, spot: const HostSpot(view: HostView.over, day: 1));
        expect(find.text(line), findsOneWidget, reason: '$winner');
      }
    });

    testWidgets('the White Werewolf with nobody to kill pretends to wait', (t) async {
      // 0 werewolf (dies), 1 White Werewolf, 2 Doctor.
      final g = WerewolfGame.dealt(names, const [w, Role.whiteWerewolf, Role.doctor, v, v, v]);
      toNightTwo(g);
      g.players[0].alive = false;
      await pumpPlay(t, g, spot: const HostSpot(view: HostView.nightIntro, day: 2));
      await tapKey(t, 'ww_next');
      await tapKey(t, 'ww_pick_3');
      await tapKey(t, 'ww_next');
      expect(find.text('"${WTheme.werewolf.stepLine(NightStep.whiteWolf)}"'), findsOneWidget);
      expect(find.byKey(const Key('ww_pretend')), findsOneWidget);
      expect(find.byKey(const Key('ww_pass')), findsNothing);
    });

    testWidgets('the pack turn with no one to kill pretends to wait', (t) async {
      // 0 werewolf, 1 White Werewolf, 2 Doctor; only werewolves left.
      final g = WerewolfGame.dealt(const ['A', 'B', 'C', 'D', 'E'], const [w, Role.whiteWerewolf, Role.doctor, v, v]);
      while (g.phase == WPhase.night) {
        g.chooseNight(3);
      }
      g.finishMorning();
      for (final i in [2, 3, 4]) {
        g.players[i].alive = false;
      }
      g.vote(null);
      await pumpPlay(t, g, spot: const HostSpot(view: HostView.nightIntro, day: 2));
      await tapKey(t, 'ww_next');
      expect(find.text('Only werewolves are left, so there is no one to kill. Pretend to wait so nobody can tell.'),
          findsOneWidget);
      expect(find.byKey(const Key('ww_pretend')), findsOneWidget);
    });
  });
}
