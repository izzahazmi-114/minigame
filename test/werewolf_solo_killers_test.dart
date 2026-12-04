import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';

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
}
