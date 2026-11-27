import 'dart:math';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/chess/chess_game.dart';
import 'package:minigame/games/chess/chess_logic.dart';
import 'package:minigame/games/dots_boxes/dots_boxes_game.dart';
import 'package:minigame/games/ludo/ludo_game.dart';
import 'package:minigame/games/reversi/reversi_game.dart';
import 'package:minigame/games/snakes_ladders/snakes_ladders_game.dart';
import 'package:minigame/games/sudoku/sudoku_game.dart';

void run(FlameGame game, double seconds) {
  for (var i = 0; i < (seconds * 30).round(); i++) {
    game.update(1 / 30);
  }
}

void main() {
  group('classic game smoke tests', () {
    for (final (name, make) in <(String, FlameGame Function())>[
      ('Chess', ChessGame.new),
      ('Reversi', ReversiGame.new),
      ('Ludo', LudoGame.new),
      ('Snakes & Ladders', SnakesLaddersGame.new),
      ('Dots & Boxes', DotsBoxesGame.new),
      ('Sudoku', SudokuGame.new),
    ]) {
      testWithGame<FlameGame>('$name loads and runs', make, (game) async {
        await game.ready();
        run(game, 4);
      });
    }
  });

  testWithGame<ChessGame>('chess: the computer answers your move', () => ChessGame(rng: Random(1)), (game) async {
    await game.ready();
    game.selected = sq(6, 4);
    final e4 = game.selectedMoves.firstWhere((m) => m.to == sq(4, 4));
    // Play it the way a tap on the target would.
    game.chess.play(e4);
    game.legal = game.chess.legalMoves();
    run(game, 3);
    expect(game.chess.whiteToMove, isTrue);
    expect(game.lastMove, isNotNull);
  });

  testWithGame<ReversiGame>('reversi: the computer replies after you play', () => ReversiGame(rng: Random(1)), (game) async {
    await game.ready();
    game.reversi.play(19);
    run(game, 3);
    expect(game.reversi.turn, 1);
    expect(game.reversi.count(1) + game.reversi.count(-1), 6);
  });

  testWithGame<LudoGame>('ludo: computer players take their turns and hand back to you', () => LudoGame(rng: Random(2)), (game) async {
    await game.ready();
    game.ludo.current = 1;
    game.phase = LudoPhase.waitRoll;
    var handedBack = false;
    for (var i = 0; i < 30 * 60 && !handedBack; i++) {
      game.update(1 / 30);
      handedBack = game.ludo.current == 0 && game.phase == LudoPhase.waitRoll;
    }
    expect(handedBack, isTrue);
  });

  testWithGame<SnakesLaddersGame>('snakes & ladders: a whole game reaches a winner', () => SnakesLaddersGame(rng: Random(3)), (game) async {
    await game.ready();
    for (var i = 0; i < 30 * 60 * 10 && !game.isGameOver.value; i++) {
      if (game.phase == SnakesPhase.waitRoll && game.board.current == 0) {
        game.phase = SnakesPhase.rolling; // As a tap would.
      }
      game.update(1 / 30);
    }
    expect(game.isGameOver.value, isTrue);
    expect(game.board.winner, isNotNull);
  });

  testWithGame<DotsBoxesGame>('dots & boxes: the computer moves after you', () => DotsBoxesGame(rng: Random(4), playerStarts: true), (game) async {
    await game.ready();
    game.dots.play(0);
    run(game, 2);
    expect(game.dots.turn, 1);
    expect(game.dots.lines.where((l) => l).length, 2);
  });

  testWithGame<SudokuGame>('sudoku: a solved puzzle moves on to a harder one', () => SudokuGame(rng: Random(5)), (game) async {
    await game.ready();
    final s = game.sudoku;
    final cluesBefore = s.given.where((x) => x).length;
    // Fill every gap but the last directly, then the last through the pad.
    final empty = [for (var i = 0; i < 81; i++) if (s.cells[i] == 0) i];
    for (final i in empty.take(empty.length - 1)) {
      s.cells[i] = s.solution[i];
    }
    game.selected = empty.last;
    game.enterDigit(s.solution[empty.last]);
    expect(s.solved, isTrue);
    run(game, 2);
    expect(game.level, 2);
    expect(s.given.where((x) => x).length, lessThan(cluesBefore));
    expect(game.score.value, greaterThan(100));
  });

  testWithGame<SudokuGame>('sudoku: three wrong numbers end the run', () => SudokuGame(rng: Random(6)), (game) async {
    await game.ready();
    final s = game.sudoku;
    final i = s.cells.indexOf(0);
    game.selected = i;
    for (var k = 0; k < 3; k++) {
      game.enterDigit(s.solution[i] % 9 + 1);
    }
    run(game, 2);
    expect(game.isGameOver.value, isTrue);
  });
}
