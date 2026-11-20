import 'dart:math';

// The rules of Maze Runner, with no drawing code.
//
// Each level is a fresh maze with exactly one route between any two cells.
// Swipe to run: the runner keeps going down a corridor until it reaches a
// turn or a junction.

/// Open sides of a cell.
const int north = 1, east = 2, south = 4, west = 8;

const Map<int, (int, int)> stepOf = {north: (0, -1), east: (1, 0), south: (0, 1), west: (-1, 0)};
const Map<int, int> opposite = {north: south, south: north, east: west, west: east};

class Maze {
  Maze(this.width, this.height, {Random? rng}) : open = List.filled(width * height, 0) {
    _carve(rng ?? Random());
  }

  final int width;
  final int height;

  /// For each cell, which sides are open.
  final List<int> open;

  int idx(int x, int y) => y * width + x;
  bool inside(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;
  bool canGo(int x, int y, int dir) => open[idx(x, y)] & dir != 0;
  int exits(int x, int y) => _bits(open[idx(x, y)]);

  static int _bits(int m) => (m & 1) + (m >> 1 & 1) + (m >> 2 & 1) + (m >> 3 & 1);

  /// Depth-first carving: long, winding corridors.
  void _carve(Random rng) {
    final seen = List.filled(width * height, false);
    final stack = <(int, int)>[(0, 0)];
    seen[0] = true;
    while (stack.isNotEmpty) {
      final (x, y) = stack.last;
      final dirs = [north, east, south, west]..shuffle(rng);
      var moved = false;
      for (final d in dirs) {
        final (dx, dy) = stepOf[d]!;
        final nx = x + dx, ny = y + dy;
        if (!inside(nx, ny) || seen[idx(nx, ny)]) continue;
        open[idx(x, y)] |= d;
        open[idx(nx, ny)] |= opposite[d]!;
        seen[idx(nx, ny)] = true;
        stack.add((nx, ny));
        moved = true;
        break;
      }
      if (!moved) stack.removeLast();
    }
  }

  /// The cells a runner passes going [dir] from (x, y): it stops at a wall,
  /// a junction or a turn (any cell that isn't a straight corridor), or at
  /// any cell in [stops].
  List<(int, int)> run(int x, int y, int dir, {Set<(int, int)> stops = const {}}) {
    final path = <(int, int)>[];
    var cx = x, cy = y;
    while (canGo(cx, cy, dir)) {
      final (dx, dy) = stepOf[dir]!;
      cx += dx;
      cy += dy;
      path.add((cx, cy));
      if (stops.contains((cx, cy))) break;
      // Keep going only through a straight corridor.
      final o = open[idx(cx, cy)];
      if (o != (dir | opposite[dir]!)) break;
    }
    return path;
  }

  /// Shortest route length from (ax, ay) to (bx, by), in steps.
  int distance(int ax, int ay, int bx, int by) {
    final dist = List.filled(width * height, -1);
    final q = <(int, int)>[(ax, ay)];
    dist[idx(ax, ay)] = 0;
    for (var h = 0; h < q.length; h++) {
      final (x, y) = q[h];
      if (x == bx && y == by) return dist[idx(x, y)];
      for (final d in stepOf.keys) {
        if (!canGo(x, y, d)) continue;
        final (dx, dy) = stepOf[d]!;
        final n = idx(x + dx, y + dy);
        if (dist[n] >= 0) continue;
        dist[n] = dist[idx(x, y)] + 1;
        q.add((x + dx, y + dy));
      }
    }
    return -1;
  }

  /// Dead ends (one way in), good spots for treasure.
  List<(int, int)> get deadEnds => [
        for (var y = 0; y < height; y++)
          for (var x = 0; x < width; x++)
            if (exits(x, y) == 1 && !(x == 0 && y == 0) && !(x == width - 1 && y == height - 1)) (x, y),
      ];
}

/// Size, time and extras for each level.
class MazeLevel {
  const MazeLevel(this.width, this.height, this.seconds, {this.coins = 0, this.fog = false});
  final int width;
  final int height;
  final int seconds;
  final int coins;

  /// Only the area around the runner can be seen.
  final bool fog;

  static MazeLevel forLevel(int n) {
    final w = min(14, 5 + n);
    final h = min(20, 7 + (n * 1.4).round());
    final cells = w * h;
    return MazeLevel(w, h, max(20, (cells * 0.32).round() + 12), coins: min(5, 1 + n ~/ 2), fog: n >= 6 && n.isEven);
  }
}
