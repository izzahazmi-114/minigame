import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/highway_dash/highway_logic.dart';
import 'package:minigame/games/spiral_drop/spiral_logic.dart';
import 'package:minigame/games/turf_grab/turf_logic.dart';

void main() {
  group('Highway Dash', () {
    test('steering moves between lanes and stops at the edges', () {
      final h = Highway(rng: Random(1));
      h.steer(-1);
      h.steer(-1);
      expect(h.lane, 0);
      for (var i = 0; i < 6; i++) {
        h.steer(1);
      }
      expect(h.lane, Highway.lanes - 1);
    });

    test('the car glides to its lane', () {
      final h = Highway(rng: Random(1))..steer(1);
      for (var i = 0; i < 30; i++) {
        h.step(1 / 60);
        h.cars.clear();
      }
      expect(h.x, closeTo(Highway.laneX(2), 1));
    });

    test('driving into a car crashes', () {
      final h = Highway(rng: Random(1));
      h.cars.add(TrafficCar(h.lane, Highway.playerY - 200, 0));
      for (var i = 0; i < 120 && !h.crashed; i++) {
        h.step(1 / 60);
      }
      expect(h.crashed, isTrue);
    });

    test('coins in your lane are collected', () {
      final h = Highway(rng: Random(1));
      h.coins.add(RoadCoin(h.lane, Highway.playerY - 30));
      h.step(1 / 60);
      expect(h.coinsTaken, 1);
    });

    test('speed rises with distance, up to a limit', () {
      final h = Highway(rng: Random(1));
      final start = h.speed;
      h.distance = 10000;
      h.cars.clear();
      h.step(1 / 60);
      expect(h.speed, greaterThan(start));
      h.distance = 1e7;
      h.step(1 / 60);
      expect(h.speed, Highway.maxSpeed);
    });

    test('every row of traffic leaves a lane open', () {
      final h = Highway(rng: Random(7));
      for (var i = 0; i < 60 * 120; i++) {
        h.step(1 / 60);
        h.crashed = false; // Ghost through to keep generating.
        final rows = <double, Set<int>>{};
        for (final c in h.cars) {
          rows.putIfAbsent(c.y, () => {}).add(c.lane);
        }
        for (final lanes in rows.values) {
          expect(lanes.length, lessThan(Highway.lanes));
        }
      }
      expect(h.overtakes, greaterThan(20));
    });
  });

  group('Turf Grab', () {
    test('everyone starts with a 3 × 3 patch', () {
      final t = Turf(rng: Random(1));
      for (final p in t.painters) {
        expect(t.area(p.id), 9);
      }
    });

    test('leaving home draws a trail, and coming back claims the loop', () {
      final t = Turf(rivals: 0, rng: Random(1));
      final p = t.player;
      final start = t.area(1);
      // Out 3 up, 3 right, 3 down, then back left into home.
      for (final (d, n) in [(Dir.up, 3), (Dir.right, 3), (Dir.down, 3)]) {
        t.steer(p, d);
        for (var i = 0; i < n; i++) {
          t.tick();
        }
      }
      expect(p.trail, isNotEmpty);
      t.steer(p, Dir.left);
      var gained = 0;
      for (var i = 0; i < 3 && gained == 0; i++) {
        gained = t.tick().captured[1] ?? 0;
      }
      expect(gained, greaterThan(0));
      expect(p.trail, isEmpty);
      expect(t.area(1), greaterThan(start + 6));
    });

    test('hitting your own trail knocks you out', () {
      final t = Turf(rivals: 0, rng: Random(1));
      final p = t.player;
      for (final d in [Dir.up, Dir.up, Dir.up, Dir.right, Dir.down, Dir.left]) {
        t.steer(p, d);
        t.tick();
      }
      expect(p.alive, isFalse);
    });

    test('you cannot reverse into your own trail', () {
      final t = Turf(rivals: 0, rng: Random(1));
      final p = t.player;
      t.steer(p, Dir.up);
      t.tick();
      t.tick();
      t.tick();
      t.steer(p, Dir.down);
      expect(p.dir, Dir.up);
    });

    test('driving off the edge knocks you out', () {
      final t = Turf(rivals: 0, rng: Random(1));
      final p = t.player;
      t.steer(p, Dir.down);
      for (var i = 0; i < t.height; i++) {
        t.tick();
      }
      expect(p.alive, isFalse);
    });

    test('crossing a rival trail knocks the rival out', () {
      final t = Turf(rivals: 1, rng: Random(1));
      final rival = t.painters[1];
      final p = t.player;
      // Mark a rival trail cell right in front of the player. (Not added to
      // the rival's own trip, or it would claim it on reaching home.)
      t.trailOf[t.idx(p.x, p.y - 2)] = rival.id;
      t.steer(p, Dir.up);
      final ko = [...t.tick().knockouts, ...t.tick().knockouts];
      expect(ko, contains((rival.id, 1)));
      expect(rival.alive, isFalse);
      expect(t.area(rival.id), 0);
    });

    test('knocked-out rivals come back after a while', () {
      final t = Turf(rivals: 1, rng: Random(1));
      final rival = t.painters[1];
      t.trailOf[t.idx(rival.x, rival.y)] = 0;
      rival.alive = false;
      rival.respawn = 1;
      for (var i = 0; i < t.owner.length; i++) {
        if (t.owner[i] == rival.id) t.owner[i] = 0;
      }
      t.updateRespawns(1.1);
      expect(rival.alive, isTrue);
      expect(t.area(rival.id), 9);
    });

    test('computer rivals grow their ground over time', () {
      final t = Turf(rng: Random(3));
      for (var i = 0; i < 400; i++) {
        // Keep the player safe at home.
        t.player.alive = true;
        t.player.x = t.player.prevX;
        t.tick();
        t.updateRespawns(0.1);
      }
      final rivalArea = t.painters.skip(1).map((p) => t.area(p.id)).fold(0, max);
      expect(rivalArea, greaterThan(9));
    });
  });

  group('Spiral Drop', () {
    test('the ball bounces on a solid slice', () {
      final s = Spiral(rng: Random(1));
      Landing? first;
      for (var i = 0; i < 120 && first == null; i++) {
        final l = s.step(1 / 60);
        if (l != Landing.none) first = l;
      }
      expect(first, Landing.bounce);
      expect(s.vy, lessThan(0));
    });

    test('spinning a gap under the ball lets it fall through', () {
      final s = Spiral(rng: Random(1));
      // The ball sits over slice 3; the first ring's gap is slices 9–10.
      // Spin so the middle of slice 9 comes to the front.
      final sliceAngle = 2 * pi / Spiral.slicesPerRing;
      s.spin(-6.5 * sliceAngle);
      expect(s.rings[0].slices[s.sliceUnderBall()], Slice.gap);
      final passes = <Landing>[];
      for (var i = 0; i < 60; i++) {
        final l = s.step(1 / 60);
        if (l != Landing.none) passes.add(l);
      }
      expect(passes.first, Landing.pass);
      expect(s.ringsPassed, 1);
    });

    test('landing on red ends the run', () {
      final s = Spiral(rng: Random(1));
      s.rings[0].slices.fillRange(0, Spiral.slicesPerRing, Slice.danger);
      Landing? l;
      for (var i = 0; i < 120 && (l == null || l == Landing.none); i++) {
        l = s.step(1 / 60);
      }
      expect(l, Landing.crash);
      expect(s.crashed, isTrue);
    });

    test('falling through enough rings smashes the next one', () {
      final s = Spiral(rng: Random(1));
      s.streak = Spiral.smashStreak;
      s.rings[0].slices.fillRange(0, Spiral.slicesPerRing, Slice.danger);
      Landing? l;
      for (var i = 0; i < 120 && (l == null || l == Landing.none); i++) {
        l = s.step(1 / 60);
      }
      expect(l, Landing.smash);
      expect(s.crashed, isFalse);
    });

    test('every ring has a way through', () {
      final s = Spiral(rng: Random(2));
      s.ballY = 200 * Spiral.ringGap;
      s.vy = 10;
      s.step(1 / 60);
      for (final r in s.rings) {
        expect(r.slices, contains(Slice.gap));
      }
      expect(s.rings.length, greaterThan(200));
    });
  });
}
