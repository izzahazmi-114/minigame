import 'dart:math';

/// The rules of Four in a Row, with no drawing code.
///
/// Cells are row-major with row 0 at the top. 1 is the first player
/// (coral), 2 the second (gold). Discs drop to the lowest empty cell of a
/// column; four in a line in any direction wins.
class FourInARow {
  FourInARow() {
    reset();
  }

  static const int cols = 7;
  static const int rows = 6;

  final List<int> cells = List.filled(cols * rows, 0);
  int turn = 1;
  int? winner;

  /// The four (or more) winning cells, once someone wins.
  List<int> winLine = [];
  int moves = 0;

  static int idx(int row, int col) => row * cols + col;

  void reset() {
    cells.fillRange(0, cells.length, 0);
    turn = 1;
    winner = null;
    winLine = [];
    moves = 0;
  }

  FourInARow copy() {
    final g = FourInARow();
    g.cells.setAll(0, cells);
    g.turn = turn;
    g.winner = winner;
    g.moves = moves;
    return g;
  }

  bool canDrop(int col) => winner == null && col >= 0 && col < cols && cells[col] == 0;
  List<int> get validCols => [for (var c = 0; c < cols; c++) if (canDrop(c)) c];
  bool get isFull => moves == cols * rows;
  bool get isOver => winner != null || isFull;

  /// The row a disc dropped in [col] would land on, or -1 if full.
  int landingRow(int col) {
    for (var r = rows - 1; r >= 0; r--) {
      if (cells[idx(r, col)] == 0) return r;
    }
    return -1;
  }

  /// Drops a disc for the player to move. Returns the row it landed on.
  int drop(int col) {
    if (!canDrop(col)) throw ArgumentError('Column $col is full or the game is over');
    final r = landingRow(col);
    cells[idx(r, col)] = turn;
    moves++;
    final line = _lineThrough(r, col, turn);
    if (line.length >= 4) {
      winner = turn;
      winLine = line;
    } else {
      turn = 3 - turn;
    }
    return r;
  }

  /// Takes back the disc at the top of [col] (for the search).
  void undrop(int col) {
    for (var r = 0; r < rows; r++) {
      final i = idx(r, col);
      if (cells[i] != 0) {
        if (winner == null) turn = 3 - turn;
        cells[i] = 0;
        moves--;
        winner = null;
        winLine = [];
        return;
      }
    }
  }

  static const _dirs = [(0, 1), (1, 0), (1, 1), (1, -1)];

  /// The longest line of [player]'s discs through (r, c), if 4 or more.
  List<int> _lineThrough(int r, int c, int player) {
    for (final (dr, dc) in _dirs) {
      final line = [idx(r, c)];
      for (final sign in const [1, -1]) {
        var rr = r + dr * sign, cc = c + dc * sign;
        while (rr >= 0 && rr < rows && cc >= 0 && cc < cols && cells[idx(rr, cc)] == player) {
          line.add(idx(rr, cc));
          rr += dr * sign;
          cc += dc * sign;
        }
      }
      if (line.length >= 4) return line;
    }
    return const [];
  }
}

/// Computer opponent: an alpha-beta search that looks [depth] moves ahead.
class FourAi {
  FourAi({this.depth = 5, Random? rng}) : _rng = rng ?? Random();

  final int depth;
  final Random _rng;

  static const int _win = 1000000;

  /// Centre columns first: they lead to more lines, so pruning works better.
  static const List<int> _order = [3, 2, 4, 1, 5, 0, 6];

  int choose(FourInARow game) {
    final g = game.copy();
    final me = g.turn;
    final moves = [for (final c in _order) if (g.canDrop(c)) c];
    // Win at once if we can; otherwise block an immediate loss.
    for (final c in moves) {
      g.drop(c);
      final won = g.winner == me;
      g.undrop(c);
      if (won) return c;
    }
    var bestScore = -_win * 10;
    final best = <int>[];
    for (final c in moves) {
      g.drop(c);
      final s = -_negamax(g, depth - 1, -_win * 10, _win * 10);
      g.undrop(c);
      if (s > bestScore) {
        bestScore = s;
        best
          ..clear()
          ..add(c);
      } else if (s == bestScore) {
        best.add(c);
      }
    }
    return best[_rng.nextInt(best.length)];
  }

  int _negamax(FourInARow g, int depth, int alpha, int beta) {
    if (g.winner != null) return -(_win + depth); // The player who just moved won.
    if (g.isFull) return 0;
    if (depth == 0) return evaluate(g, g.turn);
    var best = -_win * 10;
    for (final c in _order) {
      if (!g.canDrop(c)) continue;
      g.drop(c);
      final s = -_negamax(g, depth - 1, -beta, -alpha);
      g.undrop(c);
      if (s > best) best = s;
      if (best > alpha) alpha = best;
      if (alpha >= beta) break;
    }
    return best;
  }

  /// How good the board looks for [player], counting every window of four.
  static int evaluate(FourInARow g, int player) {
    final other = 3 - player;
    var score = 0;
    for (var r = 0; r < FourInARow.rows; r++) {
      if (g.cells[FourInARow.idx(r, 3)] == player) score += 3;
      if (g.cells[FourInARow.idx(r, 3)] == other) score -= 3;
    }
    for (final (dr, dc) in FourInARow._dirs) {
      for (var r = 0; r < FourInARow.rows; r++) {
        for (var c = 0; c < FourInARow.cols; c++) {
          final er = r + dr * 3, ec = c + dc * 3;
          if (er < 0 || er >= FourInARow.rows || ec < 0 || ec >= FourInARow.cols) continue;
          var mine = 0, theirs = 0;
          for (var k = 0; k < 4; k++) {
            final v = g.cells[FourInARow.idx(r + dr * k, c + dc * k)];
            if (v == player) mine++;
            if (v == other) theirs++;
          }
          if (theirs == 0) score += const [0, 1, 4, 20, 1000][mine];
          if (mine == 0) score -= const [0, 1, 5, 25, 1000][theirs];
        }
      }
    }
    return score;
  }
}
