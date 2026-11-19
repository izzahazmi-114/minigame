import 'dart:math';

/// Sudoku puzzles and checking, with no drawing code. Cells are 0–80,
/// row-major; 0 means empty.
class Sudoku {
  Sudoku({Random? rng}) : _rng = rng ?? Random();

  final Random _rng;

  final List<int> solution = List.filled(81, 0);
  final List<int> cells = List.filled(81, 0);

  /// Cells filled at the start; these can't be changed.
  final List<bool> given = List.filled(81, false);

  /// Clues left for each level, from easy towards hard.
  static int cluesFor(int level) => max(26, 40 - (level - 1) * 3);

  /// Builds a fresh puzzle with a single solution and [clues] givens.
  void generate({int clues = 36}) {
    solution.fillRange(0, 81, 0);
    _fill(solution, 0);
    cells.setAll(0, solution);

    final order = List.generate(81, (i) => i)..shuffle(_rng);
    var filled = 81;
    for (final i in order) {
      if (filled <= clues) break;
      final keep = cells[i];
      cells[i] = 0;
      if (countSolutions(cells, limit: 2) != 1) {
        cells[i] = keep;
      } else {
        filled--;
      }
    }
    for (var i = 0; i < 81; i++) {
      given[i] = cells[i] != 0;
    }
  }

  bool _fill(List<int> g, int i) {
    if (i == 81) return true;
    final digits = List.generate(9, (d) => d + 1)..shuffle(_rng);
    for (final d in digits) {
      if (canPlace(g, i, d)) {
        g[i] = d;
        if (_fill(g, i + 1)) return true;
      }
    }
    g[i] = 0;
    return false;
  }

  static bool canPlace(List<int> g, int i, int d) {
    final r = i ~/ 9, c = i % 9;
    for (var k = 0; k < 9; k++) {
      if (g[r * 9 + k] == d || g[k * 9 + c] == d) return false;
    }
    final br = r - r % 3, bc = c - c % 3;
    for (var y = br; y < br + 3; y++) {
      for (var x = bc; x < bc + 3; x++) {
        if (g[y * 9 + x] == d) return false;
      }
    }
    return true;
  }

  /// Counts solutions of [grid], stopping at [limit].
  static int countSolutions(List<int> grid, {int limit = 2}) {
    final g = [...grid];
    var count = 0;
    void solve() {
      if (count >= limit) return;
      // Pick the empty cell with the fewest options.
      var best = -1;
      var bestOptions = <int>[];
      for (var i = 0; i < 81; i++) {
        if (g[i] != 0) continue;
        final opts = [for (var d = 1; d <= 9; d++) if (canPlace(g, i, d)) d];
        if (best < 0 || opts.length < bestOptions.length) {
          best = i;
          bestOptions = opts;
          if (opts.length <= 1) break;
        }
      }
      if (best < 0) {
        count++;
        return;
      }
      for (final d in bestOptions) {
        g[best] = d;
        solve();
        g[best] = 0;
        if (count >= limit) return;
      }
    }

    solve();
    return count;
  }

  /// Tries [d] in cell [i]. Returns true and fills it if it is right.
  bool enter(int i, int d) {
    if (given[i] || cells[i] != 0) return false;
    if (solution[i] != d) return false;
    cells[i] = d;
    return true;
  }

  bool get solved => !cells.contains(0);

  /// How many of digit [d] are on the board.
  int placed(int d) => cells.where((c) => c == d).length;
}
