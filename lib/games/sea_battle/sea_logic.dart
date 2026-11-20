import 'dart:math';

class Ship {
  Ship(this.name, this.cells);
  final String name;
  final List<int> cells;
}

enum Shot { miss, hit, sunk, repeat }

/// One side's waters: where its ships are and where it has been shot.
class Fleet {
  Fleet._(this.ships);

  static const int size = 10;
  static const List<(String, int)> classes = [('Carrier', 5), ('Battleship', 4), ('Cruiser', 3), ('Submarine', 3), ('Destroyer', 2)];

  final List<Ship> ships;
  final Set<int> hits = {};
  final Set<int> misses = {};

  /// The ship that was sunk by the last shot, if any.
  Ship? lastSunk;

  /// A fleet placed at random, with no two ships touching.
  static Fleet random(Random rng) {
    while (true) {
      final ships = <Ship>[];
      final blocked = <int>{};
      var ok = true;
      for (final (name, len) in classes) {
        Ship? placed;
        for (var t = 0; t < 200 && placed == null; t++) {
          final across = rng.nextBool();
          final r = rng.nextInt(across ? size : size - len + 1);
          final c = rng.nextInt(across ? size - len + 1 : size);
          final cells = [for (var k = 0; k < len; k++) across ? r * size + c + k : (r + k) * size + c];
          if (cells.any(blocked.contains)) continue;
          placed = Ship(name, cells);
        }
        if (placed == null) {
          ok = false;
          break;
        }
        ships.add(placed);
        // Keep a one-square gap around every ship.
        for (final cell in placed.cells) {
          for (final n in [cell, ...neighbours(cell, diagonal: true)]) {
            blocked.add(n);
          }
        }
      }
      if (ok) return Fleet._(ships);
    }
  }

  static List<int> neighbours(int cell, {bool diagonal = false}) {
    final r = cell ~/ size, c = cell % size;
    return [
      for (var dr = -1; dr <= 1; dr++)
        for (var dc = -1; dc <= 1; dc++)
          if ((dr != 0 || dc != 0) && (diagonal || dr == 0 || dc == 0) && r + dr >= 0 && r + dr < size && c + dc >= 0 && c + dc < size) (r + dr) * size + c + dc,
    ];
  }

  Ship? shipAt(int cell) => ships.where((s) => s.cells.contains(cell)).firstOrNull;
  bool isSunk(Ship s) => s.cells.every(hits.contains);
  bool get allSunk => ships.every(isSunk);
  int get sunkCount => ships.where(isSunk).length;

  Shot fire(int cell) {
    lastSunk = null;
    if (hits.contains(cell) || misses.contains(cell)) return Shot.repeat;
    final ship = shipAt(cell);
    if (ship == null) {
      misses.add(cell);
      return Shot.miss;
    }
    hits.add(cell);
    if (isSunk(ship)) {
      lastSunk = ship;
      return Shot.sunk;
    }
    return Shot.hit;
  }
}

/// Computer gunner: fires in a checkerboard until it finds a ship, then
/// works along it until it sinks.
class SeaAi {
  SeaAi({Random? rng}) : _rng = rng ?? Random();

  final Random _rng;
  final Set<int> _tried = {};
  final List<int> _openHits = [];

  int choose() {
    // Two hits in a line: keep going along that line.
    if (_openHits.length >= 2) {
      final a = _openHits.first, b = _openHits[1];
      final across = a ~/ Fleet.size == b ~/ Fleet.size;
      final line = [..._openHits]..sort();
      final ends = across ? [line.first - 1, line.last + 1] : [line.first - Fleet.size, line.last + Fleet.size];
      for (final e in ends) {
        if (e < 0 || e >= Fleet.size * Fleet.size || _tried.contains(e)) continue;
        if (across && e ~/ Fleet.size != a ~/ Fleet.size) continue;
        return e;
      }
    }
    // One hit: try around it.
    for (final h in _openHits) {
      final around = Fleet.neighbours(h).where((n) => !_tried.contains(n)).toList()..shuffle(_rng);
      if (around.isNotEmpty) return around.first;
    }
    // Hunt on a checkerboard (every ship covers at least one dark square).
    final options = [
      for (var i = 0; i < Fleet.size * Fleet.size; i++)
        if (!_tried.contains(i) && (i ~/ Fleet.size + i % Fleet.size).isEven) i,
    ];
    if (options.isEmpty) {
      final rest = [for (var i = 0; i < Fleet.size * Fleet.size; i++) if (!_tried.contains(i)) i];
      return rest[_rng.nextInt(rest.length)];
    }
    return options[_rng.nextInt(options.length)];
  }

  /// Tells the gunner how its shot at [cell] went.
  void learn(int cell, Shot result, Ship? sunk) {
    _tried.add(cell);
    if (result == Shot.hit) _openHits.add(cell);
    if (result == Shot.sunk) {
      _openHits
        ..add(cell)
        ..removeWhere((h) => sunk!.cells.contains(h));
      // Ships never touch, so the squares around a sunk ship are empty.
      for (final c in sunk!.cells) {
        _tried.addAll(Fleet.neighbours(c, diagonal: true));
      }
    }
  }
}
