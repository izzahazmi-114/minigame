import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/code_breaker/code_logic.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/code_lock/code_lock_logic.dart';
import 'package:minigame/stories/puzzles/match/match_logic.dart';
import 'package:minigame/stories/puzzles/puzzle_screen.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';
import 'package:minigame/stories/puzzles/switches/switches_logic.dart';

import 'fixtures.dart';

const SwitchesConfig fuse = SwitchesConfig(
  switchLabels: ['A', 'B', 'C', 'D', 'E'],
  rules: [
    SwitchRule('Kitchen', {0: true, 1: false}),
    SwitchRule('Hall', {1: false, 2: true}),
    SwitchRule('Study', {2: true, 3: true}),
    SwitchRule('Upstairs', {3: true, 4: false}),
  ],
);

/// Every switch setting that lights every circuit.
List<List<bool>> solutions(SwitchesConfig c) {
  final n = c.switchLabels.length;
  return [
    for (var m = 0; m < 1 << n; m++)
      if ((SwitchBoard(c)..setAll([for (var i = 0; i < n; i++) (m >> i) & 1 == 1])).allOn) [for (var i = 0; i < n; i++) (m >> i) & 1 == 1],
  ];
}

const MatchConfig knives = MatchConfig(
  left: [MatchItem('gap', 'The empty slot'), MatchItem('print', 'A muddy print')],
  right: [MatchItem('bread', 'Bread knife'), MatchItem('boot', 'Rubber boot'), MatchItem('paring', 'Paring knife')],
  answer: {'gap': 'bread', 'print': 'boot'},
);

StoryCase caseWith(PuzzleSpec spec) => testCase().copyWith(puzzles: {...testCase().puzzles, spec.id: spec});

void draw(FlameGame g) {
  final rec = PictureRecorder();
  g.render(Canvas(rec));
  rec.endRecording();
}

void main() {
  group('switches', () {
    test('the fuse board has exactly one solution', () {
      expect(solutions(fuse), [
        [true, false, true, true, false],
      ]);
    });

    test('toggling lights circuits', () {
      final b = SwitchBoard(fuse);
      expect(b.allOn, isFalse);
      for (final i in [0, 2, 3]) {
        b.toggle(i);
      }
      expect(b.circuitsOn, [true, true, true, true]);
      expect(b.allOn, isTrue);
      b.toggle(4);
      expect(b.circuitsOn.last, isFalse);
    });
  });

  group('match', () {
    test('a wrong submit keeps right pairs and clears wrong ones', () {
      final m = PairMatcher(knives)
        ..pair('gap', 'bread')
        ..pair('print', 'paring');
      expect(m.complete, isTrue);
      expect(m.submit(), isFalse);
      expect(m.pairs, {'gap': 'bread'});
      m.pair('print', 'boot');
      expect(m.submit(), isTrue);
      expect(m.correct, isTrue);
    });

    test('each right item pairs with one left item at a time', () {
      final m = PairMatcher(knives)
        ..pair('gap', 'boot')
        ..pair('print', 'boot');
      expect(m.pairs, {'print': 'boot'});
      m.unpair('print');
      expect(m.pairs, isEmpty);
    });
  });

  group('code lock', () {
    test('with feedback it scores like Code Breaker', () {
      final lock = CodeLock(const CodeLockConfig(length: 4, symbols: 10, answer: [1, 9, 5, 7], feedback: true, clue: ''));
      for (final (i, v) in [(0, 7), (1, 9), (2, 1), (3, 0)]) {
        lock.set(i, v);
      }
      expect(lock.submit(), scoreGuess([7, 9, 1, 0], [1, 9, 5, 7]));
      expect(lock.open, isFalse);
      expect(lock.history.length, 1);
      for (final (i, v) in [(0, 1), (1, 9), (2, 5), (3, 7)]) {
        lock.set(i, v);
      }
      lock.submit();
      expect(lock.open, isTrue);
    });

    test('without feedback it just opens or not', () {
      final lock = CodeLock(const CodeLockConfig(length: 3, symbols: 10, answer: [4, 0, 2], feedback: false, clue: ''));
      expect(lock.submit(), isNull);
      expect(lock.open, isFalse);
      lock
        ..set(0, 4)
        ..set(2, 2);
      lock.submit();
      expect(lock.open, isTrue);
    });

    test('wheels wrap around', () {
      final lock = CodeLock(const CodeLockConfig(length: 1, symbols: 10, answer: [9], feedback: false, clue: ''));
      lock.spin(0, -1);
      expect(lock.digits, [9]);
      lock.spin(0, 1);
      expect(lock.digits, [0]);
    });
  });

  const fuseSpec = PuzzleSpec(id: 'p_fuse', title: 'Fuse box', intro: 'Get the lights back.', type: PuzzleType.switches, config: fuse, hints: ['h1', 'h2', 'h3']);

  testWidgets('puzzle screen hint button counts and caps', (tester) async {
    final runner = StoryRunner(caseWith(fuseSpec), CaseProgress());
    await tester.pumpWidget(MaterialApp(home: PuzzleScreen(spec: fuseSpec, runner: runner)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Hint (0/3)'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('hint')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Hint (3/3)'), findsOneWidget);
    expect(find.text('h3'), findsOneWidget);
    expect(runner.hintsUsed('p_fuse'), 3);
  });

  testWidgets('exit keeps hints used', (tester) async {
    final runner = StoryRunner(caseWith(fuseSpec), CaseProgress());
    await tester.pumpWidget(MaterialApp(home: PuzzleScreen(spec: fuseSpec, runner: runner)));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('hint')));
    await tester.tap(find.byKey(const Key('hint')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('exit')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(MaterialApp(home: PuzzleScreen(key: UniqueKey(), spec: fuseSpec, runner: runner)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Hint (2/3)'), findsOneWidget);
    expect(runner.progress.solved, isEmpty);
  });

  testWidgets('solving the puzzle tells the runner', (tester) async {
    final runner = StoryRunner(caseWith(fuseSpec), CaseProgress());
    final game = buildPuzzle(fuseSpec, runner);
    await tester.pumpWidget(MaterialApp(home: PuzzleScreen(spec: fuseSpec, runner: runner, game: game)));
    await tester.pump(const Duration(milliseconds: 500));
    game.solved.value = true;
    await tester.pump(const Duration(milliseconds: 1500));
    expect(runner.progress.solved, {'p_fuse'});
  });

  test('every type in this task builds and draws', () async {
    final runner = StoryRunner(testCase(), CaseProgress());
    for (final spec in [
      fuseSpec,
      const PuzzleSpec(id: 'm', title: 't', intro: 'i', type: PuzzleType.match, config: knives, hints: ['a', 'b', 'c']),
      const PuzzleSpec(id: 'c', title: 't', intro: 'i', type: PuzzleType.codeLock, config: CodeLockConfig(length: 4, symbols: 10, answer: [1, 2, 3, 4], feedback: true, clue: 'Dates on the wall.'), hints: ['a', 'b', 'c']),
    ]) {
      final g = buildPuzzle(spec, runner);
      g.onGameResize(Vector2(420, 760));
      await g.onLoad();
      g.update(0.1);
      draw(g);
    }
  });
}
