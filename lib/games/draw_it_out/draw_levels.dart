import 'package:flame_forge2d/flame_forge2d.dart' show Vector2;

import 'draw_logic.dart';

Vector2 v(double x, double y) => Vector2(x, y);

/// A floor across the bottom of the page.
const _floorY = 7.5;
LevelLine floor() => LevelLine([v(-5.2, _floorY), v(5.2, _floorY)], tag: 'floor');

/// A short peg that drawn lines can rest on.
LevelLine peg(double x, double y) => LevelLine([v(x - 0.25, y), v(x + 0.25, y)]);

/// All the puzzles, in order: basics, then trickier ones, then brain teasers.
List<DrawLevel> buildLevels() => [
  // ---------------- Set 1: Basics ----------------
  DrawLevel(
    title: 'Make the ball touch the red wall',
    hint: 'Build a bridge over the gap.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      LevelLine([v(-5, -0.5), v(-1.2, 0.3)]),
      LevelLine([v(1.6, 0.6), v(5, 0.6)]),
      LevelLine([v(4.7, -0.7), v(4.7, 0.6)], tag: 'red'),
    ],
    things: [Thing('ball', ThingKind.ball, v(-4.3, -0.85))],
    solution: [
      [v(-1.9, -0.05), v(2.4, 0.38)],
    ],
    starInk: 5,
  ),
  DrawLevel(
    title: 'Make the ball touch the red floor',
    hint: 'Drop something on the ball to nudge it off.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      LevelLine([v(-3, 0), v(1, 0)]),
      floor(),
      LevelLine([v(0.6, 7.38), v(5, 7.38)], tag: 'red'),
    ],
    things: [Thing('ball', ThingKind.ball, v(0.55, -0.42))],
    solution: [
      [v(-0.7, -2.4), v(0.25, -1.3)],
    ],
    starInk: 2,
  ),
  DrawLevel(
    title: 'Make the ball touch the red wall',
    hint: 'Lay a ramp across the two pegs.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      floor(),
      LevelLine([v(4.9, 1.0), v(4.9, 7.5)], tag: 'red'),
      peg(-0.9, 0.6),
      peg(2.6, 2.6),
    ],
    things: [Thing('ball', ThingKind.ball, v(0, -3.2))],
    solution: [
      [v(-1.5, 0.1), v(3.2, 2.78)],
    ],
    starInk: 6,
  ),
  DrawLevel(
    title: 'Get the ball into the basket',
    hint: 'Lay a ramp on the pegs to turn the ball back.',
    goal: const ReachGoal('ball', -1.3, 3.6, 0.3, 4.95),
    lines: [
      LevelLine([v(-5, -2.2), v(-1.2, -0.9)]),
      LevelLine([v(-1.4, 1.9), v(-1.4, 5.05), v(0.4, 5.05), v(0.4, 3.5)]),
      peg(2.4, 1.52),
      peg(0.0, 2.49),
    ],
    things: [Thing('ball', ThingKind.ball, v(-4.4, -2.7))],
    solution: [
      [v(2.8, 1.1), v(-0.1, 2.27)],
    ],
    starInk: 4,
  ),
  DrawLevel(
    title: 'Tip the box off the see-saw',
    hint: 'Put some weight on the other end.',
    goal: const OffGoal('box'),
    lines: [
      LevelLine([v(1.45, 1.68), v(1.85, 1.68)]),
    ],
    things: [
      Thing('plank', ThingKind.plank, v(0, 1.5), size: 1.8, halfHeight: 0.12, pivot: true),
      Thing('box', ThingKind.box, v(0.9, 0.98), size: 0.4, halfHeight: 0.4),
    ],
    solution: [
      [v(-1.7, 0.9), v(-0.9, 0.9), v(-1.7, 0.6), v(-0.9, 0.6), v(-1.7, 0.3), v(-0.9, 0.3)],
    ],
    starInk: 5,
  ),
  DrawLevel(
    title: 'Make the ball touch the red wall',
    hint: 'Cover the hole so the ball can roll across.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      LevelLine([v(-5, 2.4), v(-3, 4.0), v(0, 4.0), v(0, 4.6), v(1.4, 4.6), v(1.4, 4.0), v(5, 4.0)]),
      LevelLine([v(4.85, 2.9), v(4.85, 4.0)], tag: 'red'),
    ],
    things: [Thing('ball', ThingKind.ball, v(-4.6, 1.95))],
    solution: [
      [v(-0.6, 3.8), v(2.0, 3.8)],
    ],
    starInk: 6,
  ),
  DrawLevel(
    title: 'Stop the ball in the green zone',
    hint: 'Put a wall in its way before the edge.',
    goal: const ReachGoal('ball', 0.5, 3.0, 3.4, 4.0),
    lines: [
      LevelLine([v(-5, 1.0), v(-2.5, 4.0), v(3.6, 4.0)]),
    ],
    things: [Thing('ball', ThingKind.ball, v(-4.6, 0.55))],
    solution: [
      [v(3.35, 2.4), v(3.35, 3.8), v(2.6, 3.8)],
    ],
    starInk: 3,
  ),
  DrawLevel(
    title: 'Make the ball touch the red wall',
    hint: 'Start a line on the pin. It swings like a pendulum.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      LevelLine([v(-3, 2.0), v(4.8, 2.0)]),
      LevelLine([v(4.8, 0.8), v(4.8, 2.0)], tag: 'red'),
    ],
    pins: [v(-1.6, -0.6)],
    things: [Thing('ball', ThingKind.ball, v(-1.3, 1.59))],
    solution: [
      [v(-1.6, -0.6), v(-3.7, -0.6)],
    ],
    starInk: 2.5,
  ),
  // ---------------- Set 2: Tricky ----------------
  DrawLevel(
    title: 'Keep the egg safe for 3 seconds',
    hint: 'Hang a net across the pegs to catch it.',
    goal: const ProtectGoal('egg', ['floor'], 3),
    lines: [floor(), peg(-1.3, 3.0), peg(1.3, 3.0)],
    things: [Thing('egg', ThingKind.egg, v(0, -3.4), size: 0.3)],
    solution: [
      [v(-1.9, 2.3), v(0, 2.75), v(1.9, 2.3)],
    ],
    starInk: 4.5,
  ),
  DrawLevel(
    title: 'Balance the see-saw for 3 seconds',
    hint: 'Pile some ink on the empty end.',
    goal: const BalanceGoal('plank', 3),
    lines: [
      LevelLine([v(-2.35, 2.83), v(-1.85, 2.83)]),
      LevelLine([v(1.85, 2.31), v(2.35, 2.31)]),
    ],
    things: [
      Thing('plank', ThingKind.plank, v(0, 2.0), size: 2.2, halfHeight: 0.12, pivot: true),
      Thing('box', ThingKind.box, v(-1.7, 1.53), size: 0.35, halfHeight: 0.35),
    ],
    solution: [
      [v(1.3, 1.6), v(2.1, 1.6), v(1.3, 1.4), v(2.1, 1.4), v(1.3, 1.2), v(2.1, 1.2)],
    ],
    starInk: 4.5,
  ),
  DrawLevel(
    title: 'Make the two balls touch',
    hint: 'A bridge lets the blue ball roll over to its friend.',
    goal: const TouchGoal('ball', 'pal'),
    lines: [
      LevelLine([v(-5, -2.0), v(-1.5, 0.5)]),
      LevelLine([v(1.2, 0.2), v(5, 0.2)]),
    ],
    things: [
      Thing('ball', ThingKind.ball, v(-4.4, -2.1)),
      Thing('pal', ThingKind.ball, v(2.6, -0.21)),
    ],
    solution: [
      [v(-2.0, -0.12), v(1.8, -0.1)],
    ],
    starInk: 4.5,
  ),
  DrawLevel(
    title: 'Knock the box off the table',
    hint: 'Swing a line from the pin.',
    goal: const OffGoal('box'),
    lines: [
      LevelLine([v(-1.5, 2.0), v(1.5, 2.0)]),
    ],
    pins: [v(-0.3, -0.6)],
    things: [Thing('box', ThingKind.box, v(0.9, 1.64), size: 0.3, halfHeight: 0.3)],
    solution: [
      [v(-0.3, -0.6), v(-2.6, -0.6)],
    ],
    starInk: 2.6,
  ),
  DrawLevel(
    title: 'Keep the egg safe from the rocks for 4 seconds',
    hint: 'Build a roof on the pegs.',
    goal: const ProtectGoal('egg', ['rock1', 'rock2'], 4),
    lines: [
      floor(),
      LevelLine([v(-1, 4.5), v(1, 4.5)]),
      peg(-1.2, 3.2),
      peg(1.2, 3.2),
    ],
    things: [
      Thing('egg', ThingKind.egg, v(0, 4.13), size: 0.3),
      Thing('rock1', ThingKind.ball, v(-0.3, -3.0), size: 0.3, density: 2),
      Thing('rock2', ThingKind.ball, v(0.4, -4.0), size: 0.3, density: 2),
    ],
    solution: [
      [v(-1.6, 3.0), v(0, 2.4), v(1.6, 3.0)],
    ],
    starInk: 4,
  ),
  DrawLevel(
    title: 'Get the ball into the basket',
    hint: 'A long ramp on the pegs carries it across.',
    goal: const ReachGoal('ball', 1.5, 6.3, 3.3, 7.45),
    lines: [
      floor(),
      LevelLine([v(1.4, 6.3), v(1.4, 7.5)]),
      LevelLine([v(3.4, 3.5), v(3.4, 7.5)]),
      peg(-2.0, 2.0),
      peg(1.0, 4.0),
    ],
    things: [Thing('ball', ThingKind.ball, v(-2.9, -3.5))],
    solution: [
      [v(-3.4, 0.87), v(1.5, 4.13)],
    ],
    starInk: 6,
  ),
  DrawLevel(
    title: 'Launch the ball to the red bar',
    hint: 'Drop something heavy on the other end of the see-saw.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      LevelLine([v(1.6, 5.18), v(2.1, 5.18)]),
      LevelLine([v(0.6, 3.0), v(3.6, 3.0)], tag: 'red'),
    ],
    things: [
      Thing('plank', ThingKind.plank, v(0, 5.0), size: 2.0, halfHeight: 0.12, pivot: true),
      Thing('ball', ThingKind.ball, v(1.7, 4.52), size: 0.3),
    ],
    solution: [
      [v(-1.9, -1.0), v(-1.1, -1.0), v(-1.9, -1.3), v(-1.1, -1.3), v(-1.9, -1.6), v(-1.1, -1.6), v(-1.9, -1.9), v(-1.1, -1.9)],
    ],
    starInk: 6,
  ),
  DrawLevel(
    title: 'Make the last domino touch the red wall',
    hint: 'Swing a line from the pin into the first domino.',
    goal: const TouchGoal('d3', 'red'),
    lines: [
      floor(),
      LevelLine([v(2.1, 5.4), v(2.1, 7.5)], tag: 'red'),
    ],
    pins: [v(-2.2, 4.5)],
    things: [
      Thing('d1', ThingKind.box, v(-1.0, 6.84), size: 0.12, halfHeight: 0.6),
      Thing('d2', ThingKind.box, v(0.0, 6.84), size: 0.12, halfHeight: 0.6),
      Thing('d3', ThingKind.box, v(1.0, 6.84), size: 0.12, halfHeight: 0.6),
    ],
    solution: [
      [v(-2.2, 4.5), v(-4.4, 4.5)],
    ],
    starInk: 2.6,
  ),
  // ---------------- Set 3: Brain teasers ----------------
  DrawLevel(
    title: 'One line only: touch the red wall',
    hint: 'One long bridge, and not much ink to spare.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      LevelLine([v(-5, -1.0), v(-2.0, 0.0)]),
      LevelLine([v(2.0, 0.2), v(5, 0.2)]),
      LevelLine([v(4.7, -1.0), v(4.7, 0.2)], tag: 'red'),
    ],
    things: [Thing('ball', ThingKind.ball, v(-4.4, -1.25))],
    maxStrokes: 1,
    inkLimit: 5.4,
    solution: [
      [v(-2.4, -0.35), v(2.4, -0.05)],
    ],
    starInk: 5,
  ),
  DrawLevel(
    title: 'Hardly any ink: touch the red floor',
    hint: 'A short drop is all you can afford.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      LevelLine([v(-3, -1.0), v(1, -1.0)]),
      floor(),
      LevelLine([v(0.6, 7.38), v(5, 7.38)], tag: 'red'),
    ],
    things: [Thing('ball', ThingKind.ball, v(0.55, -1.42))],
    inkLimit: 1.7,
    solution: [
      [v(-0.7, -3.4), v(0.25, -2.3)],
    ],
    starInk: 1.6,
  ),
  DrawLevel(
    title: 'One line only: balance the see-saw',
    hint: 'The box is heavy. You’ll need a big scribble in one go.',
    goal: const BalanceGoal('plank', 3),
    lines: [
      LevelLine([v(-2.35, 2.83), v(-1.85, 2.83)]),
      LevelLine([v(1.85, 2.31), v(2.35, 2.31)]),
    ],
    things: [
      Thing('plank', ThingKind.plank, v(0, 2.0), size: 2.2, halfHeight: 0.12, pivot: true),
      Thing('box', ThingKind.box, v(-1.7, 1.53), size: 0.35, halfHeight: 0.35, density: 2),
    ],
    maxStrokes: 1,
    solution: [
      [v(1.2, 1.6), v(2.1, 1.6), v(1.2, 1.4), v(2.1, 1.4), v(1.2, 1.2), v(2.1, 1.2), v(1.2, 1.0), v(2.1, 1.0), v(1.2, 0.8), v(2.1, 0.8)],
    ],
    starInk: 8,
  ),
  DrawLevel(
    title: 'One line only: make the balls touch',
    hint: 'Steer the falling ball into its friend’s basket.',
    goal: const TouchGoal('ball', 'pal'),
    lines: [
      floor(),
      LevelLine([v(1.4, 6.3), v(1.4, 7.5)]),
      LevelLine([v(3.4, 3.5), v(3.4, 7.5)]),
      peg(-2.0, 2.0),
      peg(1.0, 4.0),
    ],
    things: [
      Thing('ball', ThingKind.ball, v(-2.9, -3.5)),
      Thing('pal', ThingKind.ball, v(2.4, 7.04), size: 0.4),
    ],
    maxStrokes: 1,
    solution: [
      [v(-3.4, 0.87), v(1.5, 4.13)],
    ],
    starInk: 6,
  ),
  DrawLevel(
    title: 'Topple all five dominoes onto the red wall',
    hint: 'A long swing from the pin starts the chain.',
    goal: const TouchGoal('d5', 'red'),
    lines: [
      floor(),
      LevelLine([v(3.05, 5.4), v(3.05, 7.5)], tag: 'red'),
    ],
    pins: [v(-2.8, 4.5)],
    things: [
      Thing('d1', ThingKind.box, v(-1.6, 6.84), size: 0.12, halfHeight: 0.6),
      Thing('d2', ThingKind.box, v(-0.7, 6.84), size: 0.12, halfHeight: 0.6),
      Thing('d3', ThingKind.box, v(0.2, 6.84), size: 0.12, halfHeight: 0.6),
      Thing('d4', ThingKind.box, v(1.1, 6.84), size: 0.12, halfHeight: 0.6),
      Thing('d5', ThingKind.box, v(2.0, 6.84), size: 0.12, halfHeight: 0.6),
    ],
    inkLimit: 3,
    solution: [
      [v(-2.8, 4.5), v(-5.0, 4.5)],
    ],
    starInk: 2.4,
  ),
  DrawLevel(
    title: 'Low on ink: shield the egg for 4 seconds',
    hint: 'A small, steep roof is enough.',
    goal: const ProtectGoal('egg', ['rock1', 'rock2', 'rock3'], 4),
    lines: [
      floor(),
      LevelLine([v(-1, 4.5), v(1, 4.5)]),
      peg(-0.9, 3.4),
      peg(0.9, 3.4),
    ],
    things: [
      Thing('egg', ThingKind.egg, v(0, 4.13), size: 0.3),
      Thing('rock1', ThingKind.ball, v(-0.4, -2.6), size: 0.28, density: 2),
      Thing('rock2', ThingKind.ball, v(0.3, -3.6), size: 0.28, density: 2),
      Thing('rock3', ThingKind.ball, v(0.0, -4.5), size: 0.28, density: 2),
    ],
    inkLimit: 3.2,
    solution: [
      [v(-1.2, 3.2), v(0, 2.6), v(1.2, 3.2)],
    ],
    starInk: 2.8,
  ),
  DrawLevel(
    title: 'Tip the box into the basket',
    hint: 'Weigh down the far end so the box slides the right way.',
    goal: const ReachGoal('box', -3.0, 3.6, -1.0, 4.95),
    lines: [
      LevelLine([v(1.45, 1.68), v(1.85, 1.68)]),
      LevelLine([v(-3.1, 3.6), v(-3.1, 5.05), v(-0.9, 5.05), v(-0.9, 3.6)]),
    ],
    things: [
      Thing('plank', ThingKind.plank, v(0, 1.5), size: 1.8, halfHeight: 0.12, pivot: true),
      Thing('box', ThingKind.box, v(0.9, 0.98), size: 0.4, halfHeight: 0.4),
    ],
    solution: [
      [v(-1.7, 0.9), v(-0.9, 0.9), v(-1.7, 0.6), v(-0.9, 0.6), v(-1.7, 0.3), v(-0.9, 0.3)],
    ],
    starInk: 5,
  ),
  DrawLevel(
    title: 'Grand finale: get the ball into the basket',
    hint: 'Bridge the gap, then let it roll off the end.',
    goal: const ReachGoal('ball', 3.4, 2.9, 4.9, 4.45),
    lines: [
      LevelLine([v(-5, -1.5), v(-2.2, -0.4)]),
      LevelLine([v(0.8, -0.2), v(3.0, -0.2)]),
      LevelLine([v(3.3, 2.8), v(3.3, 4.55), v(5.0, 4.55), v(5.0, 0.5)]),
    ],
    things: [Thing('ball', ThingKind.ball, v(-4.4, -1.75))],
    maxStrokes: 2,
    inkLimit: 5,
    solution: [
      [v(-2.6, -0.75), v(1.2, -0.45)],
    ],
    starInk: 4.2,
  ),
  // ---------------- Set 4: Expert ----------------
  DrawLevel(
    title: 'Keep the ball off the red floor for 4 seconds',
    hint: 'Hang a cup between the pegs.',
    goal: const ProtectGoal('ball', ['red'], 4),
    lines: [
      LevelLine([v(-5.2, 7.5), v(5.2, 7.5)], tag: 'red'),
      peg(-2.0, 2.5),
      peg(0.4, 2.5),
    ],
    things: [Thing('ball', ThingKind.ball, v(-0.8, -3.5))],
    solution: [
      [v(-2.6, 1.6), v(-2.2, 2.3), v(-0.8, 2.6), v(0.6, 2.3), v(1.0, 1.6)],
    ],
    starInk: 5,
  ),
  DrawLevel(
    title: 'Two gaps: make the ball touch the red wall',
    hint: 'Each gap needs its own bridge.',
    goal: const TouchGoal('ball', 'red'),
    lines: [
      LevelLine([v(-5, -1.2), v(-3.0, -0.4)]),
      LevelLine([v(-0.9, 0.0), v(0.9, 0.25)]),
      LevelLine([v(3.0, 0.5), v(5, 0.5)]),
      LevelLine([v(4.75, -0.7), v(4.75, 0.5)], tag: 'red'),
    ],
    things: [Thing('ball', ThingKind.ball, v(-4.5, -1.45))],
    solution: [
      [v(-3.4, -0.75), v(-0.5, -0.28)],
      [v(0.5, -0.05), v(3.4, 0.25)],
    ],
    starStrokes: 2,
    starInk: 6.5,
  ),
  DrawLevel(
    title: 'Get the ball into the basket on the left',
    hint: 'A ramp on the pegs sends it the other way.',
    goal: const ReachGoal('ball', -4.6, 5.9, -2.6, 7.45),
    lines: [
      floor(),
      LevelLine([v(-2.5, 6.0), v(-2.5, 7.5)]),
      LevelLine([v(-4.7, 5.0), v(-4.7, 7.5)]),
      peg(2.4, 1.0),
      peg(-0.6, 3.4),
    ],
    things: [Thing('ball', ThingKind.ball, v(2.0, -3.0))],
    solution: [
      [v(2.9, 0.55), v(-1.0, 3.25)],
    ],
    starInk: 5.5,
  ),
  DrawLevel(
    title: 'Stop the ball in the green zone',
    hint: 'A little wall on the far side of the dip.',
    goal: const ReachGoal('ball', -0.8, 4.4, 1.8, 5.4),
    lines: [
      LevelLine([v(-5, 1.0), v(-1.0, 5.0), v(1.5, 5.0), v(2.5, 4.4), v(5, 4.4)]),
    ],
    things: [Thing('ball', ThingKind.ball, v(-4.6, 0.55))],
    solution: [
      [v(1.55, 3.4), v(1.55, 4.75), v(1.0, 4.75)],
    ],
    starInk: 2.5,
  ),
  DrawLevel(
    title: 'Stop the rocks reaching the egg for 4 seconds',
    hint: 'A wide, low wedge on the floor won’t tip over.',
    goal: const ProtectGoal('egg', ['rock1', 'rock2'], 4),
    lines: [
      floor(),
      LevelLine([v(-5, 3.0), v(-1.5, 7.5)]),
    ],
    things: [
      Thing('egg', ThingKind.egg, v(2.6, 7.13), size: 0.3),
      Thing('rock1', ThingKind.ball, v(-4.5, 2.4), size: 0.3, density: 2),
      Thing('rock2', ThingKind.ball, v(-3.9, 3.0), size: 0.3, density: 2),
    ],
    solution: [
      [v(0.2, 7.3), v(1.6, 7.3), v(1.2, 6.2), v(0.2, 7.3)],
    ],
    starInk: 4.5,
  ),
  DrawLevel(
    title: 'Knock the far box off the table',
    hint: 'Swing into the near box and it shoves the far one.',
    goal: const OffGoal('far'),
    lines: [
      LevelLine([v(-1.5, 2.0), v(1.45, 2.0)]),
    ],
    pins: [v(-0.6, -1.0)],
    things: [
      Thing('near', ThingKind.box, v(0.25, 1.64), size: 0.3, halfHeight: 0.3),
      Thing('far', ThingKind.box, v(1.3, 1.64), size: 0.3, halfHeight: 0.3),
    ],
    solution: [
      [v(-0.6, -1.0), v(-3.3, -1.0)],
    ],
    starInk: 3,
  ),
  DrawLevel(
    title: 'Swing the ball into the basket',
    hint: 'A long swing from the pin knocks it off the shelf.',
    goal: const ReachGoal('ball', 1.6, 5.9, 4.0, 7.45),
    lines: [
      floor(),
      LevelLine([v(-1.0, 3.0), v(1.0, 3.0)]),
      LevelLine([v(1.5, 6.0), v(1.5, 7.5)]),
      LevelLine([v(4.1, 5.0), v(4.1, 7.5)]),
    ],
    pins: [v(0.0, -1.0)],
    things: [Thing('ball', ThingKind.ball, v(0.3, 2.59))],
    solution: [
      [v(0.0, -1.0), v(-3.4, -1.0)],
    ],
    starInk: 3.3,
  ),
  DrawLevel(
    title: 'Catch the egg on the side ledge',
    hint: 'A short slide from the pegs steers it onto the ledge.',
    goal: const ProtectGoal('egg', ['floor'], 4),
    lines: [
      floor(),
      LevelLine([v(2.0, 3.6), v(4.8, 3.6), v(4.8, 3.0)]),
      peg(-0.8, 1.6),
      peg(1.6, 3.0),
    ],
    things: [Thing('egg', ThingKind.egg, v(-0.4, -3.2), size: 0.3)],
    inkLimit: 4,
    solution: [
      [v(-1.3, 1.25), v(2.0, 2.75)],
    ],
    starInk: 3.8,
  ),
];
