import 'bridge_logic.dart';

/// All the levels, easiest first. Every known answer is checked by the tests.
final List<BridgeLevel> bridgeLevels = [
  BridgeLevel(
    name: 'First gap',
    ground: [
      Ground([bv(-5.2, 2), bv(-1.5, 2)]),
      Ground([bv(1.5, 2), bv(5.2, 2)]),
    ],
    start: bv(-4.2, 1.48),
    flagX: 3.8,
    solution: [
      [bv(-1.42, 2.1), bv(1.42, 2.1)],
    ],
    starInk: 3.2,
  ),
  BridgeLevel(
    name: 'Downhill',
    ground: [
      Ground([bv(-5.2, 0.5), bv(-1.8, 0.5)]),
      Ground([bv(1.8, 1.9), bv(5.2, 1.9)]),
    ],
    start: bv(-4.2, -0.02),
    flagX: 3.8,
    solution: [
      [bv(-1.72, 0.6), bv(1.68, 1.83)],
    ],
    starInk: 5,
  ),
  BridgeLevel(
    name: 'Uphill',
    ground: [
      Ground([bv(-5.2, 3), bv(-1.5, 3)]),
      Ground([bv(1.5, 1.6), bv(5.2, 1.6)]),
    ],
    start: bv(-4.2, 2.48),
    flagX: 3.8,
    solution: [
      [bv(-1.42, 3.1), bv(1.42, 1.7)],
    ],
    starInk: 3.6,
  ),
  BridgeLevel(
    name: 'Island hop',
    ground: [
      Ground([bv(-5.2, 2), bv(-2.8, 2)]),
      Ground([bv(-0.9, 2), bv(0.9, 2)]),
      Ground([bv(2.8, 2), bv(5.2, 2)]),
    ],
    start: bv(-4.3, 1.48),
    flagX: 4.2,
    solution: [
      [bv(-2.72, 2.1), bv(-0.98, 2.1)],
      [bv(0.98, 2.1), bv(2.72, 2.1)],
    ],
    starInk: 4,
  ),
  BridgeLevel(
    name: 'Spike pit',
    ground: [
      Ground([bv(-5.2, 1), bv(-2, 1), bv(-2, 5)]),
      Ground([bv(2, 5), bv(2, 1), bv(5.2, 1)]),
      Ground([bv(-2, 5), bv(2, 5)], danger: true),
    ],
    start: bv(-4.2, 0.48),
    flagX: 3.8,
    solution: [
      [bv(-1.88, 1.1), bv(1.88, 1.1)],
    ],
    starInk: 4.2,
  ),
  BridgeLevel(
    name: 'Over the wall',
    ground: [
      Ground([bv(-5.2, 3), bv(-0.3, 3), bv(-0.3, 1.9), bv(0.3, 1.9), bv(0.3, 3), bv(5.2, 3)]),
    ],
    start: bv(-4.2, 2.48),
    flagX: 3.8,
    solution: [
      [bv(-3.2, 2.88), bv(-0.42, 1.86)],
      [bv(0.42, 1.86), bv(3.0, 2.88)],
    ],
    starInk: 7,
  ),
  BridgeLevel(
    name: 'Duck under the cloud',
    ground: [
      Ground([bv(-5.2, 2), bv(-1.5, 2)]),
      Ground([bv(1.5, 2), bv(5.2, 2)]),
    ],
    noInk: [NoInk(-0.5, 0.8, 0.5, 2.3)],
    start: bv(-4.2, 1.48),
    flagX: 3.8,
    solution: [
      [bv(-1.42, 2.1), bv(-1.0, 2.3), bv(-0.5, 2.46), bv(0.5, 2.46), bv(1.0, 2.3), bv(1.42, 2.1)],
    ],
    starInk: 3.6,
  ),
  BridgeLevel(
    name: 'Big jump',
    ground: [
      Ground([bv(-5.2, 1.5), bv(-1.0, 1.5)]),
      Ground([bv(0.8, 1.5), bv(5.2, 1.5)]),
    ],
    noInk: [NoInk(-0.9, -6, 0.7, 9)],
    start: bv(-4.3, 0.98),
    flagX: 4.0,
    speed: 16,
    solution: [
      [bv(-3.4, 1.38), bv(-1.05, 0.6)],
    ],
    starInk: 1.8,
  ),
  BridgeLevel(
    name: 'Ink diet',
    ground: [
      Ground([bv(-5.2, 2), bv(-2, 2)]),
      Ground([bv(2, 2), bv(5.2, 2)]),
    ],
    start: bv(-4.2, 1.48),
    flagX: 3.8,
    inkLimit: 4.3,
    solution: [
      [bv(-1.92, 2.1), bv(1.92, 2.1)],
    ],
    starInk: 3.95,
  ),
  BridgeLevel(
    name: 'Spike island',
    ground: [
      Ground([bv(-5.2, 1), bv(-2.6, 1), bv(-2.6, 5)]),
      Ground([bv(-0.6, 5), bv(-0.6, 1), bv(0.6, 1), bv(0.6, 5)]),
      Ground([bv(2.6, 5), bv(2.6, 1), bv(5.2, 1)]),
      Ground([bv(-2.6, 5), bv(-0.6, 5)], danger: true),
      Ground([bv(0.6, 5), bv(2.6, 5)], danger: true),
    ],
    start: bv(-4.3, 0.48),
    flagX: 4.2,
    solution: [
      [bv(-2.48, 1.1), bv(-0.72, 1.1)],
      [bv(0.72, 1.1), bv(2.48, 1.1)],
    ],
    starInk: 3.8,
  ),
  BridgeLevel(
    name: 'Downhill spikes',
    ground: [
      Ground([bv(-5.2, 0.5), bv(-1.8, 0.5), bv(-1.8, 5)]),
      Ground([bv(1.8, 5), bv(1.8, 1.9), bv(5.2, 1.9)]),
      Ground([bv(-1.8, 5), bv(1.8, 5)], danger: true),
    ],
    start: bv(-4.2, -0.02),
    flagX: 3.8,
    solution: [
      [bv(-1.68, 0.6), bv(1.68, 1.83)],
    ],
    starInk: 4,
  ),
  BridgeLevel(
    name: 'Grand jump',
    ground: [
      Ground([bv(-5.2, 1.5), bv(-1.0, 1.5), bv(-1.0, 5)]),
      Ground([bv(0.8, 5), bv(0.8, 2.0), bv(5.2, 2.0)]),
      Ground([bv(-1.0, 5), bv(0.8, 5)], danger: true),
    ],
    noInk: [NoInk(-0.9, -6, 0.7, 9)],
    start: bv(-4.3, 0.98),
    flagX: 4.0,
    speed: 16,
    solution: [
      [bv(-3.4, 1.38), bv(-1.12, 0.62)],
    ],
    starInk: 2.6,
  ),
];
