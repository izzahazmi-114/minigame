import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/dots_boxes/dots_boxes_game.dart';
import 'package:minigame/games/four_in_a_row/four_in_a_row_game.dart';
import 'package:minigame/games/ultimate_ttt/ultimate_ttt_game.dart';

void main() {
  testWithGame<DotsBoxesGame>('dots & boxes: sometimes you start, sometimes the computer', () => DotsBoxesGame(rng: Random(3)), (game) async {
    await game.ready();
    final starts = <int>{};
    for (var i = 0; i < 20; i++) {
      game.resetGame();
      starts.add(game.dots.turn);
    }
    expect(starts, {1, -1});
  });

  testWithGame<DotsBoxesGame>('dots & boxes: the computer opens when it starts', () => DotsBoxesGame(playerStarts: false), (game) async {
    await game.ready();
    for (var i = 0; i < 60; i++) {
      game.update(1 / 30);
    }
    expect(game.dots.lines.where((l) => l).length, 1);
    expect(game.dots.turn, 1);
  });

  testWithGame<FourInARowGame>('four in a row: sometimes you start, sometimes the computer', () => FourInARowGame(rng: Random(3)), (game) async {
    await game.ready();
    final starts = <int>{};
    for (var i = 0; i < 20; i++) {
      game.start(FourMode.normal);
      starts.add(game.board.turn);
    }
    expect(starts, {1, 2});
  });

  testWithGame<FourInARowGame>('four in a row: the computer opens when it starts', () => FourInARowGame(firstPlayer: 2), (game) async {
    await game.ready();
    game.start(FourMode.easy);
    expect(game.canPlay, isFalse);
    for (var i = 0; i < 180 && game.board.moves == 0; i++) {
      game.update(1 / 60);
    }
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.board.moves, 1);
    expect(game.canPlay, isTrue);
  });

  testWithGame<UltimateTttGame>('ultimate tic-tac-toe: sometimes you start, sometimes the computer', () => UltimateTttGame(rng: Random(3)), (game) async {
    await game.ready();
    final starts = <int>{};
    for (var i = 0; i < 20; i++) {
      game.start(UltimateMode.normal);
      starts.add(game.board.turn);
    }
    expect(starts, {1, 2});
  });

  testWithGame<UltimateTttGame>('ultimate tic-tac-toe: the computer opens when it starts', () => UltimateTttGame(firstPlayer: 2), (game) async {
    await game.ready();
    game.start(UltimateMode.easy);
    expect(game.canPlay, isFalse);
    for (var i = 0; i < 180 && game.board.moves == 0; i++) {
      game.update(1 / 60);
    }
    expect(game.board.moves, 1);
    expect(game.canPlay, isTrue);
  });
}
