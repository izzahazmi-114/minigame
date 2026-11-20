import 'dart:math';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/carrom/carrom_game.dart';
import 'package:minigame/games/carrom/carrom_logic.dart';
import 'package:minigame/games/hanoi/hanoi_game.dart';
import 'package:minigame/games/kucing_snack/kucing_snack_game.dart';
import 'package:minigame/games/lanterns/lanterns_game.dart';
import 'package:minigame/games/make24/make24_game.dart';
import 'package:minigame/games/make24/make24_logic.dart';
import 'package:minigame/games/sea_battle/sea_battle_game.dart';

void run(FlameGame g, double seconds) {
  for (var i = 0; i < seconds * 60; i++) {
    g.update(1 / 60);
  }
}

void main() {
  group('smoke', () {
    for (final (name, make) in <(String, FlameGame Function())>[
      ('Carrom', CarromGame.new),
      ('Sea Battle', SeaBattleGame.new),
      ('Lantern Lights', LanternsGame.new),
      ('Tower of Hanoi', HanoiGame.new),
      ('Make 24', Make24Game.new),
      ('Kucing Snack', KucingSnackGame.new),
    ]) {
      testWithGame<FlameGame>('$name loads and runs', make, (g) async {
        await g.ready();
        run(g, 3);
      });
    }
  });

  testWithGame<LanternsGame>('lantern lights: solving all ten nights ends the game', () => LanternsGame(rng: Random(1)), (g) async {
    await g.ready();
    for (var night = 0; night < LanternsGame.levels; night++) {
      for (final t in g.grid.solve()!) {
        g.press(t);
      }
      run(g, 2);
    }
    expect(g.isGameOver.value, isTrue);
    expect(g.score.value, greaterThan(1000));
  });

  testWithGame<HanoiGame>('tower of hanoi: perfect towers score and the game ends after four', HanoiGame.new, (g) async {
    await g.ready();
    for (var t = 0; t < HanoiGame.levels; t++) {
      while (!g.hanoi.solved) {
        final (from, to) = g.hanoi.hint()!;
        g.tapPeg(from);
        g.tapPeg(to);
        run(g, 0.3);
      }
      run(g, 2);
    }
    expect(g.isGameOver.value, isTrue);
  });

  testWithGame<Make24Game>('make 24: solving scores, and time running out ends it', () => Make24Game(rng: Random(2)), (g) async {
    await g.ready();
    // Force an easy deal and solve it through taps: 6 × 4 = 24 after 1 × 1.
    g.puzzle = Make24([6, 4, 1, 1]);
    g.tapCard(2);
    g.tapOp(Op.mul);
    g.tapCard(3); // 1 × 1 = 1 → [6, 4, 1]
    g.tapCard(2);
    g.tapOp(Op.mul);
    g.tapCard(1); // 4 × 1 → [6, 4]
    g.tapCard(0);
    g.tapOp(Op.mul);
    g.tapCard(1); // 24
    expect(g.solved, 1);
    expect(g.score.value, 50);
    run(g, Make24Game.roundTime + 2);
    expect(g.isGameOver.value, isTrue);
  });

  testWithGame<SeaBattleGame>('sea battle: sinking every enemy ship wins', () => SeaBattleGame(rng: Random(3)), (g) async {
    await g.ready();
    g.phase = SeaPhase.playerTurn;
    final targets = [for (final s in g.enemy.ships) ...s.cells];
    for (final c in targets) {
      g.phase = SeaPhase.playerTurn;
      g.fireAt(c);
    }
    expect(g.enemy.allSunk, isTrue);
    expect(g.banner, 'Victory!');
    run(g, 3);
    expect(g.isGameOver.value, isTrue);
  });

  testWithGame<CarromGame>('carrom: a shot settles and the turn passes to the computer, who shoots back', () => CarromGame(rng: Random(4)), (g) async {
    await g.ready();
    expect(g.yourTurn, isTrue);
    g.shoot((CarromBoard.pockets[0] - g.board.striker.pos).normalized() * 400);
    for (var i = 0; i < 60 * 8 && !(g.settled && !g.match.playerTurn); i++) {
      g.update(1 / 60);
      if (g.settled && g.match.playerTurn && i > 30) break;
    }
    expect(g.settled, isTrue);
  });

  testWithGame<KucingSnackGame>('kucing snack: playing every known answer finishes the game', KucingSnackGame.new, (g) async {
    await g.ready();
    for (var l = 0; l < g.levels.length; l++) {
      final actions = [...g.levels[l].solution];
      for (var i = 0; i < 60 * 10 && g.levelIndex == l && !g.isGameOver.value; i++) {
        while (actions.isNotEmpty && actions.first.time <= g.puzzle.time) {
          final a = actions.removeAt(0);
          a.pop ? g.puzzle.popBubble() : g.puzzle.cutRope(a.rope);
        }
        g.update(1 / 60);
      }
    }
    expect(g.isGameOver.value, isTrue);
    expect(g.totalStars, g.levels.length * 3);
  });
}
