import 'dart:math';

import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/shape_turn/shape_turn_game.dart';
import 'package:minigame/games/shape_turn/shape_turn_logic.dart';
import 'package:minigame/games/kira_duit/kira_duit_game.dart';
import 'package:minigame/games/kira_duit/kira_duit_logic.dart';
import 'package:minigame/games/quick_count/quick_count_game.dart';
import 'package:minigame/games/quick_count/quick_count_logic.dart';
import 'package:minigame/main.dart';
import 'package:minigame/services/high_scores.dart';
import 'package:minigame/shared/mini_game.dart';
import 'package:minigame/ui/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// True when every cell of [s] can be reached from the first by edge steps.
bool joined(Shape s) {
  final cells = s.cells.toSet();
  final seen = {s.cells.first};
  final todo = [s.cells.first];
  while (todo.isNotEmpty) {
    final (x, y) = todo.removeLast();
    for (final n in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
      if (cells.contains(n) && seen.add(n)) todo.add(n);
    }
  }
  return seen.length == cells.length;
}

void main() {
  group('Shape Turn rules', () {
    test('L is chiral; the straight line and T are not', () {
      expect(Shape([(0, 0), (0, 1), (0, 2), (1, 2)]).isChiral, isTrue);
      expect(Shape([(0, 0), (1, 0), (2, 0), (3, 0)]).isChiral, isFalse);
      expect(Shape([(0, 0), (1, 0), (2, 0), (1, 1)]).isChiral, isFalse);
    });

    test('four turns come back; a turn matches, a mirror does not', () {
      final l = Shape([(0, 0), (0, 1), (0, 2), (1, 2)]);
      expect(l.turned(4).sameAs(l), isTrue);
      expect(l.turned(1).sameAs(l), isFalse);
      expect(l.matchesTurned(l.turned(3)), isTrue);
      expect(l.matchesTurned(l.mirrored().turned(1)), isFalse);
    });

    test('random shapes have the right size, are joined and chiral', () {
      final rng = Random(1);
      for (var n = 4; n <= 7; n++) {
        for (var i = 0; i < 50; i++) {
          final s = Shape.random(n, rng);
          expect(s.cells.length, n);
          expect(s.cells.toSet().length, n);
          expect(joined(s), isTrue);
          expect(s.isChiral, isTrue);
        }
      }
    });

    test('questions: SAME/MIRROR to level 4, three choices from 5, right answer is right', () {
      final t = ShapeTurn(rng: Random(2));
      for (var level = 1; level <= 8; level++) {
        var turnedOriginal = false;
        for (var i = 0; i < 40; i++) {
          final q = t.make(level);
          expect(q.shown.length, level >= 5 ? 3 : 1);
          expect(q.original.cells.length, ShapeTurn.squaresFor(level));
          if (q.shown.length == 1) {
            expect(q.correctChoice, q.original.matchesTurned(q.shown[0]) ? 0 : 1);
          } else {
            final matches = [for (var k = 0; k < 3; k++) if (q.original.matchesTurned(q.shown[k])) k];
            expect(matches, [q.correctChoice]);
          }
          for (var k = 0; k < q.shown.length; k++) {
            expect(q.shown[k].sameAs(q.originalShown), isFalse, reason: 'level $level');
            for (var m = k + 1; m < q.shown.length; m++) {
              expect(q.shown[k].sameAs(q.shown[m]), isFalse);
            }
            if (level == 1) expect([1, 3], contains((q.shownTurns[k] - q.originalTurn) % 4));
          }
          if (level < 7) expect(q.originalTurn, 0);
          if (q.originalTurn != 0) turnedOriginal = true;
        }
        if (level >= 7) expect(turnedOriginal, isTrue);
      }
    });

    test('SAME and MIRROR come up about half the time each', () {
      final t = ShapeTurn(rng: Random(3));
      var same = 0;
      for (var i = 0; i < 200; i++) {
        if (t.make(1).correctChoice == 0) same++;
      }
      expect(same, inInclusiveRange(70, 130));
    });

    test('scoring, streak, lives and timeout', () {
      final t = ShapeTurn(rng: Random(4));
      expect(t.points, 10);
      expect(t.answer(t.question.correctChoice), TurnResult.correct);
      expect(t.correct, 1);
      expect(t.streak, 1);
      t.next();
      expect(t.answer(1 - t.question.correctChoice), TurnResult.wrong);
      expect(t.lives, 2);
      expect(t.streak, 0);
      t.next();
      expect(t.timeout(), TurnResult.timeout);
      expect(t.lives, 1);
      expect(t.over, isFalse);
      t.timeout();
      expect(t.over, isTrue);

      final u = ShapeTurn(rng: Random(5));
      for (var i = 0; i < 5; i++) {
        u.answer(u.question.correctChoice);
        u.next();
      }
      expect(u.level, 2);
      for (var i = 0; i < 40; i++) {
        u.answer(u.question.correctChoice);
        u.next();
      }
      expect(u.level, 8);
    });

    test('card time runs from 6 s down to 3.2 s', () {
      expect(ShapeTurn.cardTime(1), 6.0);
      expect(ShapeTurn.cardTime(8), closeTo(3.2, 1e-9));
    });
  });

  group('Quick Count rules', () {
    test('ranges and flash times follow the spec', () {
      expect(QuickCount.rangeFor(1), (1, 5));
      expect(QuickCount.rangeFor(4), (5, 12));
      expect(QuickCount.rangeFor(8), (12, 25));
      expect(QuickCount.flashTime(1), 1.5);
      expect(QuickCount.flashTime(8), 0.5);
      expect([for (var l = 1; l <= 8; l++) if (QuickCount.twoColours(l)) l], [5, 6, 8]);
    });

    test('dots stay in the area and never touch', () {
      final c = QuickCount(rng: Random(5));
      for (var level = 1; level <= 8; level++) {
        final (lo, hi) = QuickCount.rangeFor(level);
        for (var i = 0; i < 30; i++) {
          final q = c.make(level);
          final r = q.radius;
          expect(q.dots.length, inInclusiveRange(lo, hi));
          for (var a = 0; a < q.dots.length; a++) {
            final d = q.dots[a];
            expect(d.x, inInclusiveRange(r, QuickCount.areaWidth - r));
            expect(d.y, inInclusiveRange(r, QuickCount.areaHeight - r));
            for (var b = a + 1; b < q.dots.length; b++) {
              final e = q.dots[b];
              final dist = sqrt(pow(d.x - e.x, 2) + pow(d.y - e.y, 2));
              expect(dist, greaterThanOrEqualTo(4 * r - 1e-9));
            }
          }
        }
      }
    });

    test('two-colour questions ask about a colour that is there', () {
      final c = QuickCount(rng: Random(8));
      for (var level = 1; level <= 8; level++) {
        for (var i = 0; i < 30; i++) {
          final q = c.make(level);
          if (QuickCount.twoColours(level)) {
            expect(q.ask, isNotNull);
            expect(q.answer, greaterThanOrEqualTo(1));
            expect(q.dots.where((d) => d.colour != q.ask).length, greaterThanOrEqualTo(1));
          } else {
            expect(q.ask, isNull);
            expect(q.answer, q.dots.length);
          }
          expect(q.choices, contains(q.answer));
        }
      }
    });

    test('choices are four, different, near and include the answer', () {
      final rng = Random(6);
      for (var answer = 1; answer <= 25; answer++) {
        final cs = QuickCount.choicesFor(answer, rng);
        expect(cs.length, 4);
        expect(cs.toSet().length, 4);
        expect(cs, contains(answer));
        for (final c in cs) {
          expect(c, greaterThanOrEqualTo(1));
          expect((c - answer).abs(), lessThanOrEqualTo(3));
        }
      }
    });

    test('scoring, lives and levels', () {
      final c = QuickCount(rng: Random(9));
      expect(c.points, 10);
      expect(c.answer(c.question.answer), CountResult.correct);
      expect(c.streak, 1);
      c.next();
      expect(c.answer(c.question.answer + 1), CountResult.wrong);
      expect(c.lives, 2);
      expect(c.streak, 0);
      for (var i = 0; i < 3; i++) {
        c.next();
        c.answer(c.question.answer);
      }
      expect(c.level, 2);
      for (var i = 0; i < 24; i++) {
        c.next();
        c.answer(c.question.answer);
      }
      expect(c.level, 8);
    });
  });

  group('Kira Duit rules', () {
    test('ringgit are written the Malaysian way', () {
      expect(rm(370), 'RM 3.70');
      expect(rm(1000), 'RM 10');
      expect(rm(5), 'RM 0.05');
      expect(rm(10050), 'RM 100.50');
    });

    test('fewest pieces is greedy', () {
      expect(KiraDuit.fewestWay(360, allMoney), [100, 100, 100, 50, 10]);
      expect(KiraDuit.fewestPieces(995, allMoney), 9);
      expect(KiraDuit.fewestWay(900, [100, 500]), [500, 100, 100, 100, 100]);
    });

    test("every customer can be paid from that level's tray", () {
      final k = KiraDuit(rng: Random(7));
      int smallestAbove(int total, List<int> notes) => notes.firstWhere((n) => n > total);
      for (var level = 1; level <= 8; level++) {
        for (var i = 0; i < 200; i++) {
          final c = k.make(level);
          final t = c.target;
          expect(t, greaterThan(0));
          expect(t % 5, 0);
          expect(KiraDuit.fewestWay(t, KiraDuit.trayFor(level)).fold<int>(0, (a, b) => a + b), t, reason: 'level $level, target $t');
          switch (level) {
            case 1:
              expect(t % 100 == 0 && t <= 900, isTrue);
            case 2:
              expect(t % 10 == 0 && t < 1000, isTrue);
            case 3:
              expect(t, lessThan(2000));
            case 4 || 5:
              expect(c.prices.length, 1);
              expect(c.prices.single, lessThan(5000));
              expect(c.paidWith, smallestAbove(c.total, [100, 500, 1000, 2000, 5000]));
            case 6 || 7:
              expect(c.prices.length, 2);
              expect(c.paidWith, smallestAbove(c.total, [2000, 5000, 10000]));
            case 8:
              expect(c.prices.length, 3);
              expect(c.paidWith, smallestAbove(c.total, [5000, 10000]));
          }
          expect(c.wantsChange, level >= 4);
          if (level >= 4) expect(c.paidWith!, greaterThan(c.total));
        }
      }
    });

    test('overpaying shows too much; taking back to exact serves', () {
      final k = KiraDuit(rng: Random(1))..customer = const Customer([300]);
      expect(k.put(500), isFalse);
      expect(k.tooMuch, isTrue);
      k.take(0);
      expect(k.tooMuch, isFalse);
      expect(k.put(100), isFalse);
      expect(k.put(100), isFalse);
      expect(k.put(100), isTrue);
      expect(k.counterTotal, 300);
    });

    test('money not in the tray, or past 20 pieces, is refused', () {
      final k = KiraDuit(rng: Random(1));
      expect(k.put(50), isFalse);
      expect(k.counter, isEmpty);
      k.customer = const Customer([900]);
      for (var i = 0; i < 25; i++) {
        k.put(100);
      }
      expect(k.counter.length, KiraDuit.maxCounter);
      k.clear();
      expect(k.counter, isEmpty);
    });

    test('serving scores level, seconds left and the Tepat bonus', () {
      final k = KiraDuit(rng: Random(1))..customer = const Customer([700]);
      k.put(500);
      k.put(100);
      expect(k.put(100), isTrue);
      expect(k.serve(12.7), 10 + 12 + 5);
      expect(k.lastTepat, isTrue);
      expect(k.tepat, 1);
      expect(k.served, 1);
      k.next();
      expect(k.counter, isEmpty);
      k.customer = const Customer([700]);
      for (var i = 0; i < 7; i++) {
        k.put(100);
      }
      expect(k.serve(3.2), 13);
      expect(k.lastTepat, isFalse);
      expect(k.tepat, 1);
    });

    test('walking off costs a life; levels every 4 served; times shrink', () {
      final k = KiraDuit(rng: Random(1));
      k.walkOff();
      expect(k.lives, 2);
      for (var i = 0; i < 4; i++) {
        k.customer = const Customer([100]);
        k.put(100);
        k.serve(5);
        k.next();
      }
      expect(k.level, 2);
      expect(KiraDuit.customerTime(1), 25);
      expect(KiraDuit.customerTime(8), 14.5);
    });
  });

  group('Shape Turn game', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    ShapeTurnGame make() => ShapeTurnGame(rng: Random(9));

    testWithGame<ShapeTurnGame>('a right answer scores; taps during the flash do nothing; a wrong tap loses a life', make, (g) async {
      await g.ready();
      g.answer(g.turn.question.correctChoice);
      expect(g.score.value, 10);
      expect(g.flash, TurnResult.correct);
      g.answer(g.turn.question.correctChoice);
      expect(g.turn.correct, 1, reason: 'no answers while the last one shows');
      g.update(0.3);
      expect(g.flash, isNull);
      final wrong = (g.turn.question.correctChoice + 1) % g.turn.choiceCount;
      g.answer(wrong);
      expect(g.flash, TurnResult.wrong);
      expect(g.turn.lives, 2);
      g.answer(wrong);
      expect(g.turn.lives, 2);
    });

    testWithGame<ShapeTurnGame>('the reveal turns the shape over 0.6 s', make, (g) async {
      await g.ready();
      g.answer((g.turn.question.correctChoice + 1) % g.turn.choiceCount);
      expect(g.revealSpin, 0);
      g.update(0.3);
      expect(g.revealSpin, closeTo(0.5, 0.01));
      g.update(0.4);
      expect(g.revealSpin, 1.0);
    });

    testWithGame<ShapeTurnGame>('a card left too long loses a life; the next card gets the new level time', make, (g) async {
      await g.ready();
      g.update(ShapeTurn.cardTime(1) - 0.1);
      expect(g.turn.lives, 3);
      g.update(0.2);
      expect(g.flash, TurnResult.timeout);
      expect(g.turn.lives, 2);
      g.update(1.1);
      expect(g.flash, isNull);
      expect(g.cardLeft, closeTo(ShapeTurn.cardTime(1), 0.01));
      for (var i = 0; i < 5; i++) {
        g.answer(g.turn.question.correctChoice);
        g.update(0.3);
      }
      expect(g.turn.level, 2);
      expect(g.cardLeft, closeTo(ShapeTurn.cardTime(2), 0.01));
    });

    testWithGame<ShapeTurnGame>('losing the last life ends the game, saves the best; restart starts clean', make, (g) async {
      await g.ready();
      g.answer(g.turn.question.correctChoice);
      for (var i = 0; i < 40 && !g.isGameOver.value; i++) {
        g.update(1);
      }
      expect(g.turn.lives, 0);
      expect(g.isGameOver.value, isTrue);
      expect(g.status.value, 'Out of lives! 1 right');
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('shape_turn'), 10);
      g.restart();
      expect(g.turn.lives, 3);
      expect(g.turn.level, 1);
      expect(g.flash, isNull);
      expect(g.score.value, 0);
    });
  });

  group('Quick Count game', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    QuickCountGame make() => QuickCountGame(rng: Random(11));

    /// Steps through "Ready…" and the flash to the answer buttons.
    void toAnswer(QuickCountGame g) {
      g.update(QuickCountGame.readyTime + 0.01);
      g.update(QuickCount.flashTime(g.count.level) + 0.01);
      expect(g.phase, CountPhase.answer);
    }

    int rightIndex(QuickCountGame g) => g.count.question.choices.indexOf(g.count.question.answer);

    testWithGame<QuickCountGame>('ready, then the dots flash, then you answer; early taps do nothing', make, (g) async {
      await g.ready();
      expect(g.phase, CountPhase.ready);
      expect(g.dotsVisible, isFalse);
      g.answer(rightIndex(g));
      expect(g.count.correct, 0);
      g.update(QuickCountGame.readyTime + 0.01);
      expect(g.phase, CountPhase.flash);
      expect(g.dotsVisible, isTrue);
      g.answer(rightIndex(g));
      expect(g.count.correct, 0);
      expect(g.count.lives, 3);
      g.update(QuickCount.flashTime(1) + 0.01);
      expect(g.phase, CountPhase.answer);
      expect(g.dotsVisible, isFalse);
    });

    testWithGame<QuickCountGame>('a right answer scores; a wrong one shows the dots again and costs a life', make, (g) async {
      await g.ready();
      toAnswer(g);
      g.answer(rightIndex(g));
      expect(g.score.value, 10);
      expect(g.phase, CountPhase.reveal);
      expect(g.dotsVisible, isFalse);
      g.update(0.31);
      expect(g.phase, CountPhase.ready);
      toAnswer(g);
      final wrong = (rightIndex(g) + 1) % 4;
      g.answer(wrong);
      expect(g.count.lives, 2);
      expect(g.dotsVisible, isTrue);
      g.answer(wrong);
      expect(g.count.lives, 2);
      g.update(1.01);
      expect(g.phase, CountPhase.ready);
    });

    testWithGame<QuickCountGame>('losing the last life ends the game, saves the best; restart starts clean', make, (g) async {
      await g.ready();
      toAnswer(g);
      g.answer(rightIndex(g));
      g.update(0.31);
      for (var i = 0; i < 3; i++) {
        toAnswer(g);
        g.answer((rightIndex(g) + 1) % 4);
        g.update(1.01);
      }
      g.update(1);
      expect(g.isGameOver.value, isTrue);
      expect(g.status.value, 'Out of lives! 1 right');
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('quick_count'), 10);
      g.restart();
      expect(g.phase, CountPhase.ready);
      expect(g.count.lives, 3);
      expect(g.count.level, 1);
    });
  });

  group('Kira Duit game', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    KiraDuitGame make() => KiraDuitGame(rng: Random(12));

    /// Serves a RM1 customer and steps past the "served" moment.
    void serveOne(KiraDuitGame g) {
      g.stall.customer = const Customer([100]);
      g.tapTray(100);
      expect(g.phase, StallPhase.served);
      g.update(KiraDuitGame.servedTime + 0.01);
    }

    testWithGame<KiraDuitGame>('paying the exact price serves the customer and scores', make, (g) async {
      await g.ready();
      g.stall.customer = const Customer([600]);
      g.tapTray(500);
      expect(g.phase, StallPhase.serving);
      g.tapTray(100);
      expect(g.phase, StallPhase.served);
      expect(g.score.value, 10 + 25 + 5);
      g.tapTray(100);
      expect(g.stall.counter, [500, 100], reason: 'no taps while "served" shows');
      g.update(KiraDuitGame.servedTime + 0.01);
      expect(g.phase, StallPhase.serving);
      expect(g.stall.counter, isEmpty);
      expect(g.timeLeft, closeTo(KiraDuit.customerTime(1), 0.01));
    });

    testWithGame<KiraDuitGame>('overpaying, then taking a piece off the counter to exact, serves', make, (g) async {
      await g.ready();
      g.stall.customer = const Customer([500]);
      g.tapTray(100);
      g.tapTray(500);
      expect(g.stall.tooMuch, isTrue);
      g.tapCounter(0);
      expect(g.stall.counter, [500]);
      expect(g.phase, StallPhase.served);
      expect(g.stall.served, 1);
    });

    testWithGame<KiraDuitGame>('taking a piece back and Clear both work while serving', make, (g) async {
      await g.ready();
      g.stall.customer = const Customer([900]);
      g.tapTray(500);
      g.tapTray(100);
      g.tapCounter(0);
      expect(g.stall.counter, [100]);
      g.clearCounter();
      expect(g.stall.counter, isEmpty);
    });

    testWithGame<KiraDuitGame>('running out of time costs a life and shows the answer', make, (g) async {
      await g.ready();
      g.update(KiraDuit.customerTime(1) + 0.01);
      expect(g.phase, StallPhase.walkedOff);
      expect(g.stall.lives, 2);
      expect(g.revealWay.fold<int>(0, (a, b) => a + b), g.stall.customer.target);
      g.tapTray(100);
      expect(g.stall.counter, isEmpty);
      g.update(KiraDuitGame.revealTime + 0.01);
      expect(g.phase, StallPhase.serving);
    });

    testWithGame<KiraDuitGame>('after level-up the next customer gets the new level time', make, (g) async {
      await g.ready();
      for (var i = 0; i < 4; i++) {
        serveOne(g);
      }
      expect(g.stall.level, 2);
      expect(g.timeLeft, closeTo(KiraDuit.customerTime(2), 0.01));
    });

    testWithGame<KiraDuitGame>('losing the last life ends the game, saves the best; restart starts clean', make, (g) async {
      await g.ready();
      serveOne(g);
      for (var i = 0; i < 20 && !g.isGameOver.value; i++) {
        g.update(30);
      }
      expect(g.stall.lives, 0);
      expect(g.isGameOver.value, isTrue);
      expect(g.status.value, 'Out of lives! 1 served');
      await Future<void>.delayed(Duration.zero);
      expect(await HighScores.best('kira_duit'), greaterThan(0));
      g.restart();
      expect(g.phase, StallPhase.serving);
      expect(g.stall.lives, 3);
      expect(g.stall.counter, isEmpty);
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

    testWidgets('Quick Count: the dots sit below the top bar; a real tap answers', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final g = QuickCountGame(rng: Random(1));
      await open(tester, g, 'Quick Count', g.status);
      expect(tester.takeException(), isNull);
      expect(screen(g, QuickCountGame.area.topLeft).dy, greaterThan(120));
      expect(screen(g, QuickCountGame.heartCenter(0)).dy, greaterThan(120));
      while (g.phase != CountPhase.answer) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final right = g.count.question.choices.indexOf(g.count.question.answer);
      await tester.tapAt(screen(g, QuickCountGame.answerRect(right).center));
      await tester.pump(const Duration(milliseconds: 50));
      expect(g.count.correct, 1);
      expect(screen(g, QuickCountGame.answerRect(3).bottomCenter).dy, lessThan(760));
    });

    testWidgets('Kira Duit: the customer card sits below the top bar; real taps pay and clear', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final g = KiraDuitGame(rng: Random(1));
      await open(tester, g, 'Kira Duit', g.status);
      expect(tester.takeException(), isNull);
      expect(screen(g, KiraDuitGame.heartCenter(0)).dy, greaterThan(120));
      expect(screen(g, KiraDuitGame.customerCard.topCenter).dy, greaterThan(120));
      g.stall.customer = const Customer([600]);
      final tray = KiraDuit.trayFor(1);
      Future<void> tap(Offset world) async {
        await tester.tapAt(screen(g, world));
        await tester.pump(const Duration(milliseconds: 50));
      }

      await tap(g.trayRect(tray.indexOf(100), tray.length).center);
      expect(g.stall.counter, [100]);
      await tap(KiraDuitGame.clearButton.center);
      expect(g.stall.counter, isEmpty);
      await tap(g.trayRect(tray.indexOf(500), tray.length).center);
      await tap(g.trayRect(tray.indexOf(100), tray.length).center);
      expect(g.phase, StallPhase.served);
      expect(screen(g, g.trayRect(9, 10).bottomCenter).dy, lessThan(760));
    });

    testWidgets('Shape Turn: hearts below the top bar; a real tap answers', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final g = ShapeTurnGame(rng: Random(1));
      await open(tester, g, 'Shape Turn', g.status);
      expect(tester.takeException(), isNull);
      expect(screen(g, ShapeTurnGame.heartCenter(0)).dy, greaterThan(120), reason: 'lives');
      await tester.tapAt(screen(g, g.choiceRect(g.turn.question.correctChoice, g.turn.choiceCount).center));
      await tester.pump(const Duration(milliseconds: 50));
      expect(g.turn.correct, 1);
      expect(screen(g, g.choiceRect(1, 2).bottomCenter).dy, lessThan(760));
      expect(screen(g, g.choiceRect(2, 3).bottomCenter).dy, lessThan(760));
    });
  });

  testWidgets('the new games are on the Games tab', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MiniGamesApp());
    for (final title in ['Shape Turn', 'Quick Count', 'Kira Duit']) {
      await tester.scrollUntilVisible(find.text(title), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(title), findsOneWidget);
    }
  });
}
