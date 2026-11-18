import 'dart:math';

/// A square on the garden grid.
typedef Cell = ({int x, int y});

enum Heading {
  up(0, -1),
  down(0, 1),
  left(-1, 0),
  right(1, 0);

  const Heading(this.dx, this.dy);
  final int dx;
  final int dy;

  bool isOpposite(Heading other) => dx == -other.dx && dy == -other.dy;
}

/// What happened during one [SnakeGarden.tick].
class TickResult {
  const TickResult({this.ate = false, this.levelComplete = false, this.died = false});

  final bool ate;
  final bool levelComplete;
  final bool died;
}

/// The rules of Snake Garden, with no drawing code. A caterpillar crawls one
/// square per tick, wraps around the garden edges, and grows when it eats a
/// leaf. Eat enough leaves and the level is done; bite yourself and it's over.
class SnakeGarden {
  SnakeGarden({Random? rng}) : _rng = rng ?? Random() {
    startLevel(1);
  }

  static const int width = 13;
  static const int height = 17;
  static const int startLength = 4;

  final Random _rng;

  /// Body squares, head first.
  final List<Cell> body = [];
  final List<Heading> _queued = [];
  Heading heading = Heading.up;
  Cell leaf = (x: 0, y: 0);
  int level = 1;
  int leavesEaten = 0;
  bool dead = false;
  bool levelDone = false;

  Cell get head => body.first;

  /// Leaves needed to finish the current level.
  int get leavesNeeded => 4 + level * 2;

  /// Seconds between moves; the caterpillar speeds up each level.
  double get tickInterval => max(0.07, 0.2 - (level - 1) * 0.018);

  void startLevel(int n) {
    level = n;
    leavesEaten = 0;
    dead = false;
    levelDone = false;
    heading = Heading.up;
    _queued.clear();
    body.clear();
    final x = width ~/ 2;
    final y = height - 5;
    for (var i = 0; i < startLength; i++) {
      body.add((x: x, y: y + i));
    }
    placeLeaf();
  }

  /// Puts the leaf on a random free square. Returns false if the garden is full.
  bool placeLeaf() {
    final taken = body.toSet();
    final free = [
      for (var y = 0; y < height; y++)
        for (var x = 0; x < width; x++)
          if (!taken.contains((x: x, y: y))) (x: x, y: y),
    ];
    if (free.isEmpty) return false;
    leaf = free[_rng.nextInt(free.length)];
    return true;
  }

  /// Queues a turn. Up to two turns can wait, so quick swipes like "left then
  /// up" both register. Reversing straight into your own neck is ignored.
  void turn(Heading h) {
    final last = _queued.isEmpty ? heading : _queued.last;
    if (h == last || h.isOpposite(last) || _queued.length >= 2) return;
    _queued.add(h);
  }

  TickResult tick() {
    if (dead || levelDone) return const TickResult();
    if (_queued.isNotEmpty) heading = _queued.removeAt(0);

    final next = (
      x: (head.x + heading.dx) % width,
      y: (head.y + heading.dy) % height,
    );
    final ate = next == leaf;
    // The tail moves out of the way this tick unless we are growing.
    final blocking = ate ? body : body.sublist(0, body.length - 1);
    if (blocking.contains(next)) {
      dead = true;
      return const TickResult(died: true);
    }

    body.insert(0, next);
    if (!ate) {
      body.removeLast();
      return const TickResult();
    }

    leavesEaten++;
    if (leavesEaten >= leavesNeeded || !placeLeaf()) {
      levelDone = true;
      return const TickResult(ate: true, levelComplete: true);
    }
    return const TickResult(ate: true);
  }
}
