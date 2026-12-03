import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/pattern_recall/recall_logic.dart';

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
}
