/// The rules of Permaisuri, with no drawing code. One queen in every row,
/// column and colour region, and no two queens touching. Cells are numbered
/// `row * size + col`.
library;

/// Colour names for regions, by region number (hint sentences and drawing).
const List<String> regionNames = ['red', 'orange', 'yellow', 'green', 'teal', 'blue', 'purple', 'pink', 'brown'];

class QueensPuzzle {
  QueensPuzzle(this.size, List<int> regions) : regions = List.unmodifiable(regions) {
    final count = regions.fold(0, (m, r) => r + 1 > m ? r + 1 : m);
    final cells = List.generate(count, (_) => <int>[]);
    for (var c = 0; c < regions.length; c++) {
      cells[regions[c]].add(c);
    }
    regionCells = List.unmodifiable(cells.map(List<int>.unmodifiable));
  }

  /// Reads a board drawn as text, one letter per cell; letters become
  /// region numbers in order of first appearance.
  factory QueensPuzzle.parse(List<String> rows) {
    final ids = <String, int>{};
    final regions = <int>[];
    for (final row in rows) {
      if (row.length != rows.length) throw ArgumentError('Board must be square');
      for (final ch in row.split('')) {
        regions.add(ids.putIfAbsent(ch, () => ids.length));
      }
    }
    return QueensPuzzle(rows.length, regions);
  }

  final int size;

  /// The region of every cell.
  final List<int> regions;

  /// The cells of every region, ascending.
  late final List<List<int>> regionCells;

  int get cellCount => size * size;
  int row(int cell) => cell ~/ size;
  int col(int cell) => cell % size;

  /// True when [a] and [b] are different cells next to each other,
  /// diagonals included.
  bool touching(int a, int b) =>
      a != b && (row(a) - row(b)).abs() <= 1 && (col(a) - col(b)).abs() <= 1;

  /// True when queens on [a] and [b] would break a rule.
  bool conflict(int a, int b) =>
      a != b && (row(a) == row(b) || col(a) == col(b) || regions[a] == regions[b] || touching(a, b));
}

enum Mark { empty, cross, queen }

class QueensBoard {
  QueensBoard(this.puzzle) : _marks = List.filled(puzzle.cellCount, Mark.empty);

  final QueensPuzzle puzzle;
  List<Mark> _marks;
  final List<List<Mark>> _history = [];

  // The stroke in progress: what it paints (cross or empty), the marks
  // before it, and whether it changed anything.
  Mark? _strokePaint;
  List<Mark>? _strokeBefore;

  List<Mark> get marks => List.unmodifiable(_marks);

  Set<int> _where(Mark m) => {
    for (var c = 0; c < _marks.length; c++)
      if (_marks[c] == m) c,
  };

  Set<int> get queens => _where(Mark.queen);
  Set<int> get crosses => _where(Mark.cross);

  /// Queens that break a rule with another queen.
  Set<int> get clashes {
    final q = queens.toList();
    final out = <int>{};
    for (var i = 0; i < q.length; i++) {
      for (var j = i + 1; j < q.length; j++) {
        if (puzzle.conflict(q[i], q[j])) out.addAll([q[i], q[j]]);
      }
    }
    return out;
  }

  bool get solved => queens.length == puzzle.size && clashes.isEmpty;

  /// Empty → cross → queen → empty.
  void tap(int cell) {
    _history.add([..._marks]);
    _marks = [..._marks]
      ..[cell] = switch (_marks[cell]) {
        Mark.empty => Mark.cross,
        Mark.cross => Mark.queen,
        Mark.queen => Mark.empty,
      };
  }

  /// Starts a drag on [cell]: from an empty square it paints crosses, from a
  /// cross it clears them, from a queen it does nothing.
  void strokeStart(int cell) {
    _strokePaint = switch (_marks[cell]) {
      Mark.empty => Mark.cross,
      Mark.cross => Mark.empty,
      Mark.queen => null,
    };
    _strokeBefore = [..._marks];
    strokeOver(cell);
  }

  /// The drag passed over [cell]. Queens are never changed.
  void strokeOver(int cell) {
    final paint = _strokePaint;
    if (paint == null || _marks[cell] == Mark.queen) return;
    _marks = [..._marks]..[cell] = paint;
  }

  /// Ends the drag; it is one undo step if it changed anything.
  void strokeEnd() {
    final before = _strokeBefore;
    if (before != null && !_same(before, _marks)) _history.add(before);
    _strokePaint = null;
    _strokeBefore = null;
  }

  static bool _same(List<Mark> a, List<Mark> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool undo() {
    if (_history.isEmpty) return false;
    _marks = _history.removeLast();
    return true;
  }

  void restart() {
    _history.clear();
    _marks = List.filled(puzzle.cellCount, Mark.empty);
  }
}
