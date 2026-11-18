import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/games/tile_rush/board.dart';

BoardTile _tile(int id, int kind, double gx, {int layer = 0, double gy = 0}) =>
    BoardTile(id: id, kind: kind, gx: gx, gy: gy, layer: layer);

void main() {
  test('a tile covered by a higher tile cannot be picked', () {
    final bottom = _tile(0, 0, 0);
    final top = _tile(1, 1, 0.5, layer: 1);
    final board = TileRushBoard([bottom, top]);

    expect(board.isFree(bottom), isFalse);
    expect(board.pick(bottom), isNull);
    expect(board.isFree(top), isTrue);

    board.pick(top);
    expect(board.isFree(bottom), isTrue);
  });

  test('three of a kind clear from the tray and win when the board is empty', () {
    final board = TileRushBoard([_tile(0, 2, 0), _tile(1, 2, 2), _tile(2, 2, 4)]);
    board.pick(board.tiles[0]);
    board.pick(board.tiles[1]);
    expect(board.tray.length, 2);

    final result = board.pick(board.tiles[2])!;
    expect(result.matched.length, 3);
    expect(board.tray, isEmpty);
    expect(result.won, isTrue);
  });

  test('matching kinds sit together in the tray', () {
    final board = TileRushBoard([_tile(0, 1, 0), _tile(1, 2, 2), _tile(2, 1, 4)]);
    for (final t in [...board.tiles]) {
      board.pick(t);
    }
    expect(board.tray.map((t) => t.kind), [1, 1, 2]);
  });

  test('filling all seven slots loses', () {
    final board = TileRushBoard([for (var i = 0; i < 7; i++) _tile(i, i, i * 2.0)]);
    PickResult? last;
    for (final t in [...board.tiles]) {
      last = board.pick(t);
    }
    expect(last!.lost, isTrue);
  });

  test('generated levels use whole triples and grow each level', () {
    final rng = Random(1);
    var previous = 0;
    for (var level = 1; level <= 6; level++) {
      final board = TileRushBoard.generate(level, rng);
      final counts = <int, int>{};
      for (final t in board.tiles) {
        counts[t.kind] = (counts[t.kind] ?? 0) + 1;
      }
      expect(counts.values.every((c) => c % 3 == 0), isTrue, reason: 'level $level');
      expect(board.tiles.length, greaterThanOrEqualTo(previous));
      expect(board.tiles.any(board.isFree), isTrue);
      previous = board.tiles.length;
    }
  });
}
