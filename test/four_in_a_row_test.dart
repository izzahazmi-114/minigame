import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/four_in_a_row/four_in_a_row_game.dart';
import 'package:minigame/games/four_in_a_row/four_logic.dart';

FourInARow play(List<int> cols) {
  final g = FourInARow();
  for (final c in cols) {
    g.drop(c);
  }
  return g;
}

void main() {
  test('discs stack from the bottom and turns alternate', () {
    final g = FourInARow();
    expect(g.drop(3), FourInARow.rows - 1);
    expect(g.turn, 2);
    expect(g.drop(3), FourInARow.rows - 2);
    expect(g.cells[FourInARow.idx(5, 3)], 1);
    expect(g.cells[FourInARow.idx(4, 3)], 2);
  });

  test('a full column refuses more discs', () {
    final g = play([0, 0, 0, 0, 0, 0]);
    expect(g.canDrop(0), isFalse);
    expect(() => g.drop(0), throwsArgumentError);
  });

  test('four across wins', () {
    final g = play([0, 0, 1, 1, 2, 2, 3]);
    expect(g.winner, 1);
    expect(g.winLine.length, 4);
  });

  test('four down wins', () {
    final g = play([6, 0, 6, 0, 6, 0, 6]);
    expect(g.winner, 1);
  });

  test('four on a diagonal wins', () {
    // Coral builds a rising diagonal from column 0 to 3.
    final g = play([0, 1, 1, 2, 2, 3, 2, 3, 3, 6, 3]);
    expect(g.winner, 1);
  });

  test('a full board with no line is a draw', () {
    final g = FourInARow();
    // Fill in a pattern with no four in a row.
    const pattern = [
      [1, 1, 2, 2, 1, 1, 2],
      [2, 2, 1, 1, 2, 2, 1],
      [1, 1, 2, 2, 1, 1, 2],
      [2, 2, 1, 1, 2, 2, 1],
      [1, 1, 2, 2, 1, 1, 2],
      [2, 2, 1, 1, 2, 2, 1],
    ];
    for (var r = 0; r < 6; r++) {
      for (var c = 0; c < 7; c++) {
        g.cells[FourInARow.idx(r, c)] = pattern[r][c];
      }
    }
    g.moves = 42;
    expect(g.isFull, isTrue);
    expect(g.winner, isNull);
    expect(g.isOver, isTrue);
  });

  test('undrop puts the board back', () {
    final g = play([3, 4]);
    final before = [...g.cells];
    g.drop(2);
    g.undrop(2);
    expect(g.cells, before);
    expect(g.turn, 1);
  });

  test('the computer takes a winning move', () {
    final g = play([0, 6, 1, 6, 2]); // Gold to move; coral threatens column 3.
    g.drop(5); // Gold wastes a move; coral to move with 0,1,2 in a row.
    expect(FourAi(rng: Random(1)).choose(g), 3);
  });

  test('the computer blocks an immediate loss', () {
    final g = play([0, 6, 1, 6, 2]); // Coral has three across; gold must block.
    expect(FourAi(rng: Random(1)).choose(g), 3);
  });

  test('the computer moves quickly and legally on hard', () {
    final g = play([3]);
    final sw = Stopwatch()..start();
    final c = FourAi(depth: 6, rng: Random(1)).choose(g);
    expect(g.canDrop(c), isTrue);
    expect(sw.elapsedMilliseconds, lessThan(1500));
  });

  test('hard beats easy more often than not', () {
    var hardWins = 0;
    for (var game = 0; game < 6; game++) {
      final g = FourInARow();
      final hard = FourAi(depth: 5, rng: Random(game));
      final easy = FourAi(depth: 1, rng: Random(game + 100));
      final hardIs = game.isEven ? 1 : 2;
      while (!g.isOver) {
        g.drop((g.turn == hardIs ? hard : easy).choose(g));
      }
      if (g.winner == hardIs) hardWins++;
    }
    expect(hardWins, greaterThanOrEqualTo(4));
  });

  testWithGame<FourInARowGame>('vs computer: it answers your move, and a win ends the game', () => FourInARowGame(rng: Random(1), firstPlayer: 1), (game) async {
    await game.ready();
    expect(game.mode, isNull);
    game.start(FourMode.normal);
    expect(game.canPlay, isTrue);
    game.board.drop(3);
    game.board.turn = 2; // As after your disc lands.
    for (var i = 0; i < 120 && game.board.turn == 2; i++) {
      game.update(1 / 60);
    }
    expect(game.board.moves, 2);
    // Set up a win for you and finish it.
    game.board.reset();
    for (final c in [0, 6, 1, 6, 2, 6]) {
      game.board.drop(c);
    }
    game.board.drop(3);
    game.falling = FallingDisc(3, 5, 1);
    for (var i = 0; i < 60 * 4 && !game.isGameOver.value; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
    expect(game.score.value, greaterThan(0));
    expect(game.wins, 1);
  });

  testWithGame<FourInARowGame>('two players take turns with no computer', () => FourInARowGame(firstPlayer: 1), (game) async {
    await game.ready();
    game.start(FourMode.twoPlayer);
    expect(game.vsComputer, isFalse);
    game.board.drop(0);
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.board.turn, 2);
    expect(game.board.moves, 1);
    expect(game.canPlay, isTrue);
  });
}
