import 'dart:math';

/// The rules of Color Flood, with no drawing code.
///
/// You own the top-left tile. Picking a colour repaints everything you own
/// in that colour, so you soak up every touching tile of that colour too.
/// Own the whole board within the move limit to clear the level.
class ColorFlood {
  ColorFlood({Random? rng}) : _rng = rng ?? Random() {
    startLevel(1);
  }

  final Random _rng;
  int level = 1;
  int size = 8;
  int colors = 4;
  List<int> cells = [];
  int moves = 0;
  int moveLimit = 0;

  /// For each tile, how many steps from your area it was when it was last
  /// soaked up (for the ripple animation), or -1 if it never was.
  List<int> joinedAt = [];

  /// The move on which each tile joined your area.
  List<int> joinedOnMove = [];

  int get current => cells[0];
  bool get won => cells.every((c) => c == current);
  bool get lost => !won && moves >= moveLimit;
  int get movesLeft => moveLimit - moves;

  void startLevel(int n) {
    level = n;
    size = min(14, 7 + n);
    colors = min(6, 3 + (n + 1) ~/ 2);
    cells = List.generate(size * size, (_) => _rng.nextInt(colors));
    moves = 0;
    joinedAt = List.filled(size * size, -1);
    joinedOnMove = List.filled(size * size, -1);
    for (final i in region()) {
      joinedAt[i] = 0;
      joinedOnMove[i] = 0;
    }
    final solverMoves = greedySolve(cells, size, colors);
    // Early levels give a little slack; later ones expect a sharp eye.
    moveLimit = solverMoves + (n <= 3 ? 2 : (n <= 6 ? 1 : 0));
  }

  /// Indexes of the tiles you own.
  List<int> region() => _region(cells, size);

  static List<int> _region(List<int> cells, int size) {
    final color = cells[0];
    final seen = <int>{0};
    final queue = [0];
    for (var q = 0; q < queue.length; q++) {
      final i = queue[q];
      for (final n in _neighbours(i, size)) {
        if (!seen.contains(n) && cells[n] == color) {
          seen.add(n);
          queue.add(n);
        }
      }
    }
    return queue;
  }

  static Iterable<int> _neighbours(int i, int size) sync* {
    final r = i ~/ size, c = i % size;
    if (r > 0) yield i - size;
    if (r < size - 1) yield i + size;
    if (c > 0) yield i - 1;
    if (c < size - 1) yield i + 1;
  }

  /// Repaints your area in [color]. Returns how many tiles joined, or -1 if
  /// the pick did nothing (same colour, or the game is already decided).
  int pick(int color) {
    if (won || lost || color == current || color < 0 || color >= colors) return -1;
    final before = region().toSet();
    _paint(cells, size, color);
    moves++;
    // Ripple order: distance from the old area, found by a BFS outward.
    final after = region();
    final dist = <int, int>{for (final i in before) i: 0};
    final queue = before.toList();
    for (var q = 0; q < queue.length; q++) {
      final i = queue[q];
      for (final n in _neighbours(i, size)) {
        if (!dist.containsKey(n) && cells[n] == color) {
          dist[n] = dist[i]! + 1;
          queue.add(n);
        }
      }
    }
    var joined = 0;
    for (final i in after) {
      if (!before.contains(i)) {
        joined++;
        joinedAt[i] = dist[i] ?? 0;
        joinedOnMove[i] = moves;
      }
    }
    return joined;
  }

  static void _paint(List<int> cells, int size, int color) {
    for (final i in _region(cells, size)) {
      cells[i] = color;
    }
  }

  /// Moves a greedy player needs: each turn it picks the colour that grows
  /// the area most, looking one move further ahead to break ties.
  static int greedySolve(List<int> start, int size, int colors) => greedyPlan(start, size, colors).length;

  /// The colours the greedy player picks, in order.
  static List<int> greedyPlan(List<int> start, int size, int colors) {
    final cells = List.of(start);
    final plan = <int>[];
    while (!cells.every((c) => c == cells[0])) {
      var bestColor = -1;
      var bestScore = -1;
      for (var c = 0; c < colors; c++) {
        if (c == cells[0]) continue;
        final trial = List.of(cells);
        _paint(trial, size, c);
        final grow = _region(trial, size).length;
        var ahead = 0;
        for (var d = 0; d < colors; d++) {
          if (d == c) continue;
          final t2 = List.of(trial);
          _paint(t2, size, d);
          ahead = max(ahead, _region(t2, size).length);
        }
        final score = grow * 1000 + ahead;
        if (score > bestScore) {
          bestScore = score;
          bestColor = c;
        }
      }
      _paint(cells, size, bestColor);
      plan.add(bestColor);
    }
    return plan;
  }
}
