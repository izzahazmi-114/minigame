import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/puzzles/hide/hide_logic.dart';

/// Two rows of safe spots either side of an aisle the patrol walks up and down.
const _fixture = HideConfig(
  spots: [
    HideSpot(id: 'a', pos: Offset(0, 60)),
    HideSpot(id: 'b', pos: Offset(100, 60)),
    HideSpot(id: 'c', pos: Offset(200, 60)),
    HideSpot(id: 'd', pos: Offset(300, 60)),
    HideSpot(id: 'e', pos: Offset(0, -60)),
    HideSpot(id: 'f', pos: Offset(100, -60)),
    HideSpot(id: 'g', pos: Offset(200, -60)),
    HideSpot(id: 'h', pos: Offset(300, -60)),
  ],
  edges: [('a', 'b'), ('b', 'c'), ('c', 'd'), ('a', 'e'), ('b', 'f'), ('c', 'g'), ('d', 'h'), ('e', 'f'), ('f', 'g'), ('g', 'h')],
  patrol: [
    PatrolStep(to: Offset(300, 0), walk: 12, pause: 2, lookDeg: 0),
    PatrolStep(to: Offset(0, 0), walk: 12, pause: 2, lookDeg: 180),
  ],
  patrolStart: Offset(0, 0),
  start: 'a',
  exit: 'h',
);

/// Runs [schedule] (atTime, spotId) at 1/30 s ticks until [until] seconds.
HideLogic _run(HideConfig c, List<(double, String)> schedule, {double until = 120}) {
  final logic = HideLogic(c);
  var i = 0;
  const dt = 1 / 30;
  while (logic.time < until && logic.state == HideState.playing) {
    while (i < schedule.length && logic.time >= schedule[i].$1) {
      logic.moveTo(schedule[i].$2);
      i++;
    }
    logic.tick(dt);
  }
  return logic;
}

void main() {
  test('patrol is deterministic', () {
    final logic = HideLogic(_fixture);
    final a = logic.patrolAt(12.3);
    expect(logic.patrolAt(12.3), a);
    logic.reset();
    for (var i = 0; i < 123; i++) {
      logic.tick(0.1);
    }
    expect(logic.time, closeTo(12.3, 1e-6));
    final b = logic.patrolAt(logic.time);
    expect(b.$1.dx, closeTo(a.$1.dx, 1e-4));
    expect(b.$1.dy, closeTo(a.$1.dy, 1e-4));
    expect(b.$2, closeTo(a.$2, 1e-9));
    // loops
    final len = 28.0;
    final p = logic.patrolAt(5 + len);
    expect(p.$1.dx, closeTo(logic.patrolAt(5).$1.dx, 1e-6));
  });

  test('cone edges', () {
    final logic = HideLogic(_fixture);
    const at = Offset.zero;
    expect(logic.inCone(const Offset(179, 0), at, 0), isTrue);
    expect(logic.inCone(const Offset(181, 0), at, 0), isFalse);
    Offset polar(double deg, double d) => Offset(math.cos(deg * math.pi / 180) * d, math.sin(deg * math.pi / 180) * d);
    expect(logic.inCone(polar(29, 100), at, 0), isTrue);
    expect(logic.inCone(polar(31, 100), at, 0), isFalse);
    expect(logic.inCone(polar(-29, 100), at, 0), isTrue);
    expect(logic.inCone(polar(-31, 100), at, 0), isFalse);
  });

  test('moving while lit is caught', () {
    const c = HideConfig(
      spots: [HideSpot(id: 'a', pos: Offset(100, 0)), HideSpot(id: 'b', pos: Offset(150, 0))],
      edges: [('a', 'b')],
      patrol: [PatrolStep(to: Offset.zero, walk: 1, pause: 1000, lookDeg: 0)],
      start: 'a',
      exit: 'b',
    );
    final logic = HideLogic(c);
    expect(logic.canMoveTo('b'), isTrue);
    expect(logic.moveTo('b'), isTrue);
    expect(logic.moving, isTrue);
    logic.tick(0.4);
    expect(logic.state, HideState.caught);
    expect(logic.canMoveTo('a'), isFalse);
  });

  test('waiting in a safe spot is never caught', () {
    final logic = HideLogic(_fixture);
    for (var i = 0; i < 300 * 30; i++) {
      logic.tick(1 / 30);
      expect(logic.state, HideState.playing);
    }
  });

  test('exposed spot is lit when in cone', () {
    const c = HideConfig(
      spots: [HideSpot(id: 'a', pos: Offset(100, 0), exposed: true), HideSpot(id: 'b', pos: Offset(150, 0))],
      edges: [('a', 'b')],
      patrol: [PatrolStep(to: Offset.zero, walk: 1, pause: 1000, lookDeg: 0)],
      start: 'a',
      exit: 'b',
    );
    final logic = HideLogic(c)..tick(0.1);
    expect(logic.state, HideState.caught);
  });

  test('moving interpolates and cannot start a second move', () {
    final logic = HideLogic(_fixture);
    expect(logic.canMoveTo('c'), isFalse); // not a neighbour
    expect(logic.moveTo('c'), isFalse);
    expect(logic.moveTo('b'), isTrue);
    expect(logic.canMoveTo('c'), isFalse); // already moving
    logic.tick(0.4);
    expect(logic.playerPos.dx, closeTo(50, 1e-6));
    expect(logic.spotId, 'a');
    logic.tick(0.5);
    expect(logic.moving, isFalse);
    expect(logic.spotId, 'b');
    expect(logic.playerPos, const Offset(100, 60));
  });

  test('two scripted routes escape', () {
    const routeOne = <(double, String)>[(0, 'b'), (4, 'c'), (8, 'd'), (12, 'h')];
    const routeTwo = <(double, String)>[(0, 'e'), (3, 'f'), (6, 'g'), (10, 'h')];
    final one = _run(_fixture, routeOne);
    final two = _run(_fixture, routeTwo);
    expect(one.state, HideState.escaped);
    expect(two.state, HideState.escaped);
    expect(routeOne, isNot(routeTwo));
  });

  test('hideProblems finds unreachable exit', () {
    expect(hideProblems(_fixture), isEmpty);
    const bad = HideConfig(
      spots: [HideSpot(id: 'a', pos: Offset.zero), HideSpot(id: 'b', pos: Offset(10, 0)), HideSpot(id: 'c', pos: Offset(20, 0))],
      edges: [('a', 'b')],
      patrol: [PatrolStep(to: Offset(5, 5), walk: 1)],
      start: 'a',
      exit: 'c',
    );
    expect(hideProblems(bad), isNotEmpty);
    const unknown = HideConfig(
      spots: [HideSpot(id: 'a', pos: Offset.zero), HideSpot(id: 'b', pos: Offset(10, 0))],
      edges: [('a', 'b'), ('b', 'zz')],
      patrol: [PatrolStep(to: Offset(5, 5), walk: 1)],
      start: 'a',
      exit: 'b',
    );
    expect(hideProblems(unknown).any((p) => p.contains('zz')), isTrue);
  });
}
