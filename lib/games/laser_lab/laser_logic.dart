import 'dart:math';

typedef Cell = ({int x, int y});
typedef Heading = ({int dx, int dy});

/// Mirror slants. A "/" mirror turns a beam heading right to heading up.
enum Mirror { slash, backslash }

Heading reflect(Heading h, Mirror m) =>
    m == Mirror.slash ? (dx: -h.dy, dy: -h.dx) : (dx: h.dy, dy: h.dx);

/// The rules of Laser Lab, with no drawing code. Tap mirrors to flip them so
/// the beam passes through every target crystal.
class LaserBoard {
  LaserBoard({required this.size, required this.emitter, required this.heading, required this.mirrors, required this.targets});

  /// Builds a level by firing a beam and dropping mirrors along its path, then
  /// flipping mirrors at random. Flipping them back always solves it.
  factory LaserBoard.generate(int level, Random rng) {
    final size = min(5 + level ~/ 2, 8);
    final targetCount = min(2 + level ~/ 2, 5);
    final minMirrors = min(3 + level ~/ 2, 7);

    while (true) {
      // The emitter sits on the left edge and fires right.
      final emitter = (x: 0, y: rng.nextInt(size));
      const heading = (dx: 1, dy: 0);
      final mirrors = <Cell, Mirror>{};
      final visited = <Cell>{};
      final plain = <Cell>[];

      var pos = emitter;
      var h = heading;
      for (var steps = 0; steps < size * size * 2; steps++) {
        final m = mirrors[pos];
        if (m != null) {
          h = reflect(h, m);
        } else if (pos != emitter && !visited.contains(pos) && rng.nextDouble() < 0.4) {
          final mirror = rng.nextBool() ? Mirror.slash : Mirror.backslash;
          mirrors[pos] = mirror;
          h = reflect(h, mirror);
        } else if (pos != emitter && !plain.contains(pos)) {
          plain.add(pos);
        }
        visited.add(pos);
        pos = (x: pos.x + h.dx, y: pos.y + h.dy);
        if (pos.x < 0 || pos.y < 0 || pos.x >= size || pos.y >= size) break;
      }

      final candidates = plain.where((c) => !mirrors.containsKey(c)).toList()..shuffle(rng);
      if (mirrors.length < minMirrors || candidates.length < targetCount) continue;

      // A few decoy mirrors off the path.
      for (var i = 0; i < level ~/ 2 + 1; i++) {
        final c = (x: 1 + rng.nextInt(size - 1), y: rng.nextInt(size));
        if (!visited.contains(c)) mirrors[c] = rng.nextBool() ? Mirror.slash : Mirror.backslash;
      }

      final board = LaserBoard(
        size: size,
        emitter: emitter,
        heading: heading,
        mirrors: mirrors,
        targets: candidates.take(targetCount).toSet(),
      );
      for (final c in mirrors.keys.toList()) {
        if (rng.nextBool()) board.flip(c);
      }
      if (board.isSolved) continue;
      return board;
    }
  }

  final int size;
  final Cell emitter;
  final Heading heading;
  final Map<Cell, Mirror> mirrors;
  final Set<Cell> targets;

  void flip(Cell c) {
    final m = mirrors[c];
    if (m != null) mirrors[c] = m == Mirror.slash ? Mirror.backslash : Mirror.slash;
  }

  /// The cells the beam passes through, in order, from the emitter onward.
  List<Cell> trace() {
    final path = <Cell>[];
    final seen = <(Cell, Heading)>{};
    var pos = emitter;
    var h = heading;
    while (pos.x >= 0 && pos.y >= 0 && pos.x < size && pos.y < size) {
      if (!seen.add((pos, h))) break; // The beam is going round in a loop.
      path.add(pos);
      final m = mirrors[pos];
      if (m != null) h = reflect(h, m);
      pos = (x: pos.x + h.dx, y: pos.y + h.dy);
    }
    return path;
  }

  Set<Cell> litTargets() {
    final path = trace().toSet();
    return targets.where(path.contains).toSet();
  }

  bool get isSolved => litTargets().length == targets.length;
}
