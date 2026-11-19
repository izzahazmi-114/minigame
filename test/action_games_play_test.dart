import 'dart:math';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/highway_dash/highway_dash_game.dart';
import 'package:minigame/games/highway_dash/highway_logic.dart';
import 'package:minigame/games/spiral_drop/spiral_drop_game.dart';
import 'package:minigame/games/spiral_drop/spiral_logic.dart';
import 'package:minigame/games/turf_grab/turf_grab_game.dart';
import 'package:minigame/games/turf_grab/turf_logic.dart';

void run(FlameGame game, double seconds) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    game.update(1 / 60);
  }
}

void main() {
  group('action game smoke tests', () {
    for (final (name, make) in <(String, FlameGame Function())>[
      ('Highway Dash', HighwayDashGame.new),
      ('Turf Grab', TurfGrabGame.new),
      ('Spiral Drop', SpiralDropGame.new),
    ]) {
      testWithGame<FlameGame>('$name loads and runs', make, (game) async {
        await game.ready();
        run(game, 3);
      });
    }
  });

  testWithGame<HighwayDashGame>('highway dash: distance scores and a crash ends the run', () => HighwayDashGame(rng: Random(1)), (game) async {
    await game.ready();
    run(game, 0.5);
    expect(game.score.value, greaterThan(0));
    game.road.cars.add(TrafficCar(game.road.lane, Highway.playerY, 0));
    run(game, 2);
    expect(game.isGameOver.value, isTrue);
  });

  testWithGame<TurfGrabGame>('turf grab: claiming ground scores, hitting the edge ends it', () => TurfGrabGame(rng: Random(2)), (game) async {
    await game.ready();
    final t = game.turf;
    // Keep rivals out of the way.
    for (final p in t.painters.skip(1)) {
      p.alive = false;
      p.respawn = 1e9;
    }
    game.steer(Dir.up);
    run(game, TurfGrabGame.tickTime * 3.5);
    game.steer(Dir.right);
    run(game, TurfGrabGame.tickTime * 3);
    game.steer(Dir.down);
    run(game, TurfGrabGame.tickTime * 3);
    game.steer(Dir.left);
    run(game, TurfGrabGame.tickTime * 3);
    expect(game.score.value, greaterThan(0));
    game.steer(Dir.down);
    run(game, TurfGrabGame.tickTime * (t.height + 2) + 2);
    expect(game.isGameOver.value, isTrue);
  });

  testWithGame<SpiralDropGame>('spiral drop: falling through scores and the camera follows', () => SpiralDropGame(rng: Random(3)), (game) async {
    await game.ready();
    final s = game.spiral;
    // Make the next few rings all gap so the ball drops straight down.
    for (final r in s.rings.take(4)) {
      r.slices.fillRange(0, Spiral.slicesPerRing, Slice.gap);
    }
    final camStart = game.camY;
    run(game, 1.2);
    expect(s.ringsPassed, greaterThanOrEqualTo(3));
    expect(game.score.value, greaterThanOrEqualTo(6)); // 1 + 2 + 3
    expect(game.camY, greaterThan(camStart + 200));
  });
}
