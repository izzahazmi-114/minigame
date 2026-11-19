import 'dart:math';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/star_patrol/space_logic.dart';
import 'package:minigame/games/star_patrol/star_patrol_game.dart';
import 'package:minigame/games/wau_glide/wau_glide_game.dart';
import 'package:minigame/games/word_search/word_search_game.dart';

void run(FlameGame game, double seconds) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    game.update(1 / 60);
  }
}

void main() {
  group('smoke tests', () {
    for (final (name, make) in <(String, FlameGame Function())>[
      ('Word Search', WordSearchGame.new),
      ('Wau Glide', WauGlideGame.new),
      ('Star Patrol', StarPatrolGame.new),
    ]) {
      testWithGame<FlameGame>('$name loads and runs', make, (game) async {
        await game.ready();
        run(game, 3);
      });
    }
  });

  testWithGame<WordSearchGame>('word search: every word can be picked out along a straight line', () => WordSearchGame(rng: Random(1)), (game) async {
    await game.ready();
    final words = [...game.puzzle.words];
    for (final w in words) {
      // A tap on the first letter, then the last, as the player would.
      game.selStart = w.cells.first;
      expect(game.puzzle.line(w.cells.first, w.cells.last), w.cells);
      game.puzzle.select(w.cells);
    }
    expect(game.puzzle.complete, isTrue);
  });

  testWithGame<WordSearchGame>('word search: running out of time ends the game', () => WordSearchGame(rng: Random(2)), (game) async {
    await game.ready();
    game.timeLeft = 0.5;
    run(game, 3);
    expect(game.isGameOver.value, isTrue);
  });

  testWithGame<WauGlideGame>('wau glide: not tapping crashes into the ground', () => WauGlideGame(rng: Random(3)), (game) async {
    await game.ready();
    run(game, 1);
    expect(game.isGameOver.value, isFalse); // Waiting for the first tap.
    game.flap();
    run(game, 4);
    expect(game.isGameOver.value, isTrue);
  });

  testWithGame<StarPatrolGame>('star patrol: destroying enemies scores, losing all lives ends it', () => StarPatrolGame(rng: Random(4)), (game) async {
    await game.ready();
    game.battle.enemies.add(Enemy(EnemyKind.drone, 0, 0, 1));
    run(game, 1);
    expect(game.score.value, greaterThan(0));
    game.battle.lives = 1;
    game.battle.invulnerable = 0;
    game.battle.enemyShots.add(Shot(game.battle.shipX, SpaceBattle.shipY, 0, 0));
    run(game, 2);
    expect(game.isGameOver.value, isTrue);
  });
}
