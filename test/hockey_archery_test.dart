import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/air_hockey/air_hockey_game.dart';
import 'package:minigame/games/air_hockey/hockey_logic.dart';
import 'package:minigame/games/archery/archery_game.dart';
import 'package:minigame/games/archery/archery_logic.dart';

void run(AirHockey h, double seconds, {void Function()? each}) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    each?.call();
    h.update(1 / 60);
  }
}

void draw(FlameGame g) {
  final rec = PictureRecorder();
  g.render(Canvas(rec));
  rec.endRecording();
}

void main() {
  group('Air Hockey', () {
    test('paddles stay in their own half and on the table', () {
      final h = AirHockey(rng: Random(1));
      h.setTarget(0, const Offset(-999, -999));
      h.setTarget(1, const Offset(999, 999));
      run(h, 1);
      expect(h.paddles[0].dy, greaterThanOrEqualTo(AirHockey.paddleR));
      expect(h.paddles[1].dy, lessThanOrEqualTo(-AirHockey.paddleR));
      expect(h.paddles[0].dx, greaterThanOrEqualTo(-AirHockey.halfW + AirHockey.paddleR));
    });

    test('a moving paddle sends the puck flying, and a straight shot scores', () {
      final h = AirHockey(rng: Random(2))
        ..resetPositions(serveTo: 0)
        ..paddles[1] = const Offset(170, -300)
        ..targets[1] = const Offset(170, -300);
      h.paddles[0] = h.targets[0] = const Offset(0, 160);
      var scored = false;
      run(h, 3, each: () {
        if (!scored) h.setTarget(0, h.puck);
        scored = scored || h.score[0] > 0;
      });
      expect(h.score[0], 1);
      // After a goal the puck waits in the other player's half.
      expect(h.puck.dy, lessThan(0));
      expect(h.puckVel, Offset.zero);
    });

    test('the puck bounces off walls and stays on the table', () {
      final h = AirHockey(rng: Random(3));
      h.puck = const Offset(0, 100);
      h.puckVel = const Offset(1400, 300);
      h.paddles[0] = h.targets[0] = const Offset(-150, 300);
      h.paddles[1] = h.targets[1] = const Offset(-150, -300);
      for (var i = 0; i < 240; i++) {
        h.update(1 / 60);
        expect(h.puck.dx.abs(), lessThanOrEqualTo(AirHockey.halfW));
      }
    });

    test('the hard computer beats a player who never moves', () {
      final h = AirHockey(bot: HockeyLevel.hard, rng: Random(4));
      for (var i = 0; i < 60 * 240 && !h.over; i++) {
        h.update(1 / 60);
        if (h.puckVel.distance < 20 && h.puck.dy > 0) {
          // Stuck on our side: nudge it over.
          h.puckVel = const Offset(0, -300);
        }
      }
      expect(h.over, isTrue);
      expect(h.winner, 1);
    });
  });

  testWithGame<AirHockeyGame>('air hockey: menu, then a match against the computer', () => AirHockeyGame(rng: Random(5)), (game) async {
    expect(game.hockey, isNull);
    draw(game);
    game.start(HockeyLevel.easy);
    game.update(1);
    game.moveTo(0, const Offset(0, 100));
    for (var i = 0; i < 30; i++) {
      game.update(1 / 30);
    }
    draw(game);
    expect(game.hockey!.bot, HockeyLevel.easy);
  });

  group('Archery', () {
    test('rings score 10 down to 1, and off the face is a miss', () {
      expect(Archery.pointsAt(0), 10);
      expect(Archery.pointsAt(6.0), 10);
      expect(Archery.pointsAt(6.2), 9);
      expect(Archery.pointsAt(60.9), 1);
      expect(Archery.pointsAt(61.5), 0);
    });

    test('a calm, steady shot at the centre scores well; wind pushes it sideways', () {
      final a = Archery(rng: Random(6))..wind = 0;
      a.startDraw(Offset.zero);
      a.update(1.5);
      final hit = a.release();
      expect(hit.points, greaterThanOrEqualTo(9));
      a.wind = 2;
      a.startDraw(Offset.zero);
      a.update(1.5);
      final sight = a.sightPoint;
      final drift = a.windDrift;
      final windy = a.release();
      // Pushed right by the wind's drift, give or take the gust.
      expect(windy.at.dx - sight.dx, closeTo(drift, drift * 0.16));
      expect(windy.at.dy, sight.dy);
    });

    test('aiming against the wind brings the arrow back', () {
      final a = Archery(rng: Random(7))..wind = 2;
      a.startDraw(Offset.zero);
      a.moveAim(Offset(-a.windDrift, 0));
      a.update(1.5);
      expect(a.release().points, greaterThanOrEqualTo(8));
    });

    test('sway settles, then grows when you hold too long', () {
      final a = Archery(rng: Random(8))..startDraw(Offset.zero);
      final early = a.swayAmount;
      a.update(2);
      final settled = a.swayAmount;
      a.update(4);
      expect(settled, lessThan(early));
      expect(a.swayAmount, greaterThan(settled));
    });

    test('ten arrows, the target moving back', () {
      final a = Archery(rng: Random(9));
      final seen = <int>[];
      while (!a.over) {
        seen.add(a.distance);
        a.startDraw(Offset.zero);
        a.release();
      }
      expect(seen, Archery.distances);
      expect(a.hits.length, Archery.arrows);
    });
  });

  testWithGame<ArcheryGame>('archery: ten shots end the game', () => ArcheryGame(rng: Random(10)), (game) async {
    draw(game);
    for (var i = 0; i < Archery.arrows; i++) {
      game.draw();
      game.aimBy(Offset(-game.archery.aim.dx * 2, -game.archery.aim.dy * 2));
      game.update(1.5);
      draw(game);
      game.loose();
      game.update(0.2);
      draw(game);
      game.update(0.4);
    }
    game.update(2);
    expect(game.isGameOver.value, isTrue);
    expect(game.score.value, greaterThan(0));
  });
}
