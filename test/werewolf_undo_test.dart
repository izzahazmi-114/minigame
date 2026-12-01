import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';

const v = Role.villager;

/// Everything a replay must reproduce, as one string.
String state(WerewolfGame g) => [
  [for (final p in g.players) p.alive],
  g.phase, g.step, g.night, g.shotsLeft, g.silenced, g.revealedMayor, g.canRevealMayor,
  g.hunter, g.winner, g.revote, g.lastDeaths, g.seerSawWolf,
  for (final b in g.log)
    '${b.night}/${b.number}: ${[for (final l in b.lines) '${l.kind}/${l.seat}/${l.seats}/${l.sawWolf}/${l.shotsLeft}']}',
].join('|');

const _mafiaTaps = [
  Tap.night(NightStep.wolves, 6),
  Tap.night(NightStep.silencer, 7),
  Tap.night(NightStep.bodyguard, 6),
  Tap.night(NightStep.doctor, 3),
  Tap.night(NightStep.seer, 0),
  Tap.night(NightStep.vigilante, null),
  Tap.morning(),
  Tap.revote([6, 7]),
  Tap.vote(7),
  Tap.night(NightStep.wolves, 6),
  Tap.night(NightStep.silencer, 4),
  Tap.night(NightStep.bodyguard, null),
  Tap.night(NightStep.doctor, 5),
  Tap.night(NightStep.seer, 1),
  Tap.night(NightStep.vigilante, null),
  Tap.morning(),
  Tap.tie(),
  Tap.night(NightStep.wolves, 4),
  Tap.night(NightStep.silencer, 5),
  Tap.night(NightStep.bodyguard, null),
  Tap.night(NightStep.doctor, 4),
  Tap.night(NightStep.seer, 0),
  Tap.night(NightStep.vigilante, 3),
  Tap.morning(),
];

const _wolfTaps = [
  Tap.night(NightStep.wolves, 6),
  Tap.night(NightStep.doctor, 6),
  Tap.night(NightStep.seer, 0),
  Tap.morning(),
  Tap.mayor(),
  Tap.revote([6, 7]),
  Tap.tie(),
  Tap.night(NightStep.wolves, 6),
  Tap.night(NightStep.doctor, 2),
  Tap.night(NightStep.seer, 5),
  Tap.morning(),
  Tap.vote(7),
  Tap.night(NightStep.wolves, 3),
  Tap.night(NightStep.doctor, 2),
  Tap.night(NightStep.seer, 0),
  Tap.morning(),
  Tap.hunter(0),
];

void main() {
  final names = [for (var i = 0; i < 8; i++) 'P$i'];
  final mafia = [Role.godfather, Role.silencer, Role.bodyguard, Role.doctor, Role.seer, Role.vigilante, v, v];
  final wolf = [Role.werewolf, Role.seer, Role.doctor, Role.hunter, Role.mayor, Role.tanner, v, v];

  final games = {
    'mafia': (roles: mafia, shots: 2, taps: _mafiaTaps),
    'werewolf': (roles: wolf, shots: 1, taps: _wolfTaps),
  };

  for (final e in games.entries) {
    final c = e.value;
    test('replay rebuilds the same game (${e.key})', () {
      final g = WerewolfGame.dealt(names, c.roles, vigilanteShots: c.shots);
      for (final t in c.taps) {
        expect(g.apply(t), isTrue);
        final copy = WerewolfGame.replay(names, g.dealtRoles, g.taps, vigilanteShots: c.shots);
        expect(state(copy), state(g));
      }
      expect(g.phase, isNot(WPhase.night));
    });

    test('undone is the game one tap earlier (${e.key})', () {
      final g = WerewolfGame.dealt(names, c.roles, vigilanteShots: c.shots);
      var before = state(g);
      for (final t in c.taps) {
        g.apply(t);
        final back = g.undone();
        expect(state(back), before);
        expect(back.taps.length, g.taps.length - 1);
        before = state(g);
      }
    });
  }

  test('ignored taps are not recorded', () {
    final g = WerewolfGame.dealt(names, wolf);
    expect(g.apply(const Tap.vote(0)), isFalse);
    expect(g.apply(const Tap.night(NightStep.seer, 1)), isFalse);
    expect(g.apply(const Tap.hunter(1)), isFalse);
    expect(g.taps, isEmpty);
  });

  test('undo a mayor reveal', () {
    final g = WerewolfGame.dealt(names, wolf);
    for (final t in _wolfTaps.take(4)) {
      g.apply(t);
    }
    expect(g.apply(const Tap.mayor()), isTrue);
    expect(g.revealedMayor, 4);
    final back = g.undone();
    expect(back.canRevealMayor, isTrue);
    expect(back.revealedMayor, isNull);
  });

  test('taps survive json', () {
    const all = [
      Tap.night(NightStep.vigilante, 3),
      Tap.night(NightStep.bodyguard, null),
      Tap.morning(),
      Tap.hunter(2),
      Tap.vote(5),
      Tap.vote(null),
      Tap.revote([1, 4]),
      Tap.tie(),
      Tap.mayor(),
    ];
    for (final t in all) {
      final back = Tap.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, Object?>);
      expect(back.kind, t.kind);
      expect(back.step, t.step);
      expect(back.seat, t.seat);
      expect(back.seats, t.seats);
    }
  });

  test('undone with no taps throws', () {
    expect(() => WerewolfGame.dealt(names, wolf).undone(), throwsStateError);
  });
}
