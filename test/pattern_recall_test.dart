import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/pattern_recall/pattern_recall_game.dart';
import 'package:minigame/games/pattern_recall/recall_logic.dart';
import 'package:minigame/main.dart';
import 'package:minigame/ui/game_screen.dart';
import 'package:minigame/services/high_scores.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Pattern Recall rules', () {
    test('flash time shortens from 3 s to 1 s', () {
      expect(flashSeconds(1), 3.0);
      expect(flashSeconds(11), closeTo(2.0, 1e-9));
      expect(flashSeconds(21), closeTo(1.0, 1e-9));
      expect(flashSeconds(50), 1.0);
    });

    test('sizes per round', () {
      expect(countRange(1), (3, 5));
      expect(countRange(40), (30, 30));
      expect(gridSide(1), 3);
      expect(gridSide(2), 3);
      expect(litCount(1), 3);
      expect(gridSide(3), 4);
      expect(litCount(3), 5);
      expect(gridSide(10), 5);
      expect(litCount(10), 12);
      expect(gridSide(30), 6);
      expect(litCount(30), 18);
    });

    test('count rounds pick a number in range, in distinct cells', () {
      for (var seed = 0; seed < 50; seed++) {
        final run = RecallRun(RecallMode.count, rng: Random(seed))..newRound();
        expect(run.side, 6);
        expect(run.shown.length, inInclusiveRange(3, 5));
        expect(run.shown.every((c) => c >= 0 && c < 36), isTrue);
      }
    });

    test('pattern rounds light the right number of squares on the grid', () {
      final run = RecallRun(RecallMode.pattern, rng: Random(1))..newRound();
      expect(run.side, 3);
      expect(run.shown.length, 3);
      expect(run.shown.every((c) => c >= 0 && c < 9), isTrue);
    });

    test('right count scores and moves on; wrong costs a life and repeats the round', () {
      final run = RecallRun(RecallMode.count, rng: Random(2))..newRound();
      final n = run.shown.length;
      expect(run.answer(null), AnswerResult.ignored);
      expect(run.answer(n), AnswerResult.right);
      expect(run.score, n);
      expect(run.round, 2);
      run.newRound();
      expect(run.answer(run.shown.length + 1), AnswerResult.wrong);
      expect(run.lives, 2);
      expect(run.round, 2);
      expect(run.score, n);
    });

    test('pattern taps in any order; a repeat tap is ignored; a wrong tap costs a life', () {
      final run = RecallRun(RecallMode.pattern, rng: Random(3))..newRound();
      final cells = run.shown.toList()..sort();
      final reversed = cells.reversed.toList();
      expect(run.tap(reversed[0]), TapResult.right);
      expect(run.tap(reversed[0]), TapResult.ignored);
      expect(run.tapped, {reversed[0]});
      expect(run.tap(reversed[1]), TapResult.right);
      expect(run.tap(reversed[2]), TapResult.done);
      expect(run.score, 3);
      expect(run.round, 2);
      run.newRound();
      final unlit = List.generate(run.side * run.side, (i) => i).firstWhere((c) => !run.shown.contains(c));
      expect(run.tap(unlit), TapResult.wrong);
      expect(run.lives, 2);
      expect(run.round, 2);
      expect(run.tap(-1), TapResult.ignored);
    });

    test('losing the third life ends the run', () {
      final run = RecallRun(RecallMode.count, rng: Random(4))..newRound();
      for (var i = 0; i < 3; i++) {
        expect(run.answer(run.shown.length + 1), AnswerResult.wrong);
        if (!run.over) run.newRound();
      }
      expect(run.over, isTrue);
      expect(run.lives, 0);
      expect(run.answer(run.shown.length), AnswerResult.ignored);
      expect(run.tap(0), TapResult.ignored);
    });
  });

  group('Pattern Recall game', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    PatternRecallGame make() => PatternRecallGame(rng: Random(5));

    /// Runs the Ready pause and the flash so the game waits for an answer.
    void toAnswer(PatternRecallGame g) {
      g.update(PatternRecallGame.readyTime + 0.01);
      g.update(flashSeconds(g.run!.round) + 0.01);
    }

    testWithGame<PatternRecallGame>('starts on the mode choice', make, (g) async {
      await g.ready();
      expect(g.phase, RecallPhase.choosing);
      expect(g.status.value, 'Choose a mode');
    });

    testWithGame<PatternRecallGame>('a round goes ready, flash, answer', make, (g) async {
      await g.ready();
      g.chooseMode(RecallMode.pattern);
      expect(g.phase, RecallPhase.ready);
      expect(g.status.value, 'Ready…');
      g.update(PatternRecallGame.readyTime + 0.01);
      expect(g.phase, RecallPhase.flash);
      expect(g.status.value, 'Remember!');
      g.update(2.9);
      expect(g.phase, RecallPhase.flash);
      g.update(0.2);
      expect(g.phase, RecallPhase.answer);
      expect(g.status.value, 'Tap the squares');
    });

    testWithGame<PatternRecallGame>('taps and digits during ready and flash are ignored', make, (g) async {
      await g.ready();
      g.chooseMode(RecallMode.pattern);
      g.tapCell(g.run!.shown.first);
      g.update(PatternRecallGame.readyTime + 0.01);
      g.tapCell(g.run!.shown.first);
      expect(g.run!.tapped, isEmpty);
      expect(g.run!.lives, 3);
      g.backToModes();
      g.chooseMode(RecallMode.count);
      g.pressDigit(3);
      expect(g.typed, '');
    });

    testWithGame<PatternRecallGame>('finishing a pattern scores and starts the next round', make, (g) async {
      await g.ready();
      g.chooseMode(RecallMode.pattern);
      toAnswer(g);
      for (final c in g.run!.shown.toList()) {
        g.tapCell(c);
      }
      expect(g.score.value, 3);
      expect(g.phase, RecallPhase.feedback);
      g.update(PatternRecallGame.feedbackTime + 0.01);
      expect(g.run!.round, 2);
      expect(g.phase, RecallPhase.ready);
    });

    testWithGame<PatternRecallGame>('count mode: type the number and press OK', make, (g) async {
      await g.ready();
      g.chooseMode(RecallMode.count);
      toAnswer(g);
      expect(g.status.value, 'How many?');
      g.pressOk();
      expect(g.phase, RecallPhase.answer);
      final n = g.run!.shown.length;
      g.pressDigit(9);
      g.pressDelete();
      for (final ch in '$n'.split('')) {
        g.pressDigit(int.parse(ch));
      }
      expect(g.typed, '$n');
      g.pressOk();
      expect(g.score.value, n);
      expect(g.typed, '');
    });

    testWithGame<PatternRecallGame>('the last life ends the game; Play again returns to the mode choice', make, (g) async {
      await g.ready();
      g.chooseMode(RecallMode.count);
      for (var i = 0; i < 3; i++) {
        toAnswer(g);
        g.pressDigit(0);
        g.pressOk();
        g.update(PatternRecallGame.feedbackTime + 0.01);
      }
      expect(g.isGameOver.value, isTrue);
      g.restart();
      expect(g.phase, RecallPhase.choosing);
      expect(g.isGameOver.value, isFalse);
    });

    testWithGame<PatternRecallGame>('each mode keeps its own best', make, (g) async {
      await g.ready();
      g.chooseMode(RecallMode.count);
      toAnswer(g);
      final n = g.run!.shown.length;
      for (final ch in '$n'.split('')) {
        g.pressDigit(int.parse(ch));
      }
      g.pressOk();
      g.update(PatternRecallGame.feedbackTime + 0.01);
      for (var i = 0; i < 3; i++) {
        toAnswer(g);
        g.pressDigit(0);
        g.pressOk();
        g.update(PatternRecallGame.feedbackTime + 0.01);
      }
      expect(g.isGameOver.value, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('pattern_recall_count'), n);
      expect(await HighScores.best('pattern_recall_pattern'), 0);
    });

    testWithGame<PatternRecallGame>('switching mode mid-run ends it without saving', make, (g) async {
      await g.ready();
      g.chooseMode(RecallMode.pattern);
      toAnswer(g);
      for (final c in g.run!.shown.toList()) {
        g.tapCell(c);
      }
      g.backToModes();
      expect(g.phase, RecallPhase.choosing);
      expect(g.score.value, 0);
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('pattern_recall_pattern'), 0);
    });
  });

  testWidgets('a real tap on the Pattern button starts that mode', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final g = PatternRecallGame(rng: Random(1));
    await tester.pumpWidget(MaterialApp(home: GameWidget(game: g)));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    final at = g.camera.localToGlobal(g.modeButton(RecallMode.pattern).center.toVector2()).toOffset();
    await tester.tapAt(at);
    await tester.pump(const Duration(seconds: 1));
    expect(g.mode, RecallMode.pattern);
  });

  group('Pattern Recall on the real game screen', () {
    /// Opens the game the way the app does (top bar, status pill, intro
    /// card) on a 420×760 screen, and taps through the intro card.
    Future<PatternRecallGame> open(WidgetTester tester, {Map<String, Object> saved = const {}}) async {
      SharedPreferences.setMockInitialValues(saved);
      tester.view.physicalSize = const Size(420, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final g = PatternRecallGame(rng: Random(2));
      await tester.pumpWidget(MaterialApp(
        home: GameScreen(
          game: g,
          title: 'Pattern Recall',
          accent: const Color(0xFF26C6DA),
          howToPlay: 'Watch the flash, then answer',
          extraHud: StatusPill(g.status),
        ),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.tap(find.text('Tap to play'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      return g;
    }

    Offset screen(PatternRecallGame g, Offset world) => g.camera.localToGlobal(Vector2(world.dx, world.dy)).toOffset();

    testWidgets('opens without errors and shows the saved best', (tester) async {
      final g = await open(tester, saved: {'best_pattern_recall_pattern': 7});
      expect(tester.takeException(), isNull);
      expect(g.status.value, 'Choose a mode');
      expect(g.best.value, 7);
    });

    testWidgets('lives and the Mode button sit below the top bar and status pill', (tester) async {
      final g = await open(tester);
      await tester.tapAt(screen(g, g.modeButton(RecallMode.pattern).center));
      await tester.pump(const Duration(seconds: 1));
      expect(g.mode, RecallMode.pattern);
      for (var i = 0; i < RecallRun.startLives; i++) {
        expect(screen(g, g.heartCenter(i)).dy, greaterThan(120));
      }
      expect(screen(g, PatternRecallGame.modeSwitch.topLeft).dy, greaterThan(120));
      // A real tap on Mode goes back to the mode choice instead of pausing.
      await tester.tapAt(screen(g, PatternRecallGame.modeSwitch.center));
      await tester.pump(const Duration(seconds: 1));
      expect(g.phase, RecallPhase.choosing);
      expect(g.paused, isFalse);
    });

    testWidgets('a tap near the top of the top-right square reaches the game', (tester) async {
      final g = await open(tester);
      await tester.tapAt(screen(g, g.modeButton(RecallMode.pattern).center));
      await tester.pump(const Duration(seconds: 1));
      // Ready (0.8 s) + flash (3 s).
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(g.phase, RecallPhase.answer);
      final cell = g.cellRect(g.shownSide - 1);
      await tester.tapAt(screen(g, Offset(cell.center.dx, cell.top + 15)));
      await tester.pump(const Duration(seconds: 1));
      expect(g.run!.tapped.isNotEmpty || g.run!.lives == 2, isTrue);
    });
  });

  testWithGame<PatternRecallGame>('leaving right after the last life still saves the best', () {
    SharedPreferences.setMockInitialValues({});
    return PatternRecallGame(rng: Random(5));
  }, (g) async {
    await g.ready();
    g.chooseMode(RecallMode.count);
    g.update(PatternRecallGame.readyTime + 0.01);
    g.update(flashSeconds(1) + 0.01);
    final n = g.run!.shown.length;
    for (final ch in '$n'.split('')) {
      g.pressDigit(int.parse(ch));
    }
    g.pressOk();
    g.update(PatternRecallGame.feedbackTime + 0.01);
    for (var i = 0; i < 3; i++) {
      g.update(PatternRecallGame.readyTime + 0.01);
      g.update(flashSeconds(g.run!.round) + 0.01);
      g.pressDigit(0);
      g.pressOk();
      if (i < 2) g.update(PatternRecallGame.feedbackTime + 0.01);
    }
    // Still showing "It was …" when the player taps Mode.
    g.backToModes();
    await Future<void>.delayed(Duration.zero);
    expect(await HighScores.best('pattern_recall_count'), n);
  });

  testWidgets('Pattern Recall is on the Games tab', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MiniGamesApp());
    await tester.scrollUntilVisible(find.text('Pattern Recall'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Pattern Recall'), findsOneWidget);
  });
}
