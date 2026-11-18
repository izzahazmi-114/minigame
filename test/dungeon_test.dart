import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/dungeon_dash/dungeon.dart';

/// A floor with no walls, spikes, coins or slimes, for setting up exact cases.
DungeonState _emptyFloor() {
  final s = DungeonState(rng: Random(3));
  s.walls = List.generate(DungeonState.height, (_) => List.filled(DungeonState.width, false));
  s.coins.clear();
  s.spikes.clear();
  s.slimes.clear();
  s.player = (x: 3, y: 8);
  s.exit = (x: 3, y: 0);
  s.turn = 0;
  return s;
}

void main() {
  test('every generated floor has a path from the start to the stairs', () {
    final s = DungeonState(rng: Random(7));
    for (var i = 0; i < 200; i++) {
      s.floor = 1 + i % 12;
      s.generateFloor();
      final seen = <Pos>{s.player};
      final todo = [s.player];
      while (todo.isNotEmpty) {
        final p = todo.removeLast();
        for (final d in Dir.values) {
          final n = step(p, d);
          if (s.isOpen(n) && seen.add(n)) todo.add(n);
        }
      }
      expect(seen.contains(s.exit), isTrue);
    }
  });

  test('walls and the edge block movement without using a turn', () {
    final s = _emptyFloor();
    s.walls[7][3] = true;
    expect(s.move(Dir.up).moved, isFalse);
    expect(s.move(Dir.down).moved, isFalse);
    expect(s.turn, 0);
    expect(s.move(Dir.left).moved, isTrue);
    expect(s.turn, 1);
  });

  test('coins are collected and stairs lead to the next floor', () {
    final s = _emptyFloor();
    s.coins.add((x: 3, y: 7));
    s.exit = (x: 3, y: 6);
    expect(s.move(Dir.up).coin, isTrue);
    expect(s.coinsCollected, 1);
    final result = s.move(Dir.up);
    expect(result.descended, isTrue);
    expect(s.floor, 2);
  });

  test('raised spikes hurt, lowered spikes are safe', () {
    final s = _emptyFloor();
    // After one move turn is 1, so phase 2 means raised (1 + 2) % 3 == 0.
    s.spikes.add(Spike((x: 3, y: 7), 2));
    expect(s.move(Dir.up).damage, 1);
    expect(s.hearts, 2);

    final safe = _emptyFloor();
    safe.spikes.add(Spike((x: 3, y: 7), 0));
    expect(safe.move(Dir.up).damage, 0);
  });

  test('walking into a slime squashes it and costs a heart; three hits end the run', () {
    final s = _emptyFloor();
    s.slimes.addAll([Slime((x: 3, y: 7)), Slime((x: 3, y: 6)), Slime((x: 3, y: 5))]);
    s.move(Dir.up);
    expect(s.slimes.length, lessThan(3));
    expect(s.hearts, lessThan(3));
    var died = false;
    for (var i = 0; i < 4 && !died; i++) {
      died = s.move(Dir.up).died;
    }
    expect(died, isTrue);
    expect(s.hearts, 0);
  });
}
