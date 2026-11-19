import 'dart:math';

import 'package:flame/components.dart' show Vector2;
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/paper_plane/paper_plane_game.dart';
import 'package:minigame/games/paper_plane/plane_logic.dart';

/// Flies a throw to the end and returns it.
PlaneFlight fly(double angleDeg, double power, {double wind = 0, bool hold = false, List<Vector2>? stars}) {
  final f = PlaneFlight(wind: wind, stars: stars)..throwPlane(angleDeg * pi / 180, power);
  f.holding = hold;
  for (var i = 0; i < 60 * 40 && !f.done; i++) {
    f.step(1 / 60);
  }
  return f;
}

void main() {
  test('a good throw glides a fair way and lands', () {
    final f = fly(20, 1);
    expect(f.done, isTrue);
    expect(f.distance, inInclusiveRange(80, 160));
  });

  test('throwing harder goes farther', () {
    final weak = fly(20, 0.2).distance, medium = fly(20, 0.5).distance, strong = fly(20, 1).distance;
    expect(medium, greaterThan(weak));
    expect(strong, greaterThan(medium));
  });

  test('a tailwind carries it farther than a headwind', () {
    expect(fly(20, 1, wind: 3).distance, greaterThan(fly(20, 1).distance));
    expect(fly(20, 1).distance, greaterThan(fly(20, 1, wind: -3).distance));
  });

  test('warm air lifts the plane', () {
    final f = PlaneFlight(wind: 0);
    final u = SchoolGrounds.updrafts.first;
    final inside = f.windAt(Vector2((u.left + u.right) / 2, 5), 0);
    final outside = f.windAt(Vector2(u.left - 5, 5), 0);
    expect(inside.y, closeTo(u.strength, 0.01));
    expect(outside.y, 0);
  });

  test('holding the nose up the whole way costs distance', () {
    expect(fly(20, 1, hold: true).distance, lessThan(fly(20, 1).distance));
  });

  test('a steep throw recovers from its stall and still flies', () {
    expect(fly(40, 1).distance, greaterThan(50));
  });

  test('stars on the path are collected', () {
    // Put a star right ahead of the throw.
    final f = fly(10, 0.7, stars: [Vector2(3, 6.4)]);
    expect(f.starsTaken, 1);
  });

  test('random winds stay in range', () {
    final rng = Random(1);
    for (var i = 0; i < 100; i++) {
      expect(PlaneFlight.windFor(rng), inInclusiveRange(-3, 4));
    }
  });

  testWithGame<PaperPlaneGame>('three throws make a game, and the camera follows the plane', () => PaperPlaneGame(rng: Random(4)), (game) async {
    await game.ready();
    for (var t = 0; t < PaperPlaneGame.throwsPerGame; t++) {
      expect(game.phase, PlanePhase.aiming);
      game.flight.throwPlane(0.35, 1);
      game.phase = PlanePhase.flying;
      var cameraMoved = false;
      for (var i = 0; i < 60 * 40 && game.phase == PlanePhase.flying; i++) {
        game.update(1 / 60);
        if (game.camera.viewfinder.position.x > 400) cameraMoved = true;
      }
      expect(game.phase, PlanePhase.landed);
      expect(cameraMoved, isTrue);
      for (var i = 0; i < 60 * 3 && game.phase == PlanePhase.landed; i++) {
        game.update(1 / 60);
      }
    }
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.distances.length, 3);
    expect(game.isGameOver.value, isTrue);
    expect(game.score.value, greaterThanOrEqualTo(game.distances.fold<int>(0, (a, b) => a + b)));
  });
}
