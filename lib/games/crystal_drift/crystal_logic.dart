import 'dart:math';

enum Swipe { up, down, left, right }

class Gem {
  Gem(this.id, this.tier, this.cell);

  final int id;
  int tier;
  int cell;

  /// True for a gem that grew in the latest move, so it can pop on screen.
  bool justMerged = false;
}

class Rock {
  Rock(this.cell);

  final int cell;

  /// Merges next to a rock chip it. It breaks at zero.
  int hp = 3;
}

class SwipeResult {
  bool moved = false;
  int points = 0;
  final List<int> mergedCells = [];
  final List<int> brokenRocks = [];
}

/// The rules of Crystal Drift, with no drawing code. Swipe to slide every gem.
/// Two gems of the same tier that collide fuse into the next tier. Rocks do
/// not move: gems stop against them, and merges beside a rock crack it.
class CrystalBoard {
  CrystalBoard({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  static const int size = 5;
  static const int rockEvery = 12;
  static const int maxRocks = 3;

  final Random _rng;
  final List<Gem> gems = [];
  final List<Rock> rocks = [];
  int moves = 0;
  int _nextId = 0;

  void reset() {
    gems.clear();
    rocks.clear();
    moves = 0;
    spawnGem();
    spawnGem();
  }

  Gem? gemAt(int cell) {
    for (final g in gems) {
      if (g.cell == cell) return g;
    }
    return null;
  }

  Rock? rockAt(int cell) {
    for (final r in rocks) {
      if (r.cell == cell) return r;
    }
    return null;
  }

  List<int> get emptyCells => [
    for (var c = 0; c < size * size; c++)
      if (gemAt(c) == null && rockAt(c) == null) c,
  ];

  Gem? spawnGem({int? tier, int? cell}) {
    final empty = emptyCells;
    if (empty.isEmpty) return null;
    final gem = Gem(_nextId++, tier ?? (_rng.nextDouble() < 0.9 ? 1 : 2), cell ?? empty[_rng.nextInt(empty.length)]);
    gems.add(gem);
    return gem;
  }

  void addRock(int cell) => rocks.add(Rock(cell));

  /// The cells of each row or column, ordered so the first cell is the side
  /// the gems slide toward.
  List<List<int>> _lines(Swipe s) {
    final lines = <List<int>>[];
    for (var i = 0; i < size; i++) {
      final line = <int>[];
      for (var j = 0; j < size; j++) {
        line.add(switch (s) {
          Swipe.left => i * size + j,
          Swipe.right => i * size + (size - 1 - j),
          Swipe.up => j * size + i,
          Swipe.down => (size - 1 - j) * size + i,
        });
      }
      lines.add(line);
    }
    return lines;
  }

  SwipeResult swipe(Swipe s) {
    final result = SwipeResult();
    for (final g in gems) {
      g.justMerged = false;
    }

    for (final line in _lines(s)) {
      // Rocks split a line into separate stretches.
      var segment = <int>[];
      for (final cell in [...line, -1]) {
        if (cell == -1 || rockAt(cell) != null) {
          _slideSegment(segment, result);
          segment = <int>[];
        } else {
          segment.add(cell);
        }
      }
    }

    if (!result.moved) return result;
    moves++;

    for (final cell in result.mergedCells) {
      for (final n in _neighbours(cell)) {
        final rock = rockAt(n);
        if (rock != null && rock.hp > 0) {
          rock.hp--;
          if (rock.hp == 0) {
            result.brokenRocks.add(rock.cell);
            result.points += 20;
          }
        }
      }
    }
    rocks.removeWhere((r) => r.hp <= 0);

    spawnGem();
    if (moves % rockEvery == 0 && rocks.length < maxRocks) {
      final empty = emptyCells;
      if (empty.length > 3) addRock(empty[_rng.nextInt(empty.length)]);
    }
    return result;
  }

  void _slideSegment(List<int> cells, SwipeResult result) {
    final inOrder = [for (final c in cells) ?gemAt(c)];
    var target = 0;
    Gem? last;
    for (final gem in inOrder) {
      if (last != null && !last.justMerged && last.tier == gem.tier) {
        last.tier++;
        last.justMerged = true;
        gems.remove(gem);
        result.moved = true;
        result.points += 1 << last.tier;
        result.mergedCells.add(last.cell);
        continue;
      }
      final destination = cells[target++];
      if (gem.cell != destination) result.moved = true;
      gem.cell = destination;
      last = gem;
    }
  }

  Iterable<int> _neighbours(int cell) sync* {
    final x = cell % size, y = cell ~/ size;
    if (x > 0) yield cell - 1;
    if (x < size - 1) yield cell + 1;
    if (y > 0) yield cell - size;
    if (y < size - 1) yield cell + size;
  }

  /// No empty cells and no two equal gems side by side means no moves left.
  bool get isStuck {
    if (emptyCells.isNotEmpty) return false;
    for (final g in gems) {
      for (final n in _neighbours(g.cell)) {
        if (gemAt(n)?.tier == g.tier) return false;
      }
    }
    return true;
  }
}
