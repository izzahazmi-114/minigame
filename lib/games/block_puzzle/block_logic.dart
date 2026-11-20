import 'dart:math';

// The rules of Block Puzzle, with no drawing code.
//
// Drop shapes onto a 10×10 board. A full row or column clears. You get
// three shapes at a time; when none of them fits anywhere, the game is over.

class BlockShape {
  const BlockShape(this.cells, this.color, {this.weight = 2});

  /// (column, row) offsets from the top-left.
  final List<(int, int)> cells;
  final int color;

  /// How often it is dealt, relative to the others.
  final int weight;

  int get width => cells.fold(0, (m, c) => max(m, c.$1 + 1));
  int get height => cells.fold(0, (m, c) => max(m, c.$2 + 1));
}

List<(int, int)> _rect(int w, int h) => [for (var y = 0; y < h; y++) for (var x = 0; x < w; x++) (x, y)];

final List<BlockShape> blockShapes = [
  BlockShape(_rect(1, 1), 0, weight: 2),
  BlockShape(_rect(2, 1), 1, weight: 3),
  BlockShape(_rect(1, 2), 1, weight: 3),
  BlockShape(_rect(3, 1), 2, weight: 3),
  BlockShape(_rect(1, 3), 2, weight: 3),
  BlockShape(_rect(4, 1), 3, weight: 2),
  BlockShape(_rect(1, 4), 3, weight: 2),
  BlockShape(_rect(5, 1), 4, weight: 1),
  BlockShape(_rect(1, 5), 4, weight: 1),
  BlockShape(_rect(2, 2), 5, weight: 3),
  BlockShape(_rect(3, 3), 6, weight: 1),
  // Small corners.
  const BlockShape([(0, 0), (0, 1), (1, 1)], 7),
  const BlockShape([(1, 0), (0, 1), (1, 1)], 7),
  const BlockShape([(0, 0), (1, 0), (0, 1)], 7),
  const BlockShape([(0, 0), (1, 0), (1, 1)], 7),
  // L shapes.
  const BlockShape([(0, 0), (0, 1), (0, 2), (1, 2)], 8),
  const BlockShape([(1, 0), (1, 1), (1, 2), (0, 2)], 8),
  const BlockShape([(0, 0), (1, 0), (2, 0), (0, 1)], 8),
  const BlockShape([(0, 0), (1, 0), (2, 0), (2, 1)], 8),
  // T shapes.
  const BlockShape([(0, 0), (1, 0), (2, 0), (1, 1)], 9),
  const BlockShape([(1, 0), (0, 1), (1, 1), (2, 1)], 9),
  // S and Z.
  const BlockShape([(1, 0), (2, 0), (0, 1), (1, 1)], 10, weight: 1),
  const BlockShape([(0, 0), (1, 0), (1, 1), (2, 1)], 10, weight: 1),
  // Big corners.
  const BlockShape([(0, 0), (0, 1), (0, 2), (1, 2), (2, 2)], 11, weight: 1),
  const BlockShape([(0, 0), (1, 0), (2, 0), (0, 1), (0, 2)], 11, weight: 1),
];

/// What a placement did.
class PlaceResult {
  PlaceResult(this.points, this.rows, this.cols, this.cleared);
  final int points;
  final List<int> rows;
  final List<int> cols;

  /// Cells cleared, for effects.
  final List<(int, int)> cleared;
  int get lines => rows.length + cols.length;
}

class BlockBoard {
  BlockBoard({Random? rng}) : _rng = rng ?? Random();

  static const int size = 10;
  final Random _rng;

  /// Colour + 1 for filled cells, 0 for empty.
  final List<int> cells = List.filled(size * size, 0);

  /// The three shapes on offer; null once used.
  List<BlockShape?> tray = [null, null, null];

  /// Placements in a row that cleared something.
  int streak = 0;
  int score = 0;
  int linesCleared = 0;

  int at(int x, int y) => cells[y * size + x];

  void reset() {
    cells.fillRange(0, cells.length, 0);
    streak = 0;
    score = 0;
    linesCleared = 0;
    deal();
  }

  BlockShape randomShape() {
    final total = blockShapes.fold(0, (a, s) => a + s.weight);
    var r = _rng.nextInt(total);
    for (final s in blockShapes) {
      r -= s.weight;
      if (r < 0) return s;
    }
    return blockShapes.first;
  }

  void deal() {
    tray = [randomShape(), randomShape(), randomShape()];
  }

  bool canPlace(BlockShape s, int x, int y) {
    for (final (dx, dy) in s.cells) {
      final cx = x + dx, cy = y + dy;
      if (cx < 0 || cy < 0 || cx >= size || cy >= size) return false;
      if (at(cx, cy) != 0) return false;
    }
    return true;
  }

  bool fitsAnywhere(BlockShape s) {
    for (var y = 0; y <= size - s.height; y++) {
      for (var x = 0; x <= size - s.width; x++) {
        if (canPlace(s, x, y)) return true;
      }
    }
    return false;
  }

  /// True when no shape left in the tray fits.
  bool get stuck => tray.whereType<BlockShape>().every((s) => !fitsAnywhere(s));

  /// Places tray shape [slot] at (x, y). Returns null if it doesn't fit.
  PlaceResult? place(int slot, int x, int y) {
    final s = tray[slot];
    if (s == null || !canPlace(s, x, y)) return null;
    for (final (dx, dy) in s.cells) {
      cells[(y + dy) * size + x + dx] = s.color + 1;
    }
    final rows = [for (var r = 0; r < size; r++) if (List.generate(size, (c) => at(c, r)).every((v) => v != 0)) r];
    final cols = [for (var c = 0; c < size; c++) if (List.generate(size, (r) => at(c, r)).every((v) => v != 0)) c];
    final cleared = <(int, int)>{};
    for (final r in rows) {
      for (var c = 0; c < size; c++) {
        cleared.add((c, r));
      }
    }
    for (final c in cols) {
      for (var r = 0; r < size; r++) {
        cleared.add((c, r));
      }
    }
    for (final (c, r) in cleared) {
      cells[r * size + c] = 0;
    }
    final lines = rows.length + cols.length;
    streak = lines > 0 ? streak + 1 : 0;
    // A cell per block, then 10 per line, more for several at once and for
    // keeping a streak going.
    final points = s.cells.length + (lines == 0 ? 0 : lines * 10 * lines + (streak - 1) * 10);
    score += points;
    linesCleared += lines;
    tray[slot] = null;
    if (tray.every((t) => t == null)) deal();
    return PlaceResult(points, rows, cols, cleared.toList());
  }
}
