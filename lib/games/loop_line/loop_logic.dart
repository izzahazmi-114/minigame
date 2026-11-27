import 'dart:math';

/// What the player has put on one edge between two dots.
enum EdgeMark { empty, line, cross }

/// A Loop Line puzzle: a grid of cells, some with a number 0–3. Draw one
/// closed loop along the grid lines so every number tells how many of its
/// four sides the loop uses.
class LoopPuzzle {
  const LoopPuzzle(this.clueRows, this.insideRows);

  /// One string per row: '0'–'3' for a clue, '.' for none.
  final List<String> clueRows;

  /// One string per row: '#' for cells inside the answer loop. The loop is
  /// the border of these cells.
  final List<String> insideRows;

  int get rows => clueRows.length;
  int get cols => clueRows.first.length;

  /// The clue in cell ([r], [c]), or null.
  int? clue(int r, int c) {
    final ch = clueRows[r][c];
    return ch == '.' ? null : int.parse(ch);
  }

  bool inside(int r, int c) => insideRows[r][c] == '#';

  List<int?> get clues => [
    for (var r = 0; r < rows; r++)
      for (var c = 0; c < cols; c++) clue(r, c),
  ];

  /// The answer as a set of edge indexes (see [LoopGrid]).
  Set<int> solution() {
    final g = LoopGrid(rows, cols);
    final out = <int>{};
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (!inside(r, c)) continue;
        for (final (e, nr, nc) in g.cellSides(r, c)) {
          final outside = nr < 0 || nc < 0 || nr >= rows || nc >= cols || !inside(nr, nc);
          if (outside) out.add(e);
        }
      }
    }
    return out;
  }
}

/// Edge numbering for a [rows] × [cols] grid of cells.
///
/// Dots are (r, c) with 0 ≤ r ≤ rows, 0 ≤ c ≤ cols. Horizontal edges come
/// first: edge `r * cols + c` joins dot (r, c) to (r, c + 1). Vertical edges
/// follow: edge `hCount + r * (cols + 1) + c` joins dot (r, c) to (r + 1, c).
class LoopGrid {
  LoopGrid(this.rows, this.cols);

  final int rows, cols;

  int get hCount => (rows + 1) * cols;
  int get edgeCount => hCount + rows * (cols + 1);
  int get dotCount => (rows + 1) * (cols + 1);

  int h(int r, int c) => r * cols + c;
  int v(int r, int c) => hCount + r * (cols + 1) + c;
  int dot(int r, int c) => r * (cols + 1) + c;

  bool isHorizontal(int e) => e < hCount;

  /// The two dots an edge joins, as (row, col) pairs.
  ((int, int), (int, int)) ends(int e) {
    if (isHorizontal(e)) {
      final r = e ~/ cols, c = e % cols;
      return ((r, c), (r, c + 1));
    }
    final i = e - hCount;
    final r = i ~/ (cols + 1), c = i % (cols + 1);
    return ((r, c), (r + 1, c));
  }

  /// The edge between two orthogonally adjacent dots, or null.
  int? edgeBetween((int, int) a, (int, int) b) {
    final (r0, c0) = a;
    final (r1, c1) = b;
    if (r0 == r1 && (c0 - c1).abs() == 1) {
      if (r0 < 0 || r0 > rows) return null;
      return h(r0, min(c0, c1));
    }
    if (c0 == c1 && (r0 - r1).abs() == 1) {
      if (c0 < 0 || c0 > cols) return null;
      return v(min(r0, r1), c0);
    }
    return null;
  }

  /// The four sides of cell ([r], [c]), each with the cell across it.
  List<(int, int, int)> cellSides(int r, int c) => [(h(r, c), r - 1, c), (h(r + 1, c), r + 1, c), (v(r, c), r, c - 1), (v(r, c + 1), r, c + 1)];

  /// The edges that touch dot ([r], [c]).
  List<int> dotEdges(int r, int c) => [if (c > 0) h(r, c - 1), if (c < cols) h(r, c), if (r > 0) v(r - 1, c), if (r < rows) v(r, c)];

  /// The cells (as indexes) beside edge [e].
  List<int> edgeCells(int e) {
    if (isHorizontal(e)) {
      final r = e ~/ cols, c = e % cols;
      return [if (r > 0) (r - 1) * cols + c, if (r < rows) r * cols + c];
    }
    final i = e - hCount;
    final r = i ~/ (cols + 1), c = i % (cols + 1);
    return [if (c > 0) r * cols + c - 1, if (c < cols) r * cols + c];
  }

  /// How many sides of cell [cell] are in [lines].
  int sidesOn(int cell, bool Function(int e) on) {
    final r = cell ~/ cols, c = cell % cols;
    return cellSides(r, c).where((s) => on(s.$1)).length;
  }

  /// True when [lines] is exactly one closed loop.
  bool isSingleLoop(Set<int> lines) {
    if (lines.isEmpty) return false;
    final degree = List.filled(dotCount, 0);
    for (final e in lines) {
      final (a, b) = ends(e);
      degree[dot(a.$1, a.$2)]++;
      degree[dot(b.$1, b.$2)]++;
    }
    if (degree.any((d) => d != 0 && d != 2)) return false;
    // Walk the loop from one edge and see that it uses every line.
    final start = lines.first;
    final (first, _) = ends(start);
    var at = first;
    var prev = -1;
    var count = 0;
    do {
      final next = dotEdges(at.$1, at.$2).firstWhere((e) => e != prev && lines.contains(e), orElse: () => -1);
      if (next < 0) return false;
      final (a, b) = ends(next);
      at = a == at ? b : a;
      prev = next;
      count++;
      if (count > lines.length) return false;
    } while (at != first);
    return count == lines.length;
  }

  /// True when [lines] is one loop and agrees with every clue.
  bool solves(Set<int> lines, List<int?> clues) {
    for (var i = 0; i < clues.length; i++) {
      final n = clues[i];
      if (n != null && sidesOn(i, lines.contains) != n) return false;
    }
    return isSingleLoop(lines);
  }

  /// Counts answers to [clues], stopping at [limit].
  int countSolutions(List<int?> clues, {int limit = 2}) => _Solver(this, clues, limit).run();
}

/// Depth-first search over edges with simple local checks.
class _Solver {
  _Solver(this.g, this.clues, this.limit) : state = List.filled(g.edgeCount, 0), deg = List.filled(g.dotCount, 0), open = List.filled(g.dotCount, 0), cellOn = List.filled(g.rows * g.cols, 0), cellOpen = List.filled(g.rows * g.cols, 4), parent = List.generate(g.dotCount, (i) => i), size = List.filled(g.dotCount, 1) {
    for (var r = 0; r <= g.rows; r++) {
      for (var c = 0; c <= g.cols; c++) {
        open[g.dot(r, c)] = g.dotEdges(r, c).length;
      }
    }
    // Visit edges dot by dot, row by row, so each dot is settled early.
    for (var r = 0; r <= g.rows; r++) {
      for (var c = 0; c <= g.cols; c++) {
        if (c < g.cols) order.add(g.h(r, c));
        if (r < g.rows) order.add(g.v(r, c));
      }
    }
    for (final e in order) {
      final (a, b) = g.ends(e);
      edgeDots.add((g.dot(a.$1, a.$2), g.dot(b.$1, b.$2)));
    }
  }

  final LoopGrid g;
  final List<int?> clues;
  final int limit;

  /// 0 undecided, 1 line, -1 no line.
  final List<int> state;
  final List<int> deg, open, cellOn, cellOpen;
  final List<int> parent, size;
  final List<int> order = [];
  final List<(int, int)> edgeDots = [];
  final List<(int, int)> _unions = [];
  int lineCount = 0;
  int found = 0;

  int run() {
    _search(0);
    return found;
  }

  int _find(int x) {
    while (parent[x] != x) {
      x = parent[x];
    }
    return x;
  }

  bool _dotOk(int d) {
    final n = deg[d];
    if (n > 2) return false;
    if (n == 1 && open[d] == 0) return false;
    return true;
  }

  bool _cellOk(int i) {
    final n = clues[i];
    if (n == null) return true;
    return cellOn[i] <= n && cellOn[i] + cellOpen[i] >= n;
  }

  void _set(int e, int value, int a, int b) {
    state[e] = value;
    open[a]--;
    open[b]--;
    if (value == 1) {
      deg[a]++;
      deg[b]++;
      lineCount++;
    }
    for (final c in g.edgeCells(e)) {
      cellOpen[c]--;
      if (value == 1) cellOn[c]++;
    }
  }

  void _unset(int e, int a, int b) {
    final value = state[e];
    state[e] = 0;
    open[a]++;
    open[b]++;
    if (value == 1) {
      deg[a]--;
      deg[b]--;
      lineCount--;
    }
    for (final c in g.edgeCells(e)) {
      cellOpen[c]++;
      if (value == 1) cellOn[c]--;
    }
  }

  bool _localOk(int e, int a, int b) => _dotOk(a) && _dotOk(b) && g.edgeCells(e).every(_cellOk);

  void _search(int k) {
    if (found >= limit) return;
    if (k == order.length) {
      // Every edge decided without ever closing a loop: only valid if empty,
      // which is never a solution.
      return;
    }
    final e = order[k];
    final (a, b) = edgeDots[k];

    // Try no line.
    _set(e, -1, a, b);
    if (_localOk(e, a, b)) _search(k + 1);
    _unset(e, a, b);
    if (found >= limit) return;

    // Try a line.
    final ra = _find(a), rb = _find(b);
    _set(e, 1, a, b);
    if (_localOk(e, a, b)) {
      if (ra == rb) {
        // This line closes a loop. It must be the whole answer.
        if (_closesWholeLoop(k)) found++;
      } else {
        final (big, small) = size[ra] >= size[rb] ? (ra, rb) : (rb, ra);
        parent[small] = big;
        size[big] += size[small];
        _unions.add((big, small));
        _search(k + 1);
        _unions.removeLast();
        parent[small] = small;
        size[big] -= size[small];
      }
    }
    _unset(e, a, b);
  }

  /// With edge `order[k]` just closing a loop: is it a full answer once every
  /// later edge is left empty?
  bool _closesWholeLoop(int k) {
    // Every line drawn so far must be on this loop: a loop's dots all have
    // degree 2, so any dot with degree 1 means a loose end elsewhere.
    for (var d = 0; d < deg.length; d++) {
      if (deg[d] == 1) return false;
    }
    final lines = <int>{
      for (var e = 0; e < state.length; e++)
        if (state[e] == 1) e,
    };
    if (!g.isSingleLoop(lines)) return false;
    for (var i = 0; i < clues.length; i++) {
      final n = clues[i];
      if (n != null && g.sidesOn(i, lines.contains) != n) return false;
    }
    return true;
  }
}

/// Builds new puzzles. Used offline to make the level list, and by tests.
class LoopGenerator {
  LoopGenerator(this.rng);

  final Random rng;

  /// A random region of cells whose border is a single loop.
  List<List<bool>> region(int rows, int cols, {double fill = 0.5}) {
    final g = LoopGrid(rows, cols);
    final target = (rows * cols * fill).round();
    while (true) {
      final inside = List.generate(rows, (_) => List.filled(cols, false));
      inside[rng.nextInt(rows)][rng.nextInt(cols)] = true;
      var count = 1;
      var tries = 0;
      while (count < target && tries < 4000) {
        tries++;
        final r = rng.nextInt(rows), c = rng.nextInt(cols);
        if (inside[r][c]) continue;
        final touches = [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)].any((p) => p.$1 >= 0 && p.$2 >= 0 && p.$1 < rows && p.$2 < cols && inside[p.$1][p.$2]);
        if (!touches) continue;
        inside[r][c] = true;
        if (g.isSingleLoop(_border(g, inside))) {
          count++;
        } else {
          inside[r][c] = false;
        }
      }
      if (count >= target * 0.8) return inside;
    }
  }

  Set<int> _border(LoopGrid g, List<List<bool>> inside) {
    final out = <int>{};
    for (var r = 0; r < g.rows; r++) {
      for (var c = 0; c < g.cols; c++) {
        if (!inside[r][c]) continue;
        for (final (e, nr, nc) in g.cellSides(r, c)) {
          if (nr < 0 || nc < 0 || nr >= g.rows || nc >= g.cols || !inside[nr][nc]) out.add(e);
        }
      }
    }
    return out;
  }

  /// A puzzle with one answer. [keep] is the share of extra clues left in
  /// after removing as many as possible (0 = as few as possible).
  LoopPuzzle puzzle(int rows, int cols, {double keep = 0}) {
    final g = LoopGrid(rows, cols);
    while (true) {
      final inside = region(rows, cols, fill: 0.45 + rng.nextDouble() * 0.15);
      final lines = _border(g, inside);
      final clues = <int?>[for (var i = 0; i < rows * cols; i++) g.sidesOn(i, lines.contains)];
      if (g.countSolutions(clues) != 1) continue;
      final cells = List.generate(rows * cols, (i) => i)..shuffle(rng);
      final removable = <int>[];
      for (final i in cells) {
        final was = clues[i];
        clues[i] = null;
        if (g.countSolutions(clues) == 1) {
          removable.add(i);
        } else {
          clues[i] = was;
        }
      }
      // Put a share of the removed clues back to make it easier.
      final back = (removable.length * keep).round();
      for (final i in removable.take(back)) {
        clues[i] = g.sidesOn(i, lines.contains);
      }
      String row(int r, String Function(int c) f) => [for (var c = 0; c < cols; c++) f(c)].join();
      return LoopPuzzle([for (var r = 0; r < rows; r++) row(r, (c) => clues[r * cols + c]?.toString() ?? '.')], [for (var r = 0; r < rows; r++) row(r, (c) => inside[r][c] ? '#' : '.')]);
    }
  }
}
