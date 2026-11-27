import 'dart:math';

import 'package:flame/components.dart' show Vector2;
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/lights_out/lights_logic.dart';
import 'package:minigame/games/lights_out/lights_out_game.dart';
import 'package:minigame/games/loop_line/loop_levels.dart';
import 'package:minigame/games/loop_line/loop_line_game.dart';
import 'package:minigame/games/loop_line/loop_logic.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Lights Out logic', () {
    test('a press flips the lamp and its neighbours', () {
      final b = LightsBoard(3, List.filled(9, false))..press(1, 1);
      expect([for (var i = 0; i < 9; i++) b.lights[i] ? 1 : 0], [0, 1, 0, 1, 1, 1, 0, 1, 0]);
      b.press(0, 0);
      expect(b.lit(0, 0), isTrue);
      expect(b.lit(0, 1), isFalse);
      expect(b.lit(1, 0), isFalse);
      expect(b.moves, 2);
    });

    test('the solver finds the fewest presses', () {
      final lights = List.filled(25, false);
      LightsBoard.flip(lights, 5, 2, 2);
      LightsBoard.flip(lights, 5, 0, 4);
      final presses = LightsBoard.solve(lights, 5)!;
      expect(presses.length, 2);
      for (final i in presses) {
        LightsBoard.flip(lights, 5, i ~/ 5, i % 5);
      }
      expect(lights.contains(true), isFalse);
    });

    test('some 5x5 boards cannot be solved, and the solver says so', () {
      final lights = List.filled(25, false)..[0] = true;
      expect(LightsBoard.solve(lights, 5), isNull);
    });

    test('every level makes a solvable board', () {
      final rng = Random(4);
      for (final (size, presses) in lightsLevels) {
        final b = LightsBoard.random(size, presses, rng);
        expect(b.solved, isFalse);
        expect(b.par, greaterThan(0));
        expect(b.par, lessThanOrEqualTo(presses));
      }
    });

    test('following hints clears the board in par moves', () {
      final b = LightsBoard.random(5, 7, Random(9));
      for (var guard = 0; guard < 30 && !b.solved; guard++) {
        final h = b.hint()!;
        b.press(h ~/ 5, h % 5);
      }
      expect(b.solved, isTrue);
      expect(b.moves, b.par);
    });

    test('stars drop with extra moves and hints', () {
      expect(LightsOutGame.starsFor(4, 4), 3);
      expect(LightsOutGame.starsFor(6, 4), 2);
      expect(LightsOutGame.starsFor(20, 4), 1);
      expect(LightsOutGame.starsFor(4, 4, usedHint: true), 2);
    });
  });

  group('Lights Out game', () {
    void solveLevel(LightsOutGame game) {
      final b = game.board;
      for (final i in LightsBoard.solve(b.lights, b.size)!) {
        game.press(i ~/ b.size, i % b.size);
      }
    }

    testWithGame<LightsOutGame>('clearing a level scores stars and opens the next', () => LightsOutGame(rng: Random(1)), (game) async {
      solveLevel(game);
      expect(game.stars, [3]);
      expect(game.score.value, greaterThan(0));
      for (var i = 0; i < 150; i++) {
        game.update(1 / 60);
      }
      expect(game.level, 1);
      expect(game.board.solved, isFalse);
    });

    testWithGame<LightsOutGame>('restart puts the lamps back', () => LightsOutGame(rng: Random(2)), (game) async {
      final before = List.of(game.board.lights);
      game.press(0, 0);
      game.restartLevel();
      expect(game.board.lights, before);
      expect(game.board.moves, 0);
    });

    testWithGame<LightsOutGame>('every lamp and button is where taps land', () => LightsOutGame(rng: Random(3)), (game) async {
      final s = game.board.size;
      for (var r = 0; r < s; r++) {
        for (var c = 0; c < s; c++) {
          expect(game.cellAt(game.origin + Vector2((c + 0.5) * game.cell, (r + 0.5) * game.cell)), (r, c));
        }
      }
      // Buttons sit below the board, inside the view.
      final bottom = game.origin.y + s * game.cell;
      for (final hint in [true, false]) {
        expect(game.button(hint).top, greaterThan(bottom));
        expect(game.button(hint).bottom, lessThan(LightsOutGame.viewSize.y / 2));
      }
    });

    testWithGame<LightsOutGame>('finishing every level ends the run', () => LightsOutGame(rng: Random(5)), (game) async {
      for (var l = 0; l < lightsLevels.length; l++) {
        solveLevel(game);
        for (var i = 0; i < 150; i++) {
          game.update(1 / 60);
        }
      }
      expect(game.isGameOver.value, isTrue);
      expect(game.stars.length, lightsLevels.length);
    });
  });

  group('Loop Line logic', () {
    test('every puzzle has exactly one answer, and it is the stored loop', () {
      for (final p in loopPuzzles) {
        final g = LoopGrid(p.rows, p.cols);
        expect(g.countSolutions(p.clues), 1, reason: p.clueRows.join('/'));
        expect(g.solves(p.solution(), p.clues), isTrue);
      }
    });

    test('a single square is a loop, two apart are not', () {
      final g = LoopGrid(3, 3);
      final one = {g.h(0, 0), g.h(1, 0), g.v(0, 0), g.v(0, 1)};
      expect(g.isSingleLoop(one), isTrue);
      final two = {...one, g.h(2, 2), g.h(3, 2), g.v(2, 2), g.v(2, 3)};
      expect(g.isSingleLoop(two), isFalse);
      expect(g.isSingleLoop({g.h(0, 0)}), isFalse);
    });

    test('with no clues there are many answers', () {
      expect(LoopGrid(3, 3).countSolutions(List.filled(9, null)), 2);
    });

    test('generated puzzles have one answer', () {
      final p = LoopGenerator(Random(7)).puzzle(5, 5);
      expect(LoopGrid(5, 5).countSolutions(p.clues), 1);
    });
  });

  group('Loop Line game', () {
    testWithGame<LoopLineGame>('drawing the answer solves the loop and moves on', LoopLineGame.new, (game) async {
      for (final e in game.answer) {
        game.tapEdge(e);
      }
      expect(game.solvedCount, 1);
      expect(game.score.value, greaterThan(0));
      for (var i = 0; i < 150; i++) {
        game.update(1 / 60);
      }
      expect(game.puzzleIndex, 1);
      expect(game.lines, isEmpty);
    });

    testWithGame<LoopLineGame>('a tap cycles line, cross, empty', LoopLineGame.new, (game) async {
      game.tapEdge(0);
      expect(game.marks[0], EdgeMark.line);
      game.tapEdge(0);
      expect(game.marks[0], EdgeMark.cross);
      game.tapEdge(0);
      expect(game.marks[0], EdgeMark.empty);
    });

    testWithGame<LoopLineGame>('a tap between two dots finds that edge', LoopLineGame.new, (game) async {
      final g = game.grid;
      for (var e = 0; e < g.edgeCount; e++) {
        final (a, b) = g.ends(e);
        final mid = (game.dotPos(a.$1, a.$2) + game.dotPos(b.$1, b.$2)) / 2;
        expect(game.edgeAt(mid), e);
      }
      // The middle of a cell is not an edge.
      expect(game.edgeAt(game.origin + Vector2(game.cell / 2, game.cell / 2)), isNull);
    });

    testWithGame<LoopLineGame>('a hint crosses out a wrong line first', LoopLineGame.new, (game) async {
      final wrong = List.generate(game.grid.edgeCount, (e) => e).firstWhere((e) => !game.answer.contains(e));
      game.tapEdge(wrong);
      game.hint();
      expect(game.marks[wrong], EdgeMark.cross);
      expect(game.hintsLeft, LoopLineGame.maxHints - 1);
      for (final e in game.answer) {
        game.setEdge(e, EdgeMark.line);
      }
      expect(game.solvedCount, 1);
    });

    testWithGame<LoopLineGame>('solving every loop ends the run', LoopLineGame.new, (game) async {
      for (var p = 0; p < game.puzzles.length; p++) {
        for (final e in game.answer) {
          game.tapEdge(e);
        }
        for (var i = 0; i < 150; i++) {
          game.update(1 / 60);
        }
      }
      expect(game.isGameOver.value, isTrue);
      expect(game.solvedCount, game.puzzles.length);
    });
  });
}
