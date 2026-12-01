import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/werewolf/werewolf_logic.dart';
import 'package:minigame/games/werewolf/werewolf_play.dart';
import 'package:minigame/games/werewolf/werewolf_screen.dart';
import 'package:minigame/games/werewolf/werewolf_setup.dart';
import 'package:minigame/games/werewolf/werewolf_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const names = ['A', 'B', 'C', 'D', 'E', 'F'];
  const v = Role.villager;
  List<(LogKind, int?)> lines(LogBlock b) => [for (final l in b.lines) (l.kind, l.seat)];

  group('Host log', () {
    test('the log records a night', () {
      final g = WerewolfGame.dealt(names.sublist(0, 5), const [Role.werewolf, Role.seer, Role.doctor, v, v]);
      g.chooseNight(3);
      g.chooseNight(4);
      g.chooseNight(0);
      final night = g.log.last;
      expect(night.night, isTrue);
      expect(night.number, 1);
      expect(lines(night), [(LogKind.target, 3), (LogKind.save, 4), (LogKind.check, 0), (LogKind.died, 3)]);
      expect(night.lines[2].sawWolf, isTrue);
    });

    test('a saved night logs nobody died', () {
      final g = WerewolfGame.dealt(names.sublist(0, 5), const [Role.werewolf, Role.seer, Role.doctor, v, v]);
      g.chooseNight(3);
      g.chooseNight(3);
      g.chooseNight(4);
      expect(lines(g.log.last).last, (LogKind.nobodyDied, null));
    });

    test('the log skips steps nobody took', () {
      final g = WerewolfGame.dealt(names.sublist(0, 5), const [Role.werewolf, Role.seer, Role.doctor, v, v]);
      g.chooseNight(1);
      g.chooseNight(3);
      g.chooseNight(4);
      g.finishMorning();
      g.vote(null);
      g.chooseNight(4);
      g.chooseNight(2);
      g.chooseNight(null); // the dead Seer, pretending
      expect(lines(g.log.last), [(LogKind.target, 4), (LogKind.save, 2), (LogKind.died, 4)]);
    });

    test('the log records the day', () {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, Role.mayor, Role.hunter, v, v]);
      g.chooseNight(4);
      g.chooseNight(4);
      g.finishMorning();
      g.revealMayor();
      g.vote(3); // the Hunter
      g.hunterShoot(0);
      final day = g.log.firstWhere((b) => !b.night);
      expect(day.number, 1);
      expect(lines(day), [(LogKind.mayor, 2), (LogKind.votedOut, 3), (LogKind.hunterShot, 0)]);
    });

    test('the vigilante log shows shots left or a pass', () {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.vigilante, v, v, v, v]);
      g.chooseNight(2);
      g.chooseNight(null);
      expect(lines(g.log.last)[1], (LogKind.pass, null));
      expect(g.log.last.lines[1].shotsLeft, 1);
      g.finishMorning();
      g.vote(null);
      g.chooseNight(3);
      g.chooseNight(4);
      expect(lines(g.log.last)[1], (LogKind.shot, 4));
      expect(g.log.last.lines[1].shotsLeft, 0);
    });
  });

  group('Tie re-vote', () {
    WerewolfGame atDay() {
      final g = WerewolfGame.dealt(names, const [Role.werewolf, Role.doctor, v, v, v, v]);
      g.chooseNight(3);
      g.chooseNight(3);
      g.finishMorning();
      return g;
    }

    test('a re-vote limits the choices to the tied players', () {
      final g = atDay();
      g.startRevote([2, 4]);
      expect(g.revote, [2, 4]);
      expect(g.choices, [2, 4]);
      g.vote(5);
      expect(g.players[5].alive, isTrue, reason: 'not one of the tied');
      g.vote(4);
      expect(g.players[4].alive, isFalse);
      expect(g.revote, isNull);
      expect(g.log.last.night, isTrue, reason: 'next night started');
    });

    test('a second tie means nobody is out', () {
      final g = atDay();
      g.startRevote([2, 4]);
      g.vote(null);
      expect(g.players.every((p) => p.alive), isTrue);
      expect(g.phase, WPhase.night);
      final day = g.log.firstWhere((b) => !b.night);
      expect(day.lines.map((l) => l.kind), [LogKind.revote, LogKind.tie]);
    });

    test('a re-vote needs two tied players', () {
      final g = atDay();
      g.startRevote([2]);
      expect(g.revote, isNull);
      g.startRevote([2, 2]);
      expect(g.revote, isNull);
    });

    test('the re-vote and a tie without one are logged', () {
      final g = atDay();
      g.startRevote([2, 4]);
      g.vote(4);
      final day = g.log.firstWhere((b) => !b.night);
      expect(day.lines.map((l) => l.kind), [LogKind.revote, LogKind.votedOut]);
      expect(day.lines.first.seats, [2, 4]);

      final h = atDay();
      h.tie();
      expect(h.phase, WPhase.night);
      expect(h.log.firstWhere((b) => !b.night).lines.map((l) => l.kind), [LogKind.tie]);
    });

    test('skipping the vote is logged', () {
      final g = atDay();
      g.skipVote();
      expect(g.phase, WPhase.night);
      expect(g.log.firstWhere((b) => !b.night).lines.map((l) => l.kind), [LogKind.skipped]);
    });
  });

  group('Host screens', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> pumpPlay(WidgetTester t, List<Role> roles, {WTheme theme = WTheme.werewolf, WOptions? options}) async {
      final g = WerewolfGame.dealt(names.sublist(0, roles.length), roles);
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: WThemeScope(
            theme: theme,
            child: WerewolfPlay(key: UniqueKey(), game: g, options: options ?? WOptions(), onPlayAgain: () {}, onNewPlayers: () {}),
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

    Future<void> taps(WidgetTester t, List<String> keys) async {
      for (final k in keys) {
        await tapKey(t, k);
      }
    }

    /// Wolves [werewolf, doctor, ...]: a quiet night 1 (both pick D) to the talk screen.
    Future<void> quietNightToTalk(WidgetTester t) =>
        taps(t, ['ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_3', 'ww_next', 'ww_next', 'ww_next']);

    testWidgets('two deaths read "were killed"', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.vigilante, v, v, v, v], theme: WTheme.mafia);
      await taps(t, ['ww_next', 'ww_pick_2', 'ww_next', 'ww_pick_3', 'ww_next', 'ww_next']);
      expect(find.textContaining('Last night, C and D were killed.'), findsOneWidget);
    });

    testWidgets('the silence reminder stays all day', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.silencer, v, v, v, v], theme: WTheme.mafia);
      await taps(t, ['ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_2', 'ww_next', 'ww_next', 'ww_next']);
      expect(find.text('🤐 C may not speak today.'), findsOneWidget, reason: 'talk');
      await tapKey(t, 'ww_skip_talk');
      expect(find.text('🤐 C may not speak today.'), findsOneWidget, reason: 'vote');
    });

    testWidgets('Mafia announces its roles, Werewolf does not by default', (t) async {
      await pumpPlay(t, const [Role.godfather, Role.seer, Role.doctor, v, v], theme: WTheme.mafia, options: WOptions()..announceRoles = true);
      expect(find.text('"This game has: 🎩 Godfather, 🔍 Detective, 🩺 Doctor and 2 🧑 Civilians."'), findsOneWidget);
      await tapKey(t, 'ww_next');
      expect(find.text('"Everyone, close your eyes."'), findsOneWidget);

      await pumpPlay(t, const [Role.werewolf, Role.seer, Role.doctor, v, v]);
      expect(find.text('"Everyone, close your eyes."'), findsOneWidget);

      final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
      for (final (theme, on) in [(WTheme.mafia, true), (WTheme.werewolf, false)]) {
        await t.pumpWidget(Container());
        await t.pumpWidget(MaterialApp(home: WerewolfScreen(theme: theme)));
        await t.pump(const Duration(milliseconds: 300));
        await t.scrollUntilVisible(find.byKey(const Key('ww_announce_toggle')), 300, scrollable: list);
        expect(t.widget<SwitchListTile>(find.byKey(const Key('ww_announce_toggle'))).value, on, reason: theme.title);
      }
    });

    testWidgets('a tie can go to a re-vote', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, v, v, v, v]);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_tie', 'ww_tied_2', 'ww_tied_4', 'ww_revote']);
      expect(find.byKey(const Key('ww_pick_2')), findsOneWidget);
      expect(find.byKey(const Key('ww_pick_4')), findsOneWidget);
      expect(find.byKey(const Key('ww_pick_5')), findsNothing);
      await taps(t, ['ww_pick_4', 'ww_words_skip']);
      expect(find.textContaining('E was voted out.'), findsOneWidget);
    });

    testWidgets('a second tie means nobody is out', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, v, v, v, v]);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_tie', 'ww_tied_2', 'ww_tied_4', 'ww_revote', 'ww_still_tie']);
      expect(find.text('"Still a tie, so nobody is voted out today."'), findsOneWidget);
    });

    testWidgets('a re-vote needs two tied players', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, v, v, v, v]);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_tie', 'ww_tied_2']);
      expect(t.widget<ButtonStyleButton>(find.byKey(const Key('ww_revote'))).onPressed, isNull);
    });

    testWidgets('the re-vote shows the Mayor', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, Role.mayor, v, v, v]);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_tie', 'ww_tied_2', 'ww_tied_4', 'ww_revote']);
      expect(find.byKey(const Key('ww_mayor')), findsOneWidget, reason: 'can still reveal');
      await tapKey(t, 'ww_mayor');
      expect(find.text('👑 C is the Mayor: their hand counts as two.'), findsOneWidget);
    });

    testWidgets('a tie tapped by mistake can go back to the vote', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, v, v, v, v]);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_tie', 'ww_tied_2', 'ww_tie_back']);
      expect(find.byKey(const Key('ww_tie')), findsOneWidget);
      await tapKey(t, 'ww_tie');
      expect(t.widget<ButtonStyleButton>(find.byKey(const Key('ww_revote'))).onPressed, isNull, reason: 'picks cleared');
    });

    testWidgets('nobody out from the tie picker is a tie', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, v, v, v, v]);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_tie', 'ww_no_one']);
      expect(find.text('"It\'s a tie, so nobody is voted out today."'), findsOneWidget);
    });

    testWidgets('last words come before the role, and can be skipped', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, v, v, v, v]);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_pick_2']);
      expect(find.text('"C, any last words?"'), findsOneWidget);
      expect(find.textContaining('Villager'), findsNothing, reason: 'role still hidden');
      expect(find.text('0:30'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
      expect(find.text('0:20'), findsOneWidget);
      await tapKey(t, 'ww_words_more');
      expect(find.text('0:30'), findsOneWidget);
      await tapKey(t, 'ww_words_skip');
      expect(find.textContaining('C was voted out. They were the'), findsOneWidget);
    });

    testWidgets('last words end by themselves when time runs out', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, v, v, v, v], options: WOptions()..lastWords = 15);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_pick_2']);
      expect(find.text('0:15'), findsOneWidget);
      await t.pump(const Duration(seconds: 16));
      expect(find.textContaining('C was voted out.'), findsOneWidget);
    });

    testWidgets('last words come before the Hunter shoots', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, Role.hunter, v, v, v]);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_pick_2']);
      expect(find.text('"C, any last words?"'), findsOneWidget);
      await taps(t, ['ww_words_skip', 'ww_next']);
      expect(find.textContaining('Hunter, choose who to shoot'), findsOneWidget);
    });

    testWidgets('last words can be turned off', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.doctor, v, v, v, v], options: WOptions()..lastWords = 0);
      await quietNightToTalk(t);
      await taps(t, ['ww_skip_talk', 'ww_pick_2']);
      expect(find.textContaining('C was voted out.'), findsOneWidget);
    });

    testWidgets('setup offers last words Off, 15, 30 or 60 seconds', (t) async {
      final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
      await t.pumpWidget(const MaterialApp(home: WerewolfScreen()));
      await t.pump(const Duration(milliseconds: 300));
      await t.scrollUntilVisible(find.byKey(const Key('ww_words_plus')), 300, scrollable: list);
      await t.ensureVisible(find.byKey(const Key('ww_words_plus')));
      await t.pump();
      expect(find.text('30 s'), findsOneWidget);
      await t.tap(find.byKey(const Key('ww_words_plus')));
      await t.pump();
      expect(find.text('60 s'), findsOneWidget);
      for (final label in ['30 s', '15 s', 'Off']) {
        await t.tap(find.byKey(const Key('ww_words_minus')));
        await t.pump();
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('the notebook shows the night log in Mafia words', (t) async {
      await pumpPlay(t, const [Role.werewolf, Role.seer, Role.doctor, v, v], theme: WTheme.mafia);
      await taps(t, ['ww_next', 'ww_pick_3', 'ww_next', 'ww_pick_4', 'ww_next', 'ww_pick_0', 'ww_next', 'ww_next', 'ww_next']);
      await tapKey(t, 'ww_notebook');
      await t.pump(const Duration(milliseconds: 500));
      final sheet = find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first;
      await t.scrollUntilVisible(find.byKey(const Key('ww_log')), 300, scrollable: sheet);
      await t.scrollUntilVisible(find.text('💀 D died'), 200, scrollable: sheet);
      expect(find.text('Night 1'), findsOneWidget);
      expect(find.text('Mafia → D'), findsOneWidget);
      expect(find.text('Doctor → E'), findsOneWidget);
      expect(find.text('Detective → A: 👍 Mafia'), findsOneWidget);
      expect(find.textContaining(RegExp(r'wolf|village|seer|narrator', caseSensitive: false)), findsNothing);
    });
  });
}
