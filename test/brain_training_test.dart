import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/colour_trap/colour_trap_game.dart';
import 'package:minigame/games/colour_trap/colour_trap_logic.dart';
import 'package:minigame/games/n_back/n_back_game.dart';
import 'package:minigame/games/n_back/n_back_logic.dart';
import 'package:minigame/games/water_jugs/water_jugs_game.dart';
import 'package:minigame/games/water_jugs/water_jugs_logic.dart';
import 'package:minigame/main.dart';
import 'package:minigame/services/high_scores.dart';
import 'package:minigame/shared/mini_game.dart';
import 'package:minigame/ui/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Colour Trap rules', () {
    test('the right answer is the ink, or the word when the rule says so', () {
      const ink = TrapCard(TrapColour.red, TrapColour.blue, TrapRule.ink);
      const word = TrapCard(TrapColour.red, TrapColour.blue, TrapRule.word);
      expect(ink.answer, TrapColour.blue);
      expect(word.answer, TrapColour.red);
    });

    test('right answers score and build a streak; a wrong one breaks it', () {
      final t = ColourTrap(rng: Random(1));
      expect(t.points, 10);
      expect(t.answer(t.card.answer), TrapResult.correct);
      expect(t.streak, 1);
      t.next();
      final wrong = t.buttons.firstWhere((c) => c != t.card.answer);
      expect(t.answer(wrong), TrapResult.wrong);
      expect(t.streak, 0);
      expect(t.bestStreak, 1);
      expect((t.correct, t.wrong), (1, 1));
    });

    test('levels: the rule flips from 3, six colours from 5, shuffled buttons from 7', () {
      final t = ColourTrap(rng: Random(2));
      final rules = <int, Set<TrapRule>>{};
      final counts = <int, Set<int>>{};
      final orders = <int, Set<String>>{};
      while (t.level < ColourTrap.maxLevel || t.correct < 60) {
        for (var i = 0; i < 4; i++) {
          rules.putIfAbsent(t.level, () => {}).add(t.card.rule);
          counts.putIfAbsent(t.level, () => {}).add(t.buttons.length);
          orders.putIfAbsent(t.level, () => {}).add(t.buttons.join());
          expect(t.buttons, contains(t.card.word));
          expect(t.buttons, contains(t.card.ink));
          if (i < 3) t.next();
        }
        t.answer(t.card.answer);
        t.next();
      }
      expect(rules[1], {TrapRule.ink});
      expect(rules[2], {TrapRule.ink});
      expect(rules[4], {TrapRule.ink, TrapRule.word});
      expect(counts[4], {4});
      expect(counts[5], {6});
      expect(orders[6]!.length, 1, reason: 'buttons stay put before level 7');
      expect(orders[8]!.length, greaterThan(1));
    });

    test('wrong taps and timeouts each cost a life; three and the run is over', () {
      final t = ColourTrap(rng: Random(4));
      t.answer(t.buttons.firstWhere((c) => c != t.card.answer));
      t.next();
      expect(t.timeout(), TrapResult.timeout);
      expect((t.lives, t.over), (1, false));
      t.next();
      t.timeout();
      expect(t.over, isTrue);
      expect(t.wrong, 3);
    });

    test('card time: 3 s at level 1, shorter each level, 1.6 s at level 8', () {
      expect(ColourTrap.cardTime(1), 3.0);
      expect(ColourTrap.cardTime(8), closeTo(1.6, 1e-9));
      for (var l = 2; l <= 8; l++) {
        expect(ColourTrap.cardTime(l), lessThan(ColourTrap.cardTime(l - 1)));
      }
    });

    test('word and ink differ about three times in four, never the same card twice running', () {
      final t = ColourTrap(rng: Random(3));
      var differ = 0;
      TrapCard? last;
      for (var i = 0; i < 400; i++) {
        if (t.card.word != t.card.ink) differ++;
        if (last != null) expect(t.card.word == last.word && t.card.ink == last.ink, isFalse);
        last = t.card;
        t.next();
      }
      expect(differ, inInclusiveRange(260, 340));
    });
  });

  group('N-Back rules', () {
    test('every round has exactly 6 matches, all after the first N steps', () {
      final rng = Random(4);
      for (var n = 1; n <= 5; n++) {
        for (var r = 0; r < 20; r++) {
          final seq = NBackRun.makeSequence(n, rng);
          expect(seq.length, n + NBackRun.scoredSteps);
          var matches = 0;
          for (var i = n; i < seq.length; i++) {
            if (seq[i] == seq[i - n]) matches++;
          }
          expect(matches, NBackRun.matchesPerRound, reason: 'n=$n');
          expect(seq.every((c) => c >= 0 && c < 9), isTrue);
        }
      }
    });

    NBackRun playRound(NBackRun run, {int missMatches = 0, int falseTaps = 0}) {
      run.newRound();
      var missed = 0, falsed = 0;
      for (var i = 0; i < run.steps; i++) {
        run.advance();
        if (run.isMatch) {
          if (missed < missMatches) {
            missed++;
          } else {
            expect(run.tapMatch(), BackResult.hit);
            expect(run.tapMatch(), BackResult.ignored, reason: 'one tap per step');
          }
        } else if (i >= run.n && falsed < falseTaps) {
          falsed++;
          expect(run.tapMatch(), BackResult.falseAlarm);
        }
      }
      run.finishRound();
      return run;
    }

    test('a clean round scores 10 × N a hit and moves up to the next N', () {
      final run = playRound(NBackRun(rng: Random(5)));
      expect(run.hits, 6);
      expect(run.score, 60);
      expect(run.n, 2);
      expect(run.bestN, 1);
      playRound(run);
      expect(run.score, 60 + 6 * 20);
      expect(run.n, 3);
      expect(run.lives, 3);
    });

    test('3 mistakes still pass; 4 cost a life and keep N', () {
      final run = playRound(NBackRun(rng: Random(6)), missMatches: 2, falseTaps: 1);
      expect((run.misses, run.falseAlarms), (2, 1));
      expect(run.n, 2);
      playRound(run, missMatches: 2, falseTaps: 2);
      expect(run.n, 2);
      expect(run.lives, 2);
    });

    test('a miss is counted when its step ends, including the last step', () {
      final run = NBackRun(rng: Random(7))..newRound();
      final last = run.steps - 1;
      // Make the last step a match by forcing the sequence.
      run.sequence[last] = run.sequence[last - run.n];
      for (var i = 0; i < run.steps; i++) {
        final r = run.advance();
        if (i > 0 && run.isMatchAt(i - 1)) expect(r, BackResult.miss);
      }
      final before = run.misses;
      run.finishRound();
      expect(run.misses, before + 1);
    });

    test('three failed rounds end the run', () {
      final run = NBackRun(rng: Random(8));
      for (var i = 0; i < 3; i++) {
        playRound(run, missMatches: 6);
      }
      expect(run.over, isTrue);
      expect(run.bestN, 0);
    });
  });

  group('Water Jugs rules', () {
    test('fill, empty and pour', () {
      final b = JugBoard(const JugLevel([5, 3], [0, 0], 4));
      expect(b.play(const JugMove.fill(0)), isTrue);
      expect(b.play(const JugMove.fill(0)), isFalse, reason: 'already full');
      expect(b.play(const JugMove.pour(0, 1)), isTrue);
      expect(b.water, [2, 3]);
      expect(b.play(const JugMove.pour(0, 1)), isFalse, reason: 'nowhere to go');
      expect(b.play(const JugMove.empty(1)), isTrue);
      expect(b.water, [2, 0]);
      expect(b.moves, 3);
      b.undo();
      expect(b.water, [2, 3]);
      b.restart();
      expect(b.water, [0, 0]);
      expect(b.moves, 0);
    });

    test('no tap means no Fill or Empty', () {
      final b = JugBoard(jugLevels[3]);
      expect(jugLevels[3].tap, isFalse);
      expect(b.play(const JugMove.fill(1)), isFalse);
      expect(b.play(const JugMove.empty(0)), isFalse);
      expect(b.play(const JugMove.pour(0, 1)), isTrue);
    });

    test('there are 20 levels, every one solvable, getting harder', () {
      expect(jugLevels.length, 20);
      final fewest = [for (final l in jugLevels) JugBoard.solve(l, l.start)!.length];
      expect(fewest.first, 2);
      expect(fewest.last, 20);
      for (var i = 1; i < fewest.length; i++) {
        expect(fewest[i], greaterThanOrEqualTo(fewest[i - 1] - 1), reason: 'level ${i + 1}');
      }
      for (final l in jugLevels) {
        expect(l.start.contains(l.target), isFalse);
        for (var j = 0; j < l.start.length; j++) {
          expect(l.start[j], lessThanOrEqualTo(l.capacities[j]));
        }
      }
    });

    test('following the hints solves every level in the fewest moves, even after wrong moves', () {
      for (final l in jugLevels) {
        final b = JugBoard(l);
        // A wrong-ish first move, then hints.
        b.play(JugBoard.allMoves(l).last);
        while (!b.solved) {
          expect(b.play(b.hint()!), isTrue);
        }
        expect(b.solved, isTrue);
      }
      final b = JugBoard(jugLevels[19]);
      while (!b.solved) {
        b.play(b.hint()!);
      }
      expect(b.moves, 20);
    });

    test('stars: 3 at the fewest, 2 within 4 more, else 1; a hint caps at 1', () {
      expect(jugStars(6, 6, hintUsed: false), 3);
      expect(jugStars(10, 6, hintUsed: false), 2);
      expect(jugStars(11, 6, hintUsed: false), 1);
      expect(jugStars(6, 6, hintUsed: true), 1);
    });
  });

  group('Colour Trap game', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    ColourTrapGame make() => ColourTrapGame(rng: Random(9));

    testWithGame<ColourTrapGame>('a right answer scores; a wrong tap loses a life', make, (g) async {
      await g.ready();
      g.answer(g.trap.card.answer);
      expect(g.score.value, 10);
      expect(g.flash, TrapResult.correct);
      g.answer(g.trap.card.answer);
      expect(g.trap.correct, 1, reason: 'no answers while the last one shows');
      g.update(0.3);
      expect(g.flash, isNull);
      g.answer(g.trap.buttons.firstWhere((c) => c != g.trap.card.answer));
      expect(g.flash, TrapResult.wrong);
      expect(g.trap.lives, 2);
    });

    testWithGame<ColourTrapGame>('a card left too long loses a life, then a fresh card comes', make, (g) async {
      await g.ready();
      g.update(ColourTrap.cardTime(1) - 0.1);
      expect(g.trap.lives, 3);
      g.update(0.2);
      expect(g.flash, TrapResult.timeout);
      expect(g.trap.lives, 2);
      g.update(0.1);
      expect(g.trap.lives, 2, reason: 'the clock waits while "too slow" shows');
      g.update(1);
      expect(g.flash, isNull);
      expect(g.cardLeft, closeTo(ColourTrap.cardTime(1), 0.01));
    });

    testWithGame<ColourTrapGame>('losing the last life ends the game and saves the best', make, (g) async {
      await g.ready();
      g.answer(g.trap.card.answer);
      for (var i = 0; i < 40 && !g.isGameOver.value; i++) {
        g.update(1);
      }
      expect(g.trap.lives, 0);
      expect(g.isGameOver.value, isTrue);
      expect(g.status.value, 'Out of lives! 1 right');
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('colour_trap'), 10);
    });
  });

  group('N-Back game', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    NBackGame make() => NBackGame(rng: Random(10));

    /// Plays the round on screen, tapping MATCH on every match.
    void playRound(NBackGame g, {bool tapMatches = true}) {
      g.start();
      g.update(NBackGame.readyTime + 0.01);
      expect(g.phase, BackPhase.playing);
      for (var i = 0; i < g.run.steps; i++) {
        expect(g.litCell, g.run.sequence[g.run.step]);
        if (tapMatches && g.run.isMatch) g.tapMatch();
        g.update(NBackGame.litTime + 0.01);
        expect(g.litCell, isNull, reason: 'the square goes dark between steps');
        g.update(NBackGame.stepTime - NBackGame.litTime);
      }
      expect(g.phase, BackPhase.roundEnd);
      g.update(NBackGame.roundEndTime + 0.01);
    }

    testWithGame<NBackGame>('starts on the 1-back card; taps start the round', make, (g) async {
      await g.ready();
      expect(g.phase, BackPhase.intro);
      expect(g.status.value, '1-back');
      g.tapMatch();
      expect(g.run.step, -1, reason: 'MATCH does nothing on the card');
      g.start();
      expect(g.phase, BackPhase.ready);
    });

    testWithGame<NBackGame>('a clean round passes to 2-back; the score shows', make, (g) async {
      await g.ready();
      playRound(g);
      expect(g.run.n, 2);
      expect(g.score.value, 60);
      expect(g.phase, BackPhase.intro);
      expect(g.status.value, '2-back');
    });

    testWithGame<NBackGame>('three failed rounds end the game', make, (g) async {
      await g.ready();
      for (var i = 0; i < 3; i++) {
        playRound(g, tapMatches: false);
      }
      expect(g.isGameOver.value, isTrue);
    });
  });

  group('Water Jugs game', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWithGame<WaterJugsGame>('tap a jug then another to pour; solving moves to the next level', WaterJugsGame.new, (g) async {
      await g.ready();
      expect(g.level, 1);
      g.tapJug(0);
      expect(g.selected, 0);
      g.fill();
      expect(g.board.water, [5, 0]);
      g.tapJug(0);
      g.tapJug(1);
      expect(g.board.water, [2, 3]);
      expect(g.board.solved, isTrue);
      expect(g.lastStars, 3);
      expect(g.score.value, 40);
      g.tapJug(0);
      expect(g.selected, isNull, reason: 'no moves while the level clears');
      g.update(WaterJugsGame.clearTime + 0.01);
      expect(g.level, 2);
      expect(g.board.moves, 0);
      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('water_jugs_progress_level'), 2);
      expect(await HighScores.best('water_jugs'), 40);
    });

    testWithGame<WaterJugsGame>('a hint lights the next move and caps the stars at one', WaterJugsGame.new, (g) async {
      await g.ready();
      g.showHint();
      expect(g.hint, const JugMove.fill(0));
      g.tapJug(0);
      g.fill();
      g.tapJug(0);
      g.tapJug(1);
      expect(g.lastStars, 1);
    });

    testWithGame<WaterJugsGame>('undo and restart', WaterJugsGame.new, (g) async {
      await g.ready();
      g.tapJug(1);
      g.fill();
      g.undo();
      expect(g.board.water, [0, 0]);
      g.tapJug(1);
      g.fill();
      g.tapJug(0);
      g.fill();
      g.restartLevel();
      expect(g.board.water, [0, 0]);
      expect(g.board.moves, 0);
    });

    testWithGame<WaterJugsGame>('a level with no tap ignores Fill and Empty', () {
      SharedPreferences.setMockInitialValues({'water_jugs_progress_level': 4});
      return WaterJugsGame();
    }, (g) async {
      await g.ready();
      expect(g.level, 4);
      expect(g.spec.tap, isFalse);
      g.tapJug(1);
      g.fill();
      expect(g.board.water, [7, 0, 0]);
    });
  });

  group('On the real game screen', () {
    Future<void> open(WidgetTester tester, MiniGame g, String title, ValueNotifier<String> status) async {
      tester.view.physicalSize = const Size(420, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: GameScreen(game: g, title: title, accent: const Color(0xFF26C6DA), howToPlay: 'How', extraHud: StatusPill(status)),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.tap(find.text('Tap to play'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Offset screen(FlameGame g, Offset world) => g.camera.localToGlobal(Vector2(world.dx, world.dy)).toOffset();

    testWidgets('Colour Trap: the rule and card sit below the top bar; a real tap answers', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final g = ColourTrapGame(rng: Random(1));
      await open(tester, g, 'Colour Trap', g.status);
      expect(tester.takeException(), isNull);
      expect(screen(g, ColourTrapGame.heartCenter(0)).dy, greaterThan(120), reason: 'lives');
      final right = g.trap.buttons.indexOf(g.trap.card.answer);
      await tester.tapAt(screen(g, ColourTrapGame.buttonRect(right, g.trap.buttons.length).center));
      await tester.pump(const Duration(milliseconds: 50));
      expect(g.trap.correct, 1);
      expect(screen(g, ColourTrapGame.buttonRect(5, 6).bottomCenter).dy, lessThan(760));
    });

    testWidgets('N-Back: lives sit below the top bar; real taps start and press MATCH', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final g = NBackGame(rng: Random(1));
      await open(tester, g, 'N-Back', g.status);
      expect(tester.takeException(), isNull);
      expect(screen(g, g.heartCenter(0)).dy, greaterThan(120));
      await tester.tapAt(screen(g, const Offset(0, 145)));
      await tester.pump(const Duration(milliseconds: 1200));
      expect(g.phase, BackPhase.playing);
      // Skip on to a non-match step past the first and tap MATCH.
      while (g.run.step < 1 || g.run.isMatch) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.tapAt(screen(g, NBackGame.matchButton.center));
      await tester.pump(const Duration(milliseconds: 50));
      expect(g.run.falseAlarms, 1);
    });

    testWidgets('Water Jugs: real taps pick up, fill and pour; Undo does not also tap a jug', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final g = WaterJugsGame();
      await open(tester, g, 'Water Jugs', g.status);
      expect(tester.takeException(), isNull);
      expect(screen(g, const Offset(0, -232)).dy, greaterThan(120), reason: 'goal line');
      Future<void> tap(Offset world) async {
        await tester.tapAt(screen(g, world));
        await tester.pump(const Duration(milliseconds: 50));
      }

      await tap(g.jugRect(1).center);
      expect(g.selected, 1);
      await tap(WaterJugsGame.fillButton.center);
      expect(g.board.water, [0, 3]);
      await tap(const Offset(-140, 320)); // Undo
      expect(g.board.water, [0, 0]);
      expect(g.selected, isNull);
      await tap(g.jugRect(0).center);
      await tap(WaterJugsGame.fillButton.center);
      await tap(g.jugRect(0).center);
      await tap(g.jugRect(1).center);
      expect(g.board.water, [2, 3]);
      expect(screen(g, const Offset(0, 343)).dy, lessThan(760), reason: 'bottom buttons on screen');
    });
  });

  testWidgets('the three games are on the Games tab', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MiniGamesApp());
    for (final title in ['Colour Trap', 'N-Back', 'Water Jugs']) {
      await tester.scrollUntilVisible(find.text(title), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(title), findsOneWidget);
    }
  });
}
