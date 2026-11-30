import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/monsoon_run/monsoon_run_game.dart';
import 'package:minigame/games/monsoon_run/monsoon_logic.dart';

void main() {
  group('Monsoon Run rules', () {
    test('starts standing on the first roof above the water', () {
      final m = MonsoonRun(rng: Random(1));
      expect(m.onGround, isTrue);
      expect(m.roofs.first.top, lessThan(m.waterY));
      expect(m.position.y, closeTo(m.roofs.first.top - MonsoonRun.radius, 0.01));
      expect(m.dead, isFalse);
    });

    test('press jumps only from the ground; release cuts the jump short', () {
      final m = MonsoonRun(rng: Random(1));
      expect(m.press(), isTrue);
      expect(m.vy, -MonsoonRun.jumpSpeed);
      expect(m.onGround, isFalse);
      expect(m.press(), isFalse);
      m.release();
      expect(m.vy, -MonsoonRun.releaseCap);
    });

    test('roofs are always reachable and above the water when made', () {
      final m = MonsoonRun(rng: Random(3));
      m.position.x = 60000;
      m.step(0.01);
      expect(m.roofs.length, greaterThan(100));
      for (var i = 1; i < m.roofs.length && i < 400; i++) {
        final a = m.roofs[i - 1], b = m.roofs[i];
        expect(b.left - a.right, inInclusiveRange(60, 190));
        expect(a.top - b.top, lessThanOrEqualTo(MonsoonRun.maxRise));
        expect(b.top - a.top, lessThanOrEqualTo(MonsoonRun.maxDrop));
        expect(b.width, inInclusiveRange(140, 320));
      }
    });

    test('water rises and the run speeds up, up to a limit', () {
      final m = MonsoonRun(rng: Random(2));
      for (var i = 0; i < 600; i++) {
        m.step(1 / 60);
        if (m.onGround && m.position.x > m.roofs.firstWhere((r) => r.right > m.position.x).right - 40) m.press();
        if (m.vy > -500) m.release();
      }
      expect(m.waterY, lessThan(MonsoonRun.waterStart));
      expect(m.speed, greaterThan(MonsoonRun.startSpeed));
      final fresh = MonsoonRun(rng: Random(2))..speed = 1000;
      fresh.step(0.01);
      expect(fresh.speed, MonsoonRun.maxSpeed);
    });

    test('falling in the water drowns you, unless you hold an umbrella', () {
      final m = MonsoonRun(rng: Random(4));
      m.hasUmbrella = true;
      m.onGround = false;
      m.position.y = m.waterY + 1;
      expect(m.step(0.01), contains(MonsoonEvent.saved));
      expect(m.dead, isFalse);
      expect(m.hasUmbrella, isFalse);
      expect(m.position.y, lessThan(m.waterY));
      m.onGround = false;
      m.position.y = m.waterY + 1;
      expect(m.step(0.01), contains(MonsoonEvent.drowned));
      expect(m.dead, isTrue);
    });

    test('flooded roofs cannot be landed on', () {
      final m = MonsoonRun(rng: Random(5));
      final roof = m.roofs.first;
      m.waterY = roof.top - 1;
      m.onGround = false;
      m.position
        ..x = roof.left + roof.width / 2
        ..y = roof.top - MonsoonRun.radius - 40;
      final events = <MonsoonEvent>[];
      for (var i = 0; i < 120 && !m.dead; i++) {
        events.addAll(m.step(1 / 60));
      }
      expect(events, isNot(contains(MonsoonEvent.land)));
      expect(events, contains(MonsoonEvent.drowned));
    });

    test('kuih pickups are eaten when touched', () {
      final m = MonsoonRun(rng: Random(6));
      m.pickups
        ..clear()
        ..add(Pickup(m.position.clone(), PickupKind.kuih));
      expect(m.step(0.001), contains(MonsoonEvent.kuih));
      expect(m.kuihEaten, 1);
      expect(m.pickups, isEmpty);
    });

    test('reset restores the start state', () {
      final m = MonsoonRun(rng: Random(7));
      for (var i = 0; i < 60 * 60 && !m.dead; i++) {
        m.step(1 / 60);
      }
      expect(m.dead, isTrue);
      m.reset();
      expect(m.dead, isFalse);
      expect(m.waterY, MonsoonRun.waterStart);
      expect(m.speed, MonsoonRun.startSpeed);
      expect(m.kuihEaten, 0);
      expect(m.meters, 0);
    });
  });

  testWithGame<MonsoonRunGame>('running scores, the flood ends the run, restart resets', () => MonsoonRunGame(rng: Random(5)), (game) async {
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.score.value, greaterThan(0));
    for (var i = 0; i < 60 * 120 && !game.isGameOver.value; i++) {
      game.update(1 / 60);
    }
    expect(game.isGameOver.value, isTrue);
    game.onPress();
    expect(game.run.onGround, isFalse);
    game.restart();
    expect(game.run.dead, isFalse);
    expect(game.run.waterY, MonsoonRun.waterStart);
    expect(game.score.value, 0);
  });
}
