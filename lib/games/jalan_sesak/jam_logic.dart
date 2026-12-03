import 'dart:collection';

/// The rules of Jalan Sesak, with no drawing code. A 6×6 car park full of
/// cars and lorries. Each one slides only along its own direction. Slide them
/// aside until your car (always `vehicles[0]`) reaches the exit on the right
/// wall of row [JamBoard.exitRow].
class Vehicle {
  const Vehicle({required this.row, required this.col, required this.length, required this.horizontal});

  final int row;
  final int col;
  final int length;
  final bool horizontal;

  /// The coordinate that changes when this vehicle slides.
  int get pos => horizontal ? col : row;

  Vehicle movedBy(int delta) => horizontal
      ? Vehicle(row: row, col: col + delta, length: length, horizontal: true)
      : Vehicle(row: row + delta, col: col, length: length, horizontal: false);

  Vehicle at(int newPos) => movedBy(newPos - pos);

  bool covers(int r, int c) => horizontal
      ? r == row && c >= col && c < col + length
      : c == col && r >= row && r < row + length;

  @override
  bool operator ==(Object other) =>
      other is Vehicle && other.row == row && other.col == col && other.length == length && other.horizontal == horizontal;

  @override
  int get hashCode => Object.hash(row, col, length, horizontal);

  @override
  String toString() => 'Vehicle($row,$col,len $length,${horizontal ? 'h' : 'v'})';
}

typedef JamMove = ({int vehicle, int delta});

class JamBoard {
  JamBoard(List<Vehicle> vehicles) : _vehicles = [...vehicles], _start = List.unmodifiable(vehicles);

  static const int size = 6;
  static const int exitRow = 2;

  final List<Vehicle> _vehicles;
  final List<Vehicle> _start;
  final List<List<Vehicle>> _history = [];

  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  /// Real moves made since the level started (undo takes one back).
  int get moves => _history.length;

  bool get isSolved => _vehicles.first.col == size - 2;

  bool get canUndo => _history.isNotEmpty;

  /// How far vehicle [i] can slide back (negative) and forward (positive).
  (int, int) slideRange(int i) => _slideRange(_vehicles, i);

  bool move(int i, int delta) {
    final (lo, hi) = slideRange(i);
    if (delta == 0 || delta < lo || delta > hi) return false;
    _history.add([..._vehicles]);
    _vehicles[i] = _vehicles[i].movedBy(delta);
    return true;
  }

  void undo() {
    if (_history.isEmpty) return;
    final previous = _history.removeLast();
    _vehicles
      ..clear()
      ..addAll(previous);
  }

  void restart() {
    _history.clear();
    _vehicles
      ..clear()
      ..addAll(_start);
  }

  int? vehicleAt(int row, int col) {
    for (var i = 0; i < _vehicles.length; i++) {
      if (_vehicles[i].covers(row, col)) return i;
    }
    return null;
  }

  /// A fresh board starting from this board's current position.
  JamBoard copy() => JamBoard(_vehicles);
}

(int, int) _slideRange(List<Vehicle> vs, int i) {
  final v = vs[i];
  bool free(int r, int c) {
    if (r < 0 || c < 0 || r >= JamBoard.size || c >= JamBoard.size) return false;
    for (var j = 0; j < vs.length; j++) {
      if (j != i && vs[j].covers(r, c)) return false;
    }
    return true;
  }

  var lo = 0;
  while (v.horizontal ? free(v.row, v.col + lo - 1) : free(v.row + lo - 1, v.col)) {
    lo--;
  }
  var hi = 0;
  while (v.horizontal ? free(v.row, v.col + v.length + hi) : free(v.row + v.length + hi, v.col)) {
    hi++;
  }
  return (lo, hi);
}

/// Packs every vehicle's sliding coordinate into one number, base 6.
/// Arithmetic only, so it stays exact on the web (up to 20 vehicles).
int stateKey(List<Vehicle> vs) {
  var key = 0;
  for (final v in vs) {
    key = key * JamBoard.size + v.pos;
  }
  return key;
}

/// Every position one move away from [vs], with the move that gets there.
Iterable<(JamMove, List<Vehicle>)> neighbours(List<Vehicle> vs) sync* {
  for (var i = 0; i < vs.length; i++) {
    final (lo, hi) = _slideRange(vs, i);
    for (var d = lo; d <= hi; d++) {
      if (d == 0) continue;
      final next = [...vs];
      next[i] = vs[i].movedBy(d);
      yield ((vehicle: i, delta: d), next);
    }
  }
}

bool isSolvedState(List<Vehicle> vs) => vs.first.col == JamBoard.size - 2;

/// Shortest list of moves that solves [board] from where it is now.
/// Empty when already solved; null when it can't be solved or the search
/// visits more than [maxStates] positions.
List<JamMove>? solve(JamBoard board, {int maxStates = 200000}) {
  final startVs = board.vehicles;
  if (isSolvedState(startVs)) return [];
  final startKey = stateKey(startVs);
  final parent = <int, (int, JamMove)>{startKey: (startKey, (vehicle: -1, delta: 0))};
  final queue = Queue<List<Vehicle>>()..add(startVs);
  while (queue.isNotEmpty) {
    final vs = queue.removeFirst();
    final key = stateKey(vs);
    for (final (move, next) in neighbours(vs)) {
      final nk = stateKey(next);
      if (parent.containsKey(nk)) continue;
      if (parent.length >= maxStates) return null;
      parent[nk] = (key, move);
      if (isSolvedState(next)) {
        final path = <JamMove>[];
        var k = nk;
        while (k != startKey) {
          final (prev, m) = parent[k]!;
          path.add(m);
          k = prev;
        }
        return path.reversed.toList();
      }
      queue.add(next);
    }
  }
  return null;
}

/// Fewest moves = 3 stars, up to 3 extra = 2, more = 1. A hint caps it at 1.
int starsFor(int moves, int fewest, {required bool hintUsed}) {
  if (hintUsed) return 1;
  if (moves <= fewest) return 3;
  if (moves <= fewest + 3) return 2;
  return 1;
}
