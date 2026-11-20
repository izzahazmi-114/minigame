import 'dart:math';

/// The rules of Lantern Lights, with no drawing code.
///
/// A square grid of lanterns. Tapping one flips it and its four neighbours.
/// The puzzle is solved when every lantern is dark.
class LanternGrid {
  LanternGrid(this.size) : lit = List.filled(size * size, false);

  final int size;
  final List<bool> lit;

  bool get solved => !lit.contains(true);
  int get litCount => lit.where((l) => l).length;

  List<int> affected(int i) {
    final r = i ~/ size, c = i % size;
    return [
      i,
      if (r > 0) i - size,
      if (r < size - 1) i + size,
      if (c > 0) i - 1,
      if (c < size - 1) i + 1,
    ];
  }

  void press(int i) {
    for (final j in affected(i)) {
      lit[j] = !lit[j];
    }
  }

  /// The fewest taps that turn every lantern off, or null if it can't be
  /// done. Tap order never matters and tapping twice cancels out, so this
  /// is a system of equations over on/off (GF(2)); free choices are tried
  /// to find the shortest answer.
  List<int>? solve() {
    final n = size * size;
    // Each row: which taps flip this lantern, then whether it's lit now.
    final rows = [
      for (var i = 0; i < n; i++) [for (var j = 0; j < n; j++) affected(j).contains(i), lit[i]],
    ];
    final pivotCol = <int>[];
    var r = 0;
    for (var col = 0; col < n && r < n; col++) {
      final p = rows.indexWhere((row) => row[col], r);
      if (p < 0) continue;
      final tmp = rows[r];
      rows[r] = rows[p];
      rows[p] = tmp;
      for (var k = 0; k < n; k++) {
        if (k != r && rows[k][col]) {
          for (var j = col; j <= n; j++) {
            rows[k][j] = rows[k][j] != rows[r][j];
          }
        }
      }
      pivotCol.add(col);
      r++;
    }
    // A row of all zeros asking for a 1 means no solution.
    for (var k = r; k < n; k++) {
      if (rows[k][n]) return null;
    }
    final free = [for (var c = 0; c < n; c++) if (!pivotCol.contains(c)) c];
    List<int>? best;
    for (var mask = 0; mask < 1 << free.length; mask++) {
      final x = List.filled(n, false);
      for (var f = 0; f < free.length; f++) {
        x[free[f]] = (mask >> f) & 1 == 1;
      }
      for (var k = 0; k < pivotCol.length; k++) {
        var v = rows[k][n];
        for (final f in free) {
          if (rows[k][f] && x[f]) v = !v;
        }
        x[pivotCol[k]] = v;
      }
      final taps = [for (var i = 0; i < n; i++) if (x[i]) i];
      if (best == null || taps.length < best.length) best = taps;
    }
    return best;
  }

  /// A puzzle made by tapping random lanterns on a dark grid, so it can
  /// always be solved.
  static LanternGrid generate(int size, int taps, Random rng) {
    while (true) {
      final g = LanternGrid(size);
      final picks = <int>{};
      while (picks.length < taps) {
        picks.add(rng.nextInt(size * size));
      }
      for (final p in picks) {
        g.press(p);
      }
      if (!g.solved && g.litCount >= 3) return g;
    }
  }

  /// Grid size and scramble taps for [level] (1-based).
  static (int, int) levelSpec(int level) => switch (level) {
    1 => (3, 2),
    2 => (3, 3),
    3 => (4, 3),
    4 => (4, 4),
    5 => (4, 5),
    _ => (5, min(10, level - 1)),
  };
}
