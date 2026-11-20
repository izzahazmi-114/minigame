import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/ultimate_ttt/ultimate_logic.dart';
import 'package:minigame/games/ultimate_ttt/ultimate_ttt_game.dart';

void main() {
  group('Ultimate Tic-Tac-Toe rules', () {
    test('the cell played picks the next board', () {
      final g = UltimateTtt();
      expect(g.legalMoves.length, 81);
      g.play(4 * 9 + 2); // Centre board, top-right cell.
      expect(g.forced, 2);
      expect(g.turn, 2);
      expect(g.canPlay(0), isFalse);
      expect(g.canPlay(2 * 9 + 0), isTrue);
      expect(g.legalMoves.length, 9);
    });

    test('winning a small board, then being sent to it frees the move', () {
      final g = UltimateTtt();
      // X takes board 0 with cells 0, 1, 2; O plays elsewhere each time.
      for (final m in [0 * 9 + 3, 3 * 9 + 0, 0 * 9 + 4, 4 * 9 + 0, 0 * 9 + 5]) {
        g.play(m);
      }
      expect(g.boards[0], 1);
      expect(g.smallLine(0), [3, 4, 5]);
      // O is sent to board 5; playing cell 0 there sends X to won board 0.
      g.play(5 * 9 + 0);
      expect(g.forced, isNull);
      expect(g.legalMoves.any((m) => m ~/ 9 == 0), isFalse);
    });

    test('three small boards in a row wins the game', () {
      final g = UltimateTtt();
      g.boards.setAll(0, [1, 1, 0, 0, 0, 0, 0, 0, 0]);
      // Board 2: X has cells 0 and 1, plays 2 to win it.
      g.cells[2 * 9 + 0] = 1;
      g.cells[2 * 9 + 1] = 1;
      g.forced = 2;
      g.play(2 * 9 + 2);
      expect(g.winner, 1);
      expect(g.winLine, [0, 1, 2]);
      expect(g.isOver, isTrue);
      g.undo();
      expect(g.winner, isNull);
      expect(g.boards[2], 0);
      expect(g.turn, 1);
    });

    test('undo restores every move of a random game', () {
      final rng = Random(3);
      final g = UltimateTtt();
      final snaps = <String>[];
      while (!g.isOver) {
        snaps.add('${g.cells}${g.boards}${g.turn}${g.forced}');
        final m = g.legalMoves;
        g.play(m[rng.nextInt(m.length)]);
      }
      for (var k = snaps.length - 1; k >= 0; k--) {
        g.undo();
        expect('${g.cells}${g.boards}${g.turn}${g.forced}', snaps[k]);
      }
    });
  });

  group('Ultimate AI', () {
    test('takes a game-winning move', () {
      final g = UltimateTtt();
      g.boards.setAll(0, [2, 2, 0, 0, 0, 0, 0, 0, 0]);
      g.cells[2 * 9 + 3] = 2;
      g.cells[2 * 9 + 4] = 2;
      g.turn = 2;
      g.forced = 2;
      expect(UltimateAi(depth: 3, rng: Random(1)).choose(g), 2 * 9 + 5);
    });

    test('hard beats random play and plays only legal moves', () {
      final rng = Random(7);
      var aiWins = 0;
      for (var game = 0; game < 6; game++) {
        final g = UltimateTtt();
        final ai = UltimateAi(depth: 3, rng: Random(game));
        while (!g.isOver) {
          final m = g.turn == 2 ? ai.choose(g) : g.legalMoves[rng.nextInt(g.legalMoves.length)];
          expect(g.canPlay(m), isTrue);
          g.play(m);
        }
        if (g.winner == 2) aiWins++;
      }
      expect(aiWins, greaterThanOrEqualTo(5));
    });

    test('hard move is quick enough', () {
      final g = UltimateTtt();
      final sw = Stopwatch()..start();
      UltimateAi(depth: 5, rng: Random(1)).choose(g);
      g.play(40);
      UltimateAi(depth: 5, rng: Random(1)).choose(g);
      expect(sw.elapsedMilliseconds, lessThan(3000));
    });
  });

  testWithGame<UltimateTttGame>('a full game against the computer runs', () => UltimateTttGame(rng: Random(2)), (game) async {
    game.start(UltimateMode.easy);
    final rng = Random(5);
    for (var step = 0; step < 4000 && !game.isGameOver.value; step++) {
      if (game.canPlay) {
        final m = game.board.legalMoves;
        game.tryPlay(m[rng.nextInt(m.length)]);
      }
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
  });

  test('cellAt maps every cell centre back to itself', () {
    for (var i = 0; i < 81; i++) {
      expect(UltimateTttGame.cellAt(UltimateTttGame.cellCenter(i)), i);
    }
  });
}
