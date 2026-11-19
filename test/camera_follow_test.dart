import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/rope_swing/rope_swing_game.dart';
import 'package:minigame/games/stack_tower/stack_tower_game.dart';

void main() {
  testWithGame<StackTowerGame>('the camera rises as the tower grows', StackTowerGame.new, (game) async {
    await game.ready();
    for (var i = 0; i < 20; i++) {
      game.tower.drop(game.tower.top.x); // Perfect drops.
    }
    for (var i = 0; i < 120; i++) {
      game.update(1 / 60);
    }
    final topY = StackTowerGame.blockY(game.tower.height);
    expect(game.camera.visibleWorldRect.top, lessThan(topY));
    expect(game.camera.viewfinder.position.y, lessThan(-300));
  });

  testWithGame<RopeSwingGame>('the camera follows the monkey sideways', RopeSwingGame.new, (game) async {
    await game.ready();
    game.swing.position.setFrom(Vector2(game.swing.position.x + 600, game.swing.position.y));
    final start = game.camera.viewfinder.position.x;
    for (var i = 0; i < 10; i++) {
      game.update(1 / 60);
    }
    expect(game.camera.viewfinder.position.x, greaterThan(start + 50));
  });
}
