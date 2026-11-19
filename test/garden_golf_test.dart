import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/mini_golf/golf_logic.dart';
import 'package:minigame/games/mini_golf/mini_golf_game.dart';
import 'package:minigame/games/snake_garden/snake_garden_game.dart';
import 'package:minigame/games/snake_garden/snake_logic.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Snake Garden', () {
    test('crawls forward without growing', () {
      final s = SnakeGarden(rng: Random(1));
      s.leaf = (x: 0, y: 0);
      final head = s.head;
      s.tick();
      expect(s.head, (x: head.x, y: head.y - 1));
      expect(s.body.length, SnakeGarden.startLength);
    });

    test('eating a leaf grows the caterpillar', () {
      final s = SnakeGarden(rng: Random(1));
      s.leaf = (x: s.head.x, y: s.head.y - 1);
      final r = s.tick();
      expect(r.ate, isTrue);
      expect(s.body.length, SnakeGarden.startLength + 1);
      expect(s.body.contains(s.leaf), isFalse);
    });

    test('reversing into its own neck is ignored', () {
      final s = SnakeGarden(rng: Random(1));
      s.turn(Heading.down);
      s.tick();
      expect(s.heading, Heading.up);
      expect(s.dead, isFalse);
    });

    test('wraps around the garden edges', () {
      final s = SnakeGarden(rng: Random(1));
      s.leaf = (x: 0, y: 0);
      for (var i = 0; i < SnakeGarden.height; i++) {
        s.tick();
      }
      expect(s.dead, isFalse);
      expect(s.head, (x: SnakeGarden.width ~/ 2, y: SnakeGarden.height - 5));
    });

    test('biting itself ends the run', () {
      final s = SnakeGarden(rng: Random(1));
      // Make it long enough to loop into itself.
      s.body
        ..clear()
        ..addAll([for (var i = 0; i < 6; i++) (x: 5, y: 5 + i)]);
      s.leaf = (x: 0, y: 0);
      s.turn(Heading.right);
      s.tick();
      s.turn(Heading.down);
      s.tick();
      s.turn(Heading.left);
      final r = s.tick();
      expect(r.died, isTrue);
      expect(s.dead, isTrue);
    });

    test('a level ends after enough leaves', () {
      final s = SnakeGarden(rng: Random(1));
      TickResult? last;
      for (var i = 0; i < s.leavesNeeded; i++) {
        s.leaf = (x: s.head.x, y: (s.head.y - 1) % SnakeGarden.height);
        last = s.tick();
      }
      expect(last!.levelComplete, isTrue);
      expect(s.levelDone, isTrue);
    });

    testWithGame<SnakeGardenGame>('finishing a level plays the butterfly and starts the next', () => SnakeGardenGame(rng: Random(2)), (
      game,
    ) async {
      await game.ready();
      game.levelAge = SnakeGardenGame.levelIntroTime;
      final s = game.garden;
      s.leavesEaten = s.leavesNeeded - 1;
      s.leaf = (x: s.head.x, y: s.head.y - 1);
      game.update(s.tickInterval + 0.001);
      expect(game.metamorphosis, isNotNull);
      expect(game.score.value, greaterThan(0));
      for (var i = 0; i < 200; i++) {
        game.update(1 / 60);
      }
      expect(game.metamorphosis, isNull);
      expect(s.level, 2);
      expect(game.totalLeaves, 1);
      expect(game.isGameOver.value, isFalse);
    });
  });

  group('Mini Golf Doodle', () {
    test('drag back shoots the other way with capped power', () {
      final shot = MiniGolf.shotFor(-Vector2(0, 500));
      expect(shot.y, closeTo(-MiniGolf.maxShotSpeed, 0.001));
      expect(MiniGolf.shotFor(-Vector2(0, MiniGolf.maxDrag / 2)).length, closeTo(MiniGolf.maxShotSpeed / 2, 0.001));
    });

    test('a straight putt on hole 1 drops in', () {
      final g = MiniGolf();
      expect(g.shoot(Vector2(0, 110)), isTrue);
      _roll(g);
      expect(g.sunk, isTrue);
      expect(g.strokes, 1);
      expect(g.holePoints, (g.hole.par + 3) * 10);
    });

    test('friction brings the ball to rest', () {
      final g = MiniGolf();
      g.shoot(Vector2(40, 10));
      _roll(g);
      expect(g.moving, isFalse);
    });

    test('the ball never leaves the course through a wall', () {
      final g = MiniGolf();
      g.shoot(Vector2(-30, 300));
      for (var i = 0; i < 600; i++) {
        g.step(1 / 60);
        expect(g.ball.x.abs(), lessThanOrEqualTo(120));
        expect(g.ball.y.abs(), lessThanOrEqualTo(300));
      }
    });

    test('bouncers kick the ball away fast', () {
      final g = MiniGolf()..startHole(3);
      final b = g.hole.bouncers.last;
      g.ball.setValues(b.center.x, b.center.y + b.radius + MiniGolf.ballRadius + 2);
      g.velocity.setValues(0, -60);
      final hits = <Bouncer>[];
      for (var i = 0; i < 10; i++) {
        hits.addAll(g.step(1 / 60));
      }
      expect(hits, contains(b));
      expect(g.velocity.y, greaterThan(300));
    });

    test('the course has 18 holes, each with a name from hole 7 on', () {
      final course = buildCourse();
      expect(course.length, 18);
      for (final h in course.skip(6)) {
        expect(h.name, isNotEmpty);
        for (final p in h.patches) {
          expect(p.contains(h.tee), isFalse);
          expect(p.contains(h.cup), isFalse);
        }
      }
    });

    test('sand slows the ball down', () {
      Hole flat({bool withSand = false}) => Hole(
        par: 2,
        tee: Vector2(0, 250),
        cup: Vector2(0, -280),
        walls: box(-170, -300, 170, 300),
        patches: withSand ? [sand(-170, -300, 170, 300)] : const [],
      );
      double travel(Hole h) {
        final g = MiniGolf(course: [h])..shoot(Vector2(0, 80));
        _roll(g);
        return 250 - g.ball.y;
      }

      expect(travel(flat(withSand: true)), lessThan(travel(flat()) * 0.6));
    });

    test('water sends the ball back with a penalty stroke', () {
      final g = MiniGolf(course: [
        Hole(par: 2, tee: Vector2(0, 250), cup: Vector2(0, -280), walls: box(-170, -300, 170, 300), patches: [water(-170, 50, 170, 100)]),
      ]);
      g.shoot(Vector2(0, 120));
      _roll(g);
      expect(g.splashes, 1);
      expect(g.strokes, 2);
      expect(g.ball, Vector2(0, 250));
    });

    test('a spinning bar knocks a resting ball', () {
      final g = MiniGolf(course: [
        Hole(par: 2, tee: Vector2(60, 0), cup: Vector2(0, -280), walls: box(-170, -300, 170, 300), spinners: [Spinner(Vector2(0, 0), 100, 2, pi / 2)]),
      ]);
      for (var i = 0; i < 120 && !g.moving; i++) {
        g.step(1 / 60);
      }
      expect(g.moving, isTrue);
    });

    test('every hole can be finished within the stroke limit', () {
      final course = buildCourse();
      for (var i = 0; i < course.length; i++) {
        final g = MiniGolf()..startHole(i);
        while (g.canShoot) {
          g.shoot(_bestPull(g));
          _roll(g);
        }
        expect(g.sunk, isTrue, reason: 'hole ${i + 1}');
      }
    });

    testWithGame<MiniGolfGame>('sinking the last hole ends the round', MiniGolfGame.new, (game) async {
      await game.ready();
      expect(game.status.value, startsWith('Hole 1/${buildCourse().length}'));
      for (var hole = 0; hole < game.golf.course.length; hole++) {
        final g = game.golf;
        g.ball.setFrom(g.hole.cup + Vector2(0, 20));
        g.shoot(Vector2(0, 20));
        for (var i = 0; i < 200 && !game.isGameOver.value && g.holeIndex == hole; i++) {
          game.update(1 / 60);
        }
      }
      expect(game.isGameOver.value, isTrue);
      expect(game.score.value, greaterThan(0));
    });
  });
}

void _roll(MiniGolf g) {
  for (var i = 0; i < 1200 && g.moving; i++) {
    g.step(1 / 60);
  }
}

/// Tries a spread of shots and returns the pull that ends closest to the cup.
Vector2 _bestPull(MiniGolf g) {
  Vector2? best;
  var bestDist = double.infinity;
  for (var a = 0; a < 72; a++) {
    for (var p = 1; p <= 8; p++) {
      final angle = a * pi / 36;
      final pull = Vector2(cos(angle), sin(angle))..scale(MiniGolf.maxDrag * p / 8);
      final trial = MiniGolf(course: g.course)
        ..holeIndex = g.holeIndex
        ..time = g.time
        ..ball.setFrom(g.ball);
      trial.shoot(pull);
      _roll(trial);
      final d = trial.sunk ? -1.0 : trial.ball.distanceTo(trial.hole.cup);
      if (d < bestDist) {
        bestDist = d;
        best = pull;
      }
    }
  }
  return best!;
}
