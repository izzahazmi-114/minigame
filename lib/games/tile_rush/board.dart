import 'dart:math';

/// One tile on the board. Grid coordinates move in steps of 0.5, so tiles on
/// higher layers can sit across the gap between two tiles below them.
class BoardTile {
  BoardTile({required this.id, required this.kind, required this.gx, required this.gy, required this.layer});

  final int id;
  final int kind;
  final double gx;
  final double gy;
  final int layer;

  /// True once the tile has left the board (it is in the tray or cleared).
  bool picked = false;

  bool overlaps(BoardTile other) => (gx - other.gx).abs() < 1 && (gy - other.gy).abs() < 1;
}

class PickResult {
  const PickResult({required this.matched, required this.lost, required this.won});

  /// The three tiles cleared by this pick, or empty if nothing matched.
  final List<BoardTile> matched;
  final bool lost;
  final bool won;
}

/// The rules of Tile Rush, with no drawing code.
class TileRushBoard {
  TileRushBoard(this.tiles);

  /// Builds a level. Later levels have more tiles, more kinds and taller stacks.
  factory TileRushBoard.generate(int level, Random rng) {
    final kinds = min<int>(4 + level, maxKinds);
    final target = 3 * min<int>(8 + 4 * (level - 1), 30);
    final positions = _layout(target, rng);
    final count = positions.length - positions.length % 3;

    final deck = <int>[];
    for (var i = 0; deck.length < count; i++) {
      final kind = i % kinds;
      deck.addAll([kind, kind, kind]);
    }
    deck.shuffle(rng);

    return TileRushBoard([
      for (var i = 0; i < count; i++)
        BoardTile(id: i, kind: deck[i], gx: positions[i].$1, gy: positions[i].$2, layer: positions[i].$3),
    ]);
  }

  static const int traySize = 7;
  static const int maxKinds = 12;
  static const int columns = 7;
  static const int rows = 7;

  final List<BoardTile> tiles;
  final List<BoardTile> tray = [];

  /// A tile can be picked when no tile on a higher layer covers it.
  bool isFree(BoardTile tile) {
    if (tile.picked) return false;
    for (final other in tiles) {
      if (!other.picked && other.layer > tile.layer && other.overlaps(tile)) return false;
    }
    return true;
  }

  bool get isCleared => tiles.every((t) => t.picked) && tray.isEmpty;

  /// Moves [tile] into the tray. Returns null if the tile cannot be picked.
  PickResult? pick(BoardTile tile) {
    if (!isFree(tile) || tray.length >= traySize) return null;
    tile.picked = true;

    // Keep matching kinds next to each other in the tray.
    final lastSame = tray.lastIndexWhere((t) => t.kind == tile.kind);
    tray.insert(lastSame == -1 ? tray.length : lastSame + 1, tile);

    final same = tray.where((t) => t.kind == tile.kind).toList();
    final matched = same.length >= 3 ? same.take(3).toList() : <BoardTile>[];
    tray.removeWhere(matched.contains);

    return PickResult(matched: matched, lost: tray.length >= traySize, won: isCleared);
  }

  /// Picks positions for [target] tiles, spread over up to five layers. Each
  /// layer is a smaller grid shifted by half a tile, and only uses spots that
  /// rest on a tile below.
  static List<(double, double, int)> _layout(int target, Random rng) {
    const shares = [0.42, 0.28, 0.18, 0.08, 0.04];
    final placed = <(double, double, int)>[];
    var carry = 0;

    for (var layer = 0; layer < shares.length; layer++) {
      final offset = layer * 0.5;
      final candidates = <(double, double, int)>[];
      for (var gy = offset; gy <= rows - 1 - offset; gy++) {
        for (var gx = offset; gx <= columns - 1 - offset; gx++) {
          final supported =
              layer == 0 ||
              placed.any((p) => p.$3 == layer - 1 && (p.$1 - gx).abs() < 1 && (p.$2 - gy).abs() < 1);
          if (supported) candidates.add((gx, gy, layer));
        }
      }
      candidates.shuffle(rng);

      final remaining = target - placed.length;
      final want = layer == shares.length - 1 ? remaining : (target * shares[layer]).round() + carry;
      final take = min(min(want, remaining), candidates.length);
      carry = want - take;
      placed.addAll(candidates.take(take));
    }
    return placed;
  }
}
