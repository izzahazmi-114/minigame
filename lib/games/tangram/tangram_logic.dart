import 'dart:math';
import 'dart:ui' show Offset;

/// The seven tangram pieces, measured in grid units: the small triangle's
/// legs are 1 unit long.
enum TanShape {
  large([Offset(0, 0), Offset(2, 0), Offset(0, 2)]),
  medium([Offset(0, 0), Offset(2, 0), Offset(1, 1)]),
  small([Offset(0, 0), Offset(1, 0), Offset(0, 1)]),
  square([Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)]),
  parallelogram([Offset(0, 0), Offset(1, 0), Offset(2, 1), Offset(1, 1)]);

  const TanShape(this.points);
  final List<Offset> points;

  /// The full set: 2 large, 1 medium, 2 small, the square and the parallelogram.
  static const List<TanShape> set = [large, large, medium, small, small, square, parallelogram];
}

Offset centroidOf(List<Offset> pts) {
  var x = 0.0, y = 0.0;
  for (final p in pts) {
    x += p.dx;
    y += p.dy;
  }
  return Offset(x / pts.length, y / pts.length);
}

/// [p] turned [quarter] quarter turns clockwise (y points down).
Offset rotateQuarter(Offset p, int quarter) => switch (quarter % 4) {
      0 => p,
      1 => Offset(-p.dy, p.dx),
      2 => Offset(-p.dx, -p.dy),
      _ => Offset(p.dy, -p.dx),
    };

/// The shape's corners, centred on its centroid and turned [quarter] times.
List<Offset> shapeOutline(TanShape s, int quarter) {
  final c = centroidOf(s.points);
  return [for (final p in s.points) rotateQuarter(p - c, quarter)];
}

/// True if two corner lists are the same set of points, within [eps].
bool sameCorners(List<Offset> a, List<Offset> b, {double eps = 0.02}) {
  if (a.length != b.length) return false;
  for (final p in a) {
    if (!b.any((q) => (p - q).distance < eps)) return false;
  }
  return true;
}

bool pointInPolygon(Offset p, List<Offset> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i], b = poly[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) && p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) inside = !inside;
  }
  return inside;
}

/// One spot in a silhouette that a piece of [shape] must fill.
class TanSlot {
  TanSlot(this.shape, this.corners) : center = centroidOf(corners);

  final TanShape shape;

  /// Corners in grid units.
  final List<Offset> corners;
  final Offset center;

  /// The quarter turn that makes [shape] fit this slot, or null if none does.
  int? fittingTurn() {
    for (var q = 0; q < 4; q++) {
      final o = [for (final p in shapeOutline(shape, q)) p + center];
      if (sameCorners(o, corners)) return q;
    }
    return null;
  }
}

class TanPuzzle {
  TanPuzzle(this.name, this.slots);

  final String name;
  final List<TanSlot> slots;

  /// Bounds of the silhouette in grid units.
  (Offset, Offset) get bounds {
    var minX = double.infinity, minY = double.infinity, maxX = -double.infinity, maxY = -double.infinity;
    for (final s in slots) {
      for (final p in s.corners) {
        minX = min(minX, p.dx);
        minY = min(minY, p.dy);
        maxX = max(maxX, p.dx);
        maxY = max(maxY, p.dy);
      }
    }
    return (Offset(minX, minY), Offset(maxX, maxY));
  }
}

TanSlot _s(TanShape shape, List<List<num>> pts) => TanSlot(shape, [for (final p in pts) Offset(p[0].toDouble(), p[1].toDouble())]);

/// The square, medium, two small triangles and parallelogram tiling a 2×2
/// square with its top-left corner at (x, y).
List<TanSlot> _block(num x, num y) => [
      _s(TanShape.medium, [[x + 2, y], [x + 2, y + 2], [x + 1, y + 1]]),
      _s(TanShape.square, [[x, y], [x + 1, y], [x + 1, y + 1], [x, y + 1]]),
      _s(TanShape.small, [[x + 1, y], [x + 2, y], [x + 1, y + 1]]),
      _s(TanShape.parallelogram, [[x, y + 1], [x + 1, y + 1], [x + 2, y + 2], [x + 1, y + 2]]),
      _s(TanShape.small, [[x, y + 1], [x + 1, y + 2], [x, y + 2]]),
    ];

/// The puzzles in order, easiest first.
final List<TanPuzzle> tanPuzzles = [
  TanPuzzle('Triangle', [
    ..._block(0, 0),
    _s(TanShape.large, [[2, 0], [4, 0], [2, 2]]),
    _s(TanShape.large, [[0, 2], [2, 2], [0, 4]]),
  ]),
  TanPuzzle('Rectangle', [
    _s(TanShape.large, [[0, 0], [2, 0], [0, 2]]),
    _s(TanShape.large, [[2, 0], [2, 2], [0, 2]]),
    ..._block(2, 0),
  ]),
  TanPuzzle('Arrow', [
    ..._block(0, 1),
    _s(TanShape.large, [[2, 0], [4, 2], [2, 2]]),
    _s(TanShape.large, [[2, 2], [4, 2], [2, 4]]),
  ]),
  TanPuzzle('Bridge', [
    _s(TanShape.large, [[0, 2], [2, 0], [2, 2]]),
    ..._block(2, 0),
    _s(TanShape.large, [[4, 0], [6, 2], [4, 2]]),
  ]),
  TanPuzzle('Ramp', [
    _s(TanShape.large, [[0, 0], [2, 0], [2, 2]]),
    ..._block(2, 0),
    _s(TanShape.large, [[4, 0], [6, 2], [4, 2]]),
  ]),
  TanPuzzle('House', [
    _s(TanShape.large, [[0, 2], [2, 2], [0, 4]]),
    _s(TanShape.large, [[2, 2], [2, 4], [0, 4]]),
    _s(TanShape.medium, [[0, 1], [2, 1], [1, 0]]),
    _s(TanShape.small, [[-1, 2], [0, 2], [0, 1]]),
    _s(TanShape.square, [[0, 1], [1, 1], [1, 2], [0, 2]]),
    _s(TanShape.parallelogram, [[1, 1], [2, 1], [3, 2], [2, 2]]),
    _s(TanShape.small, [[1, 1], [2, 2], [1, 2]]),
  ]),
  TanPuzzle('Sailboat', [
    _s(TanShape.large, [[3, 0], [3, 2], [5, 2]]),
    _s(TanShape.large, [[3, 0], [3, 2], [1, 2]]),
    _s(TanShape.small, [[0, 2], [1, 2], [1, 3]]),
    _s(TanShape.square, [[1, 2], [2, 2], [2, 3], [1, 3]]),
    _s(TanShape.small, [[2, 2], [3, 3], [2, 3]]),
    _s(TanShape.parallelogram, [[2, 2], [3, 2], [4, 3], [3, 3]]),
    _s(TanShape.medium, [[3, 2], [5, 2], [4, 3]]),
  ]),
  TanPuzzle('Diamond', [
    _s(TanShape.large, [[2, 0], [4, 2], [2, 2]]),
    _s(TanShape.large, [[2, 0], [2, 2], [0, 2]]),
    _s(TanShape.medium, [[3, 3], [2, 4], [1, 3]]),
    _s(TanShape.small, [[4, 2], [3, 3], [3, 2]]),
    _s(TanShape.square, [[2, 2], [3, 2], [3, 3], [2, 3]]),
    _s(TanShape.small, [[2, 2], [2, 3], [1, 2]]),
    _s(TanShape.parallelogram, [[0, 2], [1, 2], [2, 3], [1, 3]]),
  ]),
];

/// A piece the player moves. [pos] is its centre in grid units of the puzzle.
class TanPiece {
  TanPiece(this.shape, {this.turn = 0, this.pos = Offset.zero});

  final TanShape shape;
  int turn;
  Offset pos;

  /// The slot this piece is snapped into, if any.
  TanSlot? slot;

  List<Offset> get corners => [for (final p in shapeOutline(shape, turn)) p + pos];
  bool contains(Offset p) => pointInPolygon(p, corners);
}

/// The state of one puzzle: which pieces sit in which slots.
class TanBoard {
  TanBoard(this.puzzle) : pieces = [for (final s in TanShape.set) TanPiece(s)];

  final TanPuzzle puzzle;
  final List<TanPiece> pieces;

  /// How close (in units) a piece's centre must be to a slot to snap.
  static const double snapRadius = 0.6;

  bool get solved => pieces.every((p) => p.slot != null);
  int get placed => pieces.where((p) => p.slot != null).length;

  bool _taken(TanSlot s, TanPiece except) => pieces.any((p) => p != except && p.slot == s);

  /// Tries to snap [p] into a free slot it lines up with. Returns true if it did.
  bool drop(TanPiece p) {
    p.slot = null;
    for (final s in puzzle.slots) {
      if (s.shape != p.shape || _taken(s, p)) continue;
      if ((p.pos - s.center).distance > snapRadius) continue;
      final moved = [for (final c in shapeOutline(p.shape, p.turn)) c + s.center];
      if (!sameCorners(moved, s.corners)) continue;
      p
        ..pos = s.center
        ..slot = s;
      return true;
    }
    return false;
  }

  void lift(TanPiece p) => p.slot = null;

  /// A slot no piece fills yet, for a hint.
  TanSlot? get openSlot {
    for (final s in puzzle.slots) {
      if (!pieces.any((p) => p.slot == s)) return s;
    }
    return null;
  }
}
