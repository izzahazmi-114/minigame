import 'dart:math';

/// The rules of Ultimate Tic-Tac-Toe, with no drawing code.
///
/// Nine small boards sit in a 3×3 grid. Cells are indexed `board * 9 + cell`,
/// both 0..8 in reading order. 1 is X (moves first), 2 is O.
///
/// The cell you play in sends your opponent to the matching small board. If
/// that board is already won or full, they may play in any open board. Win a
/// small board with three in a row; win the game with three small boards in a
/// row.
class UltimateTtt {
  UltimateTtt() {
    reset();
  }

  static const List<List<int>> lines = [
    [0, 1, 2], [3, 4, 5], [6, 7, 8], //
    [0, 3, 6], [1, 4, 7], [2, 5, 8], //
    [0, 4, 8], [2, 4, 6],
  ];

  /// Small board results.
  static const int open = 0, drawn = 3;

  final List<int> cells = List.filled(81, 0);

  /// Per small board: 0 open, 1 or 2 won by that player, 3 full with no winner.
  final List<int> boards = List.filled(9, 0);
  int turn = 1;

  /// The small board the player to move must use, or null for any open board.
  int? forced;
  int? winner;
  bool _drawn = false;

  /// The three small boards that won the game.
  List<int> winLine = [];
  int moves = 0;
  int? lastMove;

  final List<_Undo> _history = [];

  void reset() {
    cells.fillRange(0, 81, 0);
    boards.fillRange(0, 9, 0);
    turn = 1;
    forced = null;
    winner = null;
    _drawn = false;
    winLine = [];
    moves = 0;
    lastMove = null;
    _history.clear();
  }

  UltimateTtt copy() {
    final g = UltimateTtt();
    g.cells.setAll(0, cells);
    g.boards.setAll(0, boards);
    g.turn = turn;
    g.forced = forced;
    g.winner = winner;
    g._drawn = _drawn;
    g.moves = moves;
    g.lastMove = lastMove;
    return g;
  }

  bool get isOver => winner != null || _drawn;
  bool get isDraw => _drawn;

  /// True if a move may be made in small board [b] right now.
  bool boardPlayable(int b) => !isOver && boards[b] == open && (forced == null || forced == b);

  bool canPlay(int i) => i >= 0 && i < 81 && cells[i] == 0 && boardPlayable(i ~/ 9);

  List<int> get legalMoves => [
        for (var b = 0; b < 9; b++)
          if (boardPlayable(b))
            for (var c = 0; c < 9; c++)
              if (cells[b * 9 + c] == 0) b * 9 + c,
      ];

  /// Plays for the player to move at cell [i].
  void play(int i) {
    if (!canPlay(i)) throw ArgumentError('Cell $i is not playable');
    final b = i ~/ 9, c = i % 9;
    _history.add(_Undo(i, forced, boards[b], lastMove));
    cells[i] = turn;
    moves++;
    lastMove = i;

    if (_lineOf(b * 9, turn) != null) {
      boards[b] = turn;
    } else if (_full(b)) {
      boards[b] = drawn;
    }

    if (boards[b] == turn) {
      final line = _bigLine(turn);
      if (line != null) {
        winner = turn;
        winLine = line;
        return;
      }
    }

    forced = boards[c] == open ? c : null;
    if (!boards.contains(open)) {
      _drawn = true;
      return;
    }
    turn = 3 - turn;
  }

  /// Takes back the last move (for the search).
  void undo() {
    final u = _history.removeLast();
    final b = u.cell ~/ 9;
    if (!isOver) turn = 3 - turn;
    cells[u.cell] = 0;
    boards[b] = u.board;
    forced = u.forced;
    lastMove = u.lastMove;
    winner = null;
    _drawn = false;
    winLine = [];
    moves--;
  }

  /// The winning three cells of small board [b] (as cell 0..8), if any.
  List<int>? smallLine(int b) => _lineOf(b * 9, boards[b] == 1 || boards[b] == 2 ? boards[b] : -1);

  List<int>? _lineOf(int base, int player) {
    for (final l in lines) {
      if (cells[base + l[0]] == player && cells[base + l[1]] == player && cells[base + l[2]] == player) return l;
    }
    return null;
  }

  List<int>? _bigLine(int player) {
    for (final l in lines) {
      if (boards[l[0]] == player && boards[l[1]] == player && boards[l[2]] == player) return l;
    }
    return null;
  }

  bool _full(int b) {
    for (var c = 0; c < 9; c++) {
      if (cells[b * 9 + c] == 0) return false;
    }
    return true;
  }
}

class _Undo {
  _Undo(this.cell, this.forced, this.board, this.lastMove);
  final int cell;
  final int? forced;
  final int board;
  final int? lastMove;
}

/// Computer opponent: an alpha-beta search [depth] moves deep.
class UltimateAi {
  UltimateAi({this.depth = 4, Random? rng}) : _rng = rng ?? Random();

  final int depth;
  final Random _rng;

  static const int _win = 1000000;

  /// Centre, then corners, then edges.
  static const List<int> _weight = [3, 2, 3, 2, 4, 2, 3, 2, 3];

  int choose(UltimateTtt game) {
    final g = game.copy();
    final me = g.turn;
    final moves = g.legalMoves;
    for (final m in moves) {
      g.play(m);
      final won = g.winner == me;
      g.undo();
      if (won) return m;
    }
    var bestScore = -_win * 10;
    final best = <int>[];
    for (final m in _ordered(g, moves)) {
      g.play(m);
      final s = g.isOver ? _terminal(g, depth) : -_negamax(g, depth - 1, -_win * 10, -bestScore + 1);
      g.undo();
      if (s > bestScore) {
        bestScore = s;
        best
          ..clear()
          ..add(m);
      } else if (s == bestScore) {
        best.add(m);
      }
    }
    return best[_rng.nextInt(best.length)];
  }

  /// Score for the player who just moved into a finished game.
  int _terminal(UltimateTtt g, int depth) => g.winner != null ? _win + depth : 0;

  int _negamax(UltimateTtt g, int depth, int alpha, int beta) {
    if (g.winner != null) return -(_win + depth); // The player who just moved won.
    if (g.isDraw) return 0;
    if (depth == 0) return evaluate(g, g.turn);
    var best = -_win * 10;
    for (final m in _ordered(g, g.legalMoves)) {
      g.play(m);
      final s = -_negamax(g, depth - 1, -beta, -alpha);
      g.undo();
      if (s > best) best = s;
      if (best > alpha) alpha = best;
      if (alpha >= beta) break;
    }
    return best;
  }

  /// Better-looking moves first so pruning cuts more.
  List<int> _ordered(UltimateTtt g, List<int> moves) {
    final scored = [for (final m in moves) (m, _weight[m % 9] + (g.boards[m % 9] == UltimateTtt.open ? 0 : -3))];
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final s in scored) s.$1];
  }

  /// How good the position looks for [player].
  static int evaluate(UltimateTtt g, int player) {
    final other = 3 - player;
    var score = 0;
    // Small boards already won, weighted by where they sit.
    for (var b = 0; b < 9; b++) {
      if (g.boards[b] == player) score += 60 * _weight[b];
      if (g.boards[b] == other) score -= 60 * _weight[b];
    }
    // Lines of small boards still winnable.
    for (final l in UltimateTtt.lines) {
      var mine = 0, theirs = 0, dead = false;
      for (final b in l) {
        if (g.boards[b] == player) mine++;
        if (g.boards[b] == other) theirs++;
        if (g.boards[b] == UltimateTtt.drawn) dead = true;
      }
      if (dead) continue;
      if (theirs == 0) score += const [0, 40, 300, 0][mine];
      if (mine == 0) score -= const [0, 40, 300, 0][theirs];
    }
    // Two-in-a-rows inside open small boards.
    for (var b = 0; b < 9; b++) {
      if (g.boards[b] != UltimateTtt.open) continue;
      final base = b * 9;
      for (final l in UltimateTtt.lines) {
        var mine = 0, theirs = 0;
        for (final c in l) {
          final v = g.cells[base + c];
          if (v == player) mine++;
          if (v == other) theirs++;
        }
        if (theirs == 0 && mine == 2) score += 6 * _weight[b];
        if (mine == 0 && theirs == 2) score -= 6 * _weight[b];
      }
      if (g.cells[base + 4] == player) score += 2;
      if (g.cells[base + 4] == other) score -= 2;
    }
    // Being able to play anywhere is a big help.
    if (g.forced == null) score += 25;
    return score;
  }
}
