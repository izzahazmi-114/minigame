import 'dart:math';

/// A hidden picture. Each row is a string where '#' is a filled square.
class PicturePuzzle {
  const PicturePuzzle(this.name, this.picture, this.color);

  final String name;
  final List<String> picture;

  /// ARGB colour the picture is painted in once solved.
  final int color;

  int get rows => picture.length;
  int get cols => picture.first.length;
  bool filledAt(int r, int c) => picture[r][c] == '#';

  List<int> rowClue(int r) => clueOf([for (var c = 0; c < cols; c++) filledAt(r, c)]);
  List<int> colClue(int c) => clueOf([for (var r = 0; r < rows; r++) filledAt(r, c)]);

  /// Lengths of each run of filled squares; [0] for an empty line.
  static List<int> clueOf(List<bool> line) {
    final runs = <int>[];
    var run = 0;
    for (final f in line) {
      if (f) {
        run++;
      } else if (run > 0) {
        runs.add(run);
        run = 0;
      }
    }
    if (run > 0) runs.add(run);
    return runs.isEmpty ? [0] : runs;
  }
}

/// The puzzles, easiest first.
const List<PicturePuzzle> puzzles = [
  PicturePuzzle('Heart', [
    '.#.#.',
    '#####',
    '#####',
    '.###.',
    '..#..',
  ], 0xFFE5404F),
  PicturePuzzle('Ketupat', [
    '..#..',
    '.###.',
    '##.##',
    '.###.',
    '..#..',
  ], 0xFF3FA34D),
  PicturePuzzle('Mushroom', [
    '..##..',
    '.####.',
    '######',
    '#.##.#',
    '..##..',
    '.####.',
  ], 0xFFE5604F),
  PicturePuzzle('Kucing', [
    '#.....#',
    '##...##',
    '#######',
    '#.###.#',
    '#######',
    '.#####.',
    '..#.#..',
  ], 0xFFFF9F43),
  PicturePuzzle('Teh Tarik', [
    '######.',
    '#....##',
    '#....#.',
    '#....##',
    '######.',
    '.####..',
    '######.',
  ], 0xFFB5763C),
  PicturePuzzle('Ikan', [
    '..###...',
    '.#####.#',
    '#.######',
    '########',
    '.#####.#',
    '..###...',
  ], 0xFF3FA9F5),
  PicturePuzzle('Wau', [
    '....#....',
    '...###...',
    '..#####..',
    '.###.###.',
    '#########',
    '.###.###.',
    '..#####..',
    '...###...',
    '....#....',
  ], 0xFF9B6BFF),
  PicturePuzzle('Rumah Kampung', [
    '....##....',
    '...####...',
    '..######..',
    '.########.',
    '##########',
    '.#......#.',
    '.#.##.#.#.',
    '.#.##...#.',
    '.#.##...#.',
    '##########',
  ], 0xFF8A4F24),
];

enum CellMark { empty, filled, crossed }

enum FillResult { filled, mistake, ignored }

/// Play state for one puzzle, with no drawing code.
///
/// Filling a square that is not in the picture is a mistake: it is crossed
/// out for you and costs a life. Crossing out squares is free and is just a
/// note to yourself.
class Nonogram {
  Nonogram(this.puzzle) : marks = List.generate(puzzle.rows, (_) => List.filled(puzzle.cols, CellMark.empty));

  final PicturePuzzle puzzle;
  final List<List<CellMark>> marks;
  int mistakes = 0;

  /// Squares marked crossed because of a mistake, drawn in red.
  final Set<(int, int)> wrong = {};

  bool get solved {
    for (var r = 0; r < puzzle.rows; r++) {
      for (var c = 0; c < puzzle.cols; c++) {
        if (puzzle.filledAt(r, c) && marks[r][c] != CellMark.filled) return false;
      }
    }
    return true;
  }

  bool rowDone(int r) => [for (var c = 0; c < puzzle.cols; c++) c].every((c) => !puzzle.filledAt(r, c) || marks[r][c] == CellMark.filled);
  bool colDone(int c) => [for (var r = 0; r < puzzle.rows; r++) r].every((r) => !puzzle.filledAt(r, c) || marks[r][c] == CellMark.filled);

  FillResult fill(int r, int c) {
    if (marks[r][c] != CellMark.empty) return FillResult.ignored;
    if (puzzle.filledAt(r, c)) {
      marks[r][c] = CellMark.filled;
      return FillResult.filled;
    }
    marks[r][c] = CellMark.crossed;
    wrong.add((r, c));
    mistakes++;
    return FillResult.mistake;
  }

  /// Sets a cross on or off. Filled squares and red crosses stay put.
  void setCross(int r, int c, bool on) {
    if (marks[r][c] == CellMark.filled || wrong.contains((r, c))) return;
    marks[r][c] = on ? CellMark.crossed : CellMark.empty;
  }
}

/// Solves a puzzle one line at a time, the way a person would: for each row
/// and column, find what every arrangement that fits the clue agrees on.
/// Returns true if this alone finishes the picture, which means it has one
/// answer and never needs guessing.
bool solvableByLines(PicturePuzzle p) {
  // null = unknown, true = filled, false = empty.
  final grid = List.generate(p.rows, (_) => List<bool?>.filled(p.cols, null));
  var changed = true;
  while (changed) {
    changed = false;
    for (var r = 0; r < p.rows; r++) {
      final line = grid[r];
      final solved = _solveLine(p.rowClue(r), line);
      if (solved == null) return false;
      for (var c = 0; c < p.cols; c++) {
        if (line[c] == null && solved[c] != null) {
          line[c] = solved[c];
          changed = true;
        }
      }
    }
    for (var c = 0; c < p.cols; c++) {
      final line = [for (var r = 0; r < p.rows; r++) grid[r][c]];
      final solved = _solveLine(p.colClue(c), line);
      if (solved == null) return false;
      for (var r = 0; r < p.rows; r++) {
        if (grid[r][c] == null && solved[r] != null) {
          grid[r][c] = solved[r];
          changed = true;
        }
      }
    }
  }
  for (var r = 0; r < p.rows; r++) {
    for (var c = 0; c < p.cols; c++) {
      if (grid[r][c] != p.filledAt(r, c)) return false;
    }
  }
  return true;
}

/// Every arrangement of [clue] that fits [known], merged: a square is set
/// only if all arrangements agree. Returns null if nothing fits.
List<bool?>? _solveLine(List<int> clue, List<bool?> known) {
  final n = known.length;
  final runs = clue.first == 0 ? <int>[] : clue;
  List<bool?>? merged;

  void place(int run, int start, List<bool> line) {
    if (run == runs.length) {
      for (var i = start; i < n; i++) {
        if (known[i] == true) return;
      }
      final full = [...line, ...List.filled(max(0, n - line.length), false)];
      if (merged == null) {
        merged = List<bool?>.of(full);
      } else {
        for (var i = 0; i < n; i++) {
          if (merged![i] != full[i]) merged![i] = null;
        }
      }
      return;
    }
    final len = runs[run];
    final rest = runs.skip(run + 1).fold(0, (a, b) => a + b + 1);
    for (var s = start; s + len + rest <= n; s++) {
      // Squares between the previous run and this one are empty.
      if (known.sublist(start, s).contains(true)) break;
      if (known.sublist(s, s + len).contains(false)) continue;
      if (s + len < n && known[s + len] == true) continue;
      final next = [...line, ...List.filled(s - start, false), ...List.filled(len, true)];
      if (s + len < n) next.add(false);
      place(run + 1, min(n, s + len + 1), next);
    }
  }

  place(0, 0, []);
  return merged;
}
