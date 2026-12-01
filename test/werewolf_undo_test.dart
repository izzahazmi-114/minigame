import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_save.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';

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

  test('setup and options survive json', () {
    final setup = RoleSetup()
      ..wolves = 2
      ..seer = false
      ..doctor = false
      ..hunter = true
      ..tanner = true
      ..godfather = true
      ..silencer = true
      ..vigilante = true
      ..bodyguard = true
      ..mayor = true
      ..vigilanteShots = 3;
    final back = RoleSetup.fromJson(jsonDecode(jsonEncode(setup.toJson())) as Map<String, Object?>);
    expect(back.toJson(), setup.toJson());
    expect(back.wolves, 2);
    expect(back.seer, isFalse);
    expect(back.mayor, isTrue);
    expect(back.vigilanteShots, 3);

    final options = WOptions()
      ..talkMinutes = 4
      ..revealOnDeath = false
      ..announceRoles = true
      ..lastWords = 15;
    final o = WOptions.fromJson(jsonDecode(jsonEncode(options.toJson())) as Map<String, Object?>);
    expect([o.talkMinutes, o.revealOnDeath, o.announceRoles, o.lastWords], [4, false, true, 15]);
  });

  WSave saveOf(WerewolfGame g, {HostSpot? spot}) => WSave(
    names: names,
    roles: g.dealtRoles,
    setup: RoleSetup()..vigilanteShots = 2,
    options: WOptions()..revealOnDeath = false,
    revealing: true,
    revealIndex: 3,
    taps: g.taps,
    spots: [
      for (var i = 0; i < g.taps.length; i++) HostSpot(view: HostView.closeEyes, day: 1, closing: NightStep.values[i % 3]),
    ],
    spot: spot,
  );

  test('a save survives storage', () async {
    SharedPreferences.setMockInitialValues({});
    final g = WerewolfGame.dealt(names, mafia, vigilanteShots: 2);
    for (final t in _mafiaTaps.take(5)) {
      g.apply(t);
    }
    const spot = HostSpot(view: HostView.tiePick, day: 2, tied: [1, 3]);
    final s = saveOf(g, spot: spot);
    await saveWerewolfGame(WTheme.mafia.saveKey, s);
    final loaded = (await loadWerewolfGame('mafia_game'))!;
    expect(state(loaded.game()), state(g));
    expect(loaded.names, names);
    expect(loaded.roles, g.dealtRoles);
    expect(loaded.spots.map((x) => x.view), s.spots.map((x) => x.view));
    expect(loaded.spots.length, 5);
    expect(loaded.spots.last.closing, NightStep.values[4 % 3]);
    expect(loaded.spot!.view, HostView.tiePick);
    expect(loaded.spot!.tied, [1, 3]);
    expect(loaded.revealing, isTrue);
    expect(loaded.revealIndex, 3);
    expect(loaded.options.revealOnDeath, isFalse);
    await clearWerewolfGame('mafia_game');
    expect(await loadWerewolfGame('mafia_game'), isNull);
  });

  test('a save with no spot survives storage', () async {
    SharedPreferences.setMockInitialValues({});
    await saveWerewolfGame('werewolf_game', saveOf(WerewolfGame.dealt(names, wolf)));
    expect((await loadWerewolfGame('werewolf_game'))!.spot, isNull);
  });

  test('the two games keep their saves apart', () {
    expect(WTheme.werewolf.saveKey, 'werewolf_game');
    expect(WTheme.mafia.saveKey, 'mafia_game');
  });

  test('a broken save is ignored and deleted', () async {
    final valid = saveOf(WerewolfGame.dealt(names, wolf)).toJson();
    // Well formed, but fewer roles than players, so the game can't be rebuilt.
    final unreplayable = jsonEncode({...valid, 'roles': (valid['roles']! as List).take(3).toList()});
    // A morning tap can't come first, so replay would drop it.
    final outOfSequence = jsonEncode({
      ...valid,
      'taps': [const Tap.morning().toJson()],
      'spots': [const HostSpot(view: HostView.news, day: 1).toJson()],
    });
    final noSpots = jsonEncode({
      ...valid,
      'taps': [const Tap.night(NightStep.wolves, 6).toJson()],
    });
    // Screens that need something the game doesn't have.
    final oneTap = {
      ...valid,
      'taps': [const Tap.night(NightStep.wolves, 6).toJson()],
      'spots': [const HostSpot(view: HostView.nightStep, day: 1).toJson()],
    };
    final misfits = [
      for (final s in const [
        HostSpot(view: HostView.hunter, day: 1),
        HostSpot(view: HostView.over, day: 1),
        HostSpot(view: HostView.closeEyes, day: 1),
        HostSpot(view: HostView.shot, day: 1),
        HostSpot(view: HostView.lastWords, day: 1),
      ])
        jsonEncode({...oneTap, 'spot': s.toJson()}),
      // Night 1 is over after the morning tap, so no night step is showing.
      jsonEncode({
        ...valid,
        'taps': [
          for (final t in const [Tap.night(NightStep.wolves, 6), Tap.night(NightStep.doctor, 6), Tap.night(NightStep.seer, 0), Tap.morning()]) t.toJson(),
        ],
        'spots': [
          for (var i = 0; i < 3; i++) const HostSpot(view: HostView.nightStep, day: 1).toJson(),
          const HostSpot(view: HostView.news, day: 1).toJson(),
        ],
        'spot': const HostSpot(view: HostView.nightStep, day: 1).toJson(),
      }),
      // An earlier screen, reached by undo, that doesn't fit either.
      jsonEncode({...oneTap, 'spots': [const HostSpot(view: HostView.hunter, day: 1).toJson()]}),
    ];
    for (final text in ['not json', '{"version": 99}', unreplayable, outOfSequence, noSpots, ...misfits]) {
      SharedPreferences.setMockInitialValues({'werewolf_game': text});
      expect(await loadWerewolfGame('werewolf_game'), isNull, reason: text);
      expect((await SharedPreferences.getInstance()).containsKey('werewolf_game'), isFalse, reason: text);
    }
  });

  test('undone with no taps throws', () {
    expect(() => WerewolfGame.dealt(names, wolf).undone(), throwsStateError);
  });

  test('a host spot survives json', () {
    const spots = [
      HostSpot(view: HostView.tiePick, day: 2, tied: [1, 3]),
      HostSpot(view: HostView.closeEyes, day: 1, closing: NightStep.doctor, tieEnd: 'still'),
    ];
    for (final s in spots) {
      final back = HostSpot.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>);
      expect(back.view, s.view);
      expect(back.day, s.day);
      expect(back.tied, s.tied);
      expect(back.tieEnd, s.tieEnd);
      expect(back.closing, s.closing);
    }
  });

  group('Undo on the host screen', () {
    const names = ['A', 'B', 'C', 'D', 'E'];
    const roles = [Role.werewolf, Role.seer, Role.doctor, v, v];
    const w = WTheme.werewolf;
    final wolvesLine = find.text('"${w.stepLine(NightStep.wolves)}"');
    final undo = find.byKey(const Key('ww_undo'));

    /// The game as the screen last reported it.
    late WerewolfGame game;

    Future<void> pumpPlay(WidgetTester t, {List<Role> roles = roles, void Function(WerewolfGame, List<HostSpot>)? report}) async {
      game = WerewolfGame.dealt(names, roles);
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WerewolfPlay(
            game: game,
            options: WOptions(),
            onPlayAgain: () {},
            onNewPlayers: () {},
            onProgress: (g, spots, spot) {
              game = g;
              report?.call(g, spots);
            },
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

    Future<void> tapAll(WidgetTester t, List<String> keys) async {
      for (final k in keys) {
        await tapKey(t, k);
      }
    }

    /// Night 1 with nobody dying, then the morning news, to the day's talk.
    const quietNight = ['ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_4', 'ww_next', 'ww_next', 'ww_next', 'ww_next'];

    testWidgets('undo a wrong night pick', (t) async {
      await pumpPlay(t);
      await tapAll(t, ['ww_next', 'ww_pick_2']);
      expect(find.text('↶ Undo: ${w.stepName(NightStep.wolves)} → C'), findsOneWidget);
      await tapKey(t, 'ww_undo');
      expect(wolvesLine, findsOneWidget);
      expect(find.byKey(const Key('ww_pick_2')), findsOneWidget);
      await tapKey(t, 'ww_pick_3');
      final targets = [for (final b in game.log) for (final l in b.lines) if (l.kind == LogKind.target) l.seat];
      expect(targets, [3]);
    });

    testWidgets('undo jumps over next-only screens', (t) async {
      await pumpPlay(t);
      await tapAll(t, ['ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_2', 'ww_next']);
      expect(find.text('"${w.stepLine(NightStep.seer)}"'), findsOneWidget);
      await tapKey(t, 'ww_undo');
      expect(find.text('"${w.stepLine(NightStep.doctor)}"'), findsOneWidget);
      expect(game.step, NightStep.doctor);
    });

    testWidgets('undo all the way back', (t) async {
      await pumpPlay(t);
      expect(undo, findsNothing);
      await tapAll(t, ['ww_next', 'ww_pick_2']);
      await tapKey(t, 'ww_undo');
      expect(undo, findsNothing);
      expect(wolvesLine, findsOneWidget);
      expect(game.taps, isEmpty);
    });

    testWidgets('undo a re-vote', (t) async {
      await pumpPlay(t);
      await tapAll(t, [...quietNight, 'ww_skip_talk', 'ww_tie', 'ww_tied_1', 'ww_tied_2', 'ww_revote']);
      expect(find.text('↶ Undo: re-vote'), findsOneWidget);
      await tapKey(t, 'ww_undo');
      expect(find.byKey(const Key('ww_revote')), findsOneWidget);
      for (final (s, ticked) in [(0, false), (1, true), (2, true), (3, false)]) {
        expect(
          find.descendant(of: find.byKey(Key('ww_tied_$s')), matching: find.byIcon(ticked ? Icons.check_box : Icons.check_box_outline_blank)),
          findsOneWidget,
          reason: 'seat $s',
        );
      }
      expect(game.revote, isNull);
    });

    testWidgets('undo from game over', (t) async {
      await pumpPlay(t);
      await tapAll(t, [...quietNight, 'ww_skip_talk', 'ww_pick_0', 'ww_words_skip', 'ww_next']);
      expect(find.byKey(const Key('ww_play_again')), findsOneWidget);
      expect(game.winner, Winner.village);
      await t.scrollUntilVisible(undo, 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
      expect(find.text('↶ Undo: vote → A'), findsOneWidget);
      expect(t.getTopLeft(undo).dy, greaterThan(t.getTopLeft(find.byKey(const Key('ww_new_players'))).dy));
      await tapKey(t, 'ww_undo');
      expect(find.byKey(const Key('ww_play_again')), findsNothing);
      expect(find.text('"Raise your hands: who should be voted out?"'), findsOneWidget);
      expect(game.winner, isNull);
    });

    testWidgets('undo a mayor reveal', (t) async {
      await pumpPlay(t, roles: const [Role.werewolf, Role.seer, Role.doctor, Role.mayor, v]);
      await tapAll(t, [...quietNight, 'ww_mayor']);
      expect(find.byKey(const Key('ww_mayor')), findsNothing);
      expect(find.text('↶ Undo: ${w.roleTitle(Role.mayor)} reveal'), findsOneWidget);
      await tapKey(t, 'ww_undo');
      expect(find.byKey(const Key('ww_mayor')), findsOneWidget);
      expect(game.revealedMayor, isNull);
    });

    testWidgets('onProgress reports each tap', (t) async {
      final taps = <int>[];
      await pumpPlay(t, roles: const [Role.werewolf, Role.seer, Role.doctor, Role.mayor, v], report: (g, spots) {
        expect(spots.length, g.taps.length);
        taps.add(g.taps.length);
      });
      await tapAll(t, [...quietNight, 'ww_mayor', 'ww_skip_talk', 'ww_tie', 'ww_tied_1', 'ww_tied_2', 'ww_revote', 'ww_pick_1']);
      // Night picks, morning, mayor, re-vote, vote.
      expect(taps.toSet(), containsAll([1, 2, 3, 4, 5, 6, 7]));
      expect(taps.last, 7);
      await tapKey(t, 'ww_undo');
      expect(taps.last, 6);
    });

    testWidgets('by day the undo label keeps the night secret', (t) async {
      await pumpPlay(t);
      String label() => t.widget<Text>(find.descendant(of: undo, matching: find.byType(Text))).data!;
      final secrets = [
        ...names,
        for (final s in NightStep.values) w.stepName(s),
        for (final r in [Role.werewolf, Role.seer, Role.doctor, Role.bodyguard, Role.silencer, Role.vigilante, Role.godfather]) w.roleTitle(r),
        'no pick',
      ];
      // To the wake screen: the newest tap is still the Seer's.
      await tapAll(t, quietNight.take(8).toList());
      expect(find.text('"Everyone, wake up!"'), findsOneWidget);
      for (final where in ['wake', 'news']) {
        expect(label(), "↶ Undo: last night's pick", reason: where);
        for (final x in secrets) {
          expect(label().contains(x), isFalse, reason: '$where: $x');
        }
        if (where == 'wake') await tapKey(t, 'ww_next');
      }
      expect(find.text('"Nobody died last night!"'), findsOneWidget);
      // Undo still goes back to the Seer's pick, where the full label shows.
      await tapKey(t, 'ww_undo');
      expect(find.text('"${w.stepLine(NightStep.seer)}"'), findsOneWidget);
      expect(label(), '↶ Undo: ${w.stepName(NightStep.doctor)} → D');
    });

    testWidgets('the undo button is small and apart from the vote buttons', (t) async {
      await pumpPlay(t);
      await tapAll(t, [...quietNight, 'ww_skip_talk']);
      await t.scrollUntilVisible(undo, 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
      final skip = find.byKey(const Key('ww_no_one'));
      expect(t.getSize(undo).width, lessThan(t.getSize(skip).width));
      expect(t.getSize(undo).height, lessThan(52));
      expect(t.getTopLeft(undo).dy - t.getBottomLeft(skip).dy, greaterThanOrEqualTo(16));
      expect(t.getCenter(undo).dx, moreOrLessEquals(t.getCenter(skip).dx, epsilon: 1));
    });

    testWidgets('undo a mayor reveal restarts the talk timer', (t) async {
      await pumpPlay(t, roles: const [Role.werewolf, Role.seer, Role.doctor, Role.mayor, v]);
      await tapAll(t, quietNight);
      final timer = find.byKey(const Key('ww_timer'));
      await t.pump(const Duration(seconds: 5));
      await tapKey(t, 'ww_mayor');
      await t.pump(const Duration(seconds: 5));
      expect(t.widget<Text>(timer).data, '2:50');
      await tapKey(t, 'ww_undo');
      expect(t.widget<Text>(timer).data, '3:00');
    });
  });

  group('Resume on the game screen', () {
    setUp(() => SharedPreferences.setMockInitialValues({'werewolf_names': ['Ali', 'Bob', 'Cai', 'Dee', 'Eve']}));

    const w = WTheme.werewolf;
    final resume = find.byKey(const Key('ww_resume'));
    final undo = find.byKey(const Key('ww_undo'));
    final pageList = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

    Future<void> pumpScreen(WidgetTester t, {WTheme theme = w}) async {
      await t.pumpWidget(MaterialApp(home: WerewolfScreen(theme: theme)));
      await t.pump(const Duration(milliseconds: 300));
    }

    /// Closes the app and opens the game again.
    Future<void> reopen(WidgetTester t) async {
      await t.pumpWidget(Container());
      await pumpScreen(t);
    }

    /// Opens the game as its own page, so Quit can leave it.
    Future<void> openPage(WidgetTester t) async {
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const WerewolfScreen())),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    Future<void> pressBack(WidgetTester t) async {
      await t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> tapKey(WidgetTester t, String key) async {
      final f = find.byKey(Key(key));
      if (f.hitTestable().evaluate().isEmpty) {
        await t.scrollUntilVisible(f, 200, scrollable: pageList);
        await t.pump(const Duration(seconds: 1));
      }
      await t.tap(f);
      await t.pump(const Duration(milliseconds: 300));
    }

    Future<void> tapStart(WidgetTester t) async {
      await t.scrollUntilVisible(find.byKey(const Key('ww_start')), 300, scrollable: pageList);
      await tapKey(t, 'ww_start');
    }

    /// The first [count] players look at their roles.
    Future<void> reveal(WidgetTester t, int count) async {
      for (var i = 0; i < count; i++) {
        await t.tap(find.byKey(const Key('ww_im')));
        await t.pump();
        final g = await t.startGesture(t.getCenter(find.byKey(const Key('ww_hold'))));
        await t.pump();
        await g.up();
        await t.pump();
        await t.tap(find.byKey(const Key('ww_got_it')));
        await t.pump();
      }
    }

    /// Starts a game and hands the phone back to the narrator.
    Future<void> startPlaying(WidgetTester t) async {
      await tapStart(t);
      await reveal(t, 5);
      await tapKey(t, 'ww_back_to_narrator');
    }

    /// The game as dealt (the roles never change).
    WerewolfGame dealt(WidgetTester t) => t.widget<WerewolfPlay>(find.byType(WerewolfPlay)).game;

    /// Plays on, every night pick on the same villager so nobody dies, until
    /// [done] or [picks] picks.
    Future<void> playUntil(WidgetTester t, {Finder? done, int? picks}) async {
      final x = dealt(t).players.indexWhere((p) => p.role == Role.villager);
      var n = 0;
      while (n != picks && (done == null || done.evaluate().isEmpty)) {
        if (find.byKey(Key('ww_pick_$x')).evaluate().isNotEmpty) {
          await tapKey(t, 'ww_pick_$x');
          n++;
        } else {
          await tapKey(t, 'ww_next');
        }
      }
    }

    /// What the narrator's screen says.
    List<String?> screen(WidgetTester t) =>
        [for (final x in t.widgetList<Text>(find.descendant(of: find.byType(WerewolfPlay), matching: find.byType(Text)))) x.data];

    testWidgets('resume where the host left off', (t) async {
      await pumpScreen(t);
      expect(resume, findsNothing);
      await startPlaying(t);
      await playUntil(t, picks: 2);
      final before = screen(t);
      await reopen(t);
      expect(find.text('Unfinished game · Night 1 · 5 players'), findsOneWidget);
      await tapKey(t, 'ww_continue');
      expect(screen(t), before);
      expect(undo, findsOneWidget);
      await tapKey(t, 'ww_undo');
      expect(screen(t), isNot(before));
      expect(find.byKey(Key('ww_pick_${dealt(t).players.indexWhere((p) => p.role == Role.villager)}')), findsOneWidget);
    });

    testWidgets('resume in the middle of the reveal', (t) async {
      await pumpScreen(t);
      await tapStart(t);
      await reveal(t, 2);
      await reopen(t);
      expect(find.text('Unfinished game · Roles being dealt · 5 players'), findsOneWidget);
      await tapKey(t, 'ww_continue');
      expect(find.text('Pass the phone to Cai'), findsOneWidget);
    });

    testWidgets('resume on the talk screen restarts the timer', (t) async {
      await pumpScreen(t);
      await startPlaying(t);
      final timer = find.byKey(const Key('ww_timer'));
      await playUntil(t, done: timer);
      await t.pump(const Duration(seconds: 10));
      expect(t.widget<Text>(timer).data, '2:50');
      await reopen(t);
      expect(find.text('Unfinished game · Day 1 · 5 players'), findsOneWidget);
      await tapKey(t, 'ww_continue');
      expect(t.widget<Text>(timer).data, '3:00');
    });

    testWidgets('undo keeps the place inside the full screen', (t) async {
      await pumpScreen(t);
      await startPlaying(t);
      await playUntil(t, picks: 1);
      await tapKey(t, 'ww_next');
      expect(find.text('"${w.stepLine(NightStep.wolves)}"'), findsNothing);
      await tapKey(t, 'ww_undo');
      expect(find.text('"${w.stepLine(NightStep.wolves)}"'), findsOneWidget);
    });

    testWidgets('undo from game over makes back ask again', (t) async {
      await pumpScreen(t);
      await startPlaying(t);
      final wolf = dealt(t).players.indexWhere((p) => p.role == Role.werewolf);
      await playUntil(t, done: find.byKey(const Key('ww_skip_talk')));
      for (final k in ['ww_skip_talk', 'ww_pick_$wolf', 'ww_words_skip', 'ww_next']) {
        await tapKey(t, k);
      }
      expect(find.byKey(const Key('ww_play_again')), findsOneWidget);
      await tapKey(t, 'ww_undo');
      await pressBack(t);
      expect(find.text('Quit this game?'), findsOneWidget);
    });

    testWidgets('leaving a finished game deletes the save', (t) async {
      await openPage(t);
      await startPlaying(t);
      final wolf = dealt(t).players.indexWhere((p) => p.role == Role.werewolf);
      await playUntil(t, done: find.byKey(const Key('ww_skip_talk')));
      for (final k in ['ww_skip_talk', 'ww_pick_$wolf', 'ww_words_skip', 'ww_next']) {
        await tapKey(t, k);
      }
      await pressBack(t);
      await t.pumpAndSettle();
      expect(find.byType(WerewolfScreen), findsNothing);
      await reopen(t);
      expect(resume, findsNothing);
    });

    testWidgets('quit deletes the save', (t) async {
      await openPage(t);
      await tapStart(t);
      await reveal(t, 1);
      await pressBack(t);
      expect(find.text("Everyone will lose their roles and the game can't be continued."), findsOneWidget);
      await t.tap(find.text('Quit'));
      await t.pumpAndSettle();
      expect(find.byType(WerewolfScreen), findsNothing);
      await reopen(t);
      expect(resume, findsNothing);
    });

    testWidgets('start new deletes the save', (t) async {
      await pumpScreen(t);
      await tapStart(t);
      await reveal(t, 1);
      await reopen(t);
      expect(resume, findsOneWidget);
      await tapKey(t, 'ww_start_new');
      expect(resume, findsNothing);
      expect(find.byType(WerewolfSetup), findsOneWidget);
      await reopen(t);
      expect(resume, findsNothing);
    });

    /// The save as stored, or null.
    Future<Map<String, Object?>?> stored() async {
      final text = (await SharedPreferences.getInstance()).getString(w.saveKey);
      return text == null ? null : jsonDecode(text) as Map<String, Object?>;
    }

    /// Plays to the end: the werewolf is voted out on day 1.
    Future<void> playToTheEnd(WidgetTester t) async {
      final wolf = dealt(t).players.indexWhere((p) => p.role == Role.werewolf);
      await playUntil(t, done: find.byKey(const Key('ww_skip_talk')));
      for (final k in ['ww_skip_talk', 'ww_pick_$wolf', 'ww_words_skip', 'ww_next']) {
        await tapKey(t, k);
      }
      expect(find.byKey(const Key('ww_play_again')), findsOneWidget);
    }

    testWidgets('play again replaces the save with the new game', (t) async {
      await pumpScreen(t);
      await startPlaying(t);
      await playToTheEnd(t);
      expect((await stored())!['taps'], isNotEmpty);
      await tapKey(t, 'ww_play_again');
      final s = (await stored())!;
      expect(s['taps'], isEmpty);
      expect(s['revealing'], isTrue);
      expect(s['revealIndex'], 0);
      await reopen(t);
      expect(find.text('Unfinished game · Roles being dealt · 5 players'), findsOneWidget);
    });

    testWidgets('new players deletes the save', (t) async {
      await pumpScreen(t);
      await startPlaying(t);
      await playToTheEnd(t);
      await tapKey(t, 'ww_new_players');
      expect(find.byType(WerewolfSetup), findsOneWidget);
      expect(await stored(), isNull);
      await reopen(t);
      expect(resume, findsNothing);
    });

    testWidgets('undo keeps its place when the screen above rebuilds', (t) async {
      var size = const Size(800, 600);
      late StateSetter rebuild;
      await t.pumpWidget(MaterialApp(
        home: StatefulBuilder(
          builder: (ctx, setState) {
            rebuild = setState;
            return MediaQuery(
              data: MediaQuery.of(ctx).copyWith(size: size),
              // A new widget each time, so the game screen builds again.
              child: WerewolfScreen(theme: w),
            );
          },
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));
      await startPlaying(t);
      await playUntil(t, picks: 2);
      await tapKey(t, 'ww_undo');
      final step = dealt(t).steps[1];
      expect(find.text('"${w.stepLine(step)}"'), findsOneWidget);
      final before = screen(t);
      rebuild(() => size = const Size(700, 900));
      await t.pump(const Duration(milliseconds: 300));
      expect(screen(t), before);
      expect(find.text('"${w.stepLine(step)}"'), findsOneWidget);
    });

    testWidgets('a timer running out while leaving does not save again', (t) async {
      await openPage(t);
      await startPlaying(t);
      final x = dealt(t).players.indexWhere((p) => p.role == Role.villager);
      await playUntil(t, done: find.byKey(const Key('ww_skip_talk')));
      await tapKey(t, 'ww_skip_talk');
      // Voting out a villager: the game goes on, with 30 s of last words.
      await t.tap(find.byKey(Key('ww_pick_$x')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('ww_words_timer')), findsOneWidget);
      await pressBack(t);
      expect(find.text('Quit this game?'), findsOneWidget);
      // 29.9 s in: the last tick is due during the page's closing animation.
      await t.pump(const Duration(milliseconds: 29500));
      await t.tap(find.text('Quit'));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.byType(WerewolfPlay), findsOneWidget, reason: 'still closing');
      await t.pump(const Duration(milliseconds: 100));
      expect(await stored(), isNull);
      await t.pumpAndSettle();
      expect(find.byType(WerewolfScreen), findsNothing);
      expect(await stored(), isNull);
    });

    testWidgets('Mafia has its own save', (t) async {
      await pumpScreen(t);
      await tapStart(t);
      await t.pumpWidget(Container());
      await pumpScreen(t, theme: WTheme.mafia);
      expect(resume, findsNothing);
      await reopen(t);
      expect(resume, findsOneWidget);
    });
  });
}
