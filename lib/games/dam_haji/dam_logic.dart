import 'dart:math';

/// A square index 0–63, row-major from the top-left.
typedef Square = int;

int rowOf(Square s) => s ~/ 8;
int colOf(Square s) => s % 8;
Square sq(int row, int col) => row * 8 + col;
bool onBoard(int row, int col) => row >= 0 && row < 8 && col >= 0 && col < 8;

/// A full move: the squares the piece lands on, in order, and what it takes.
class DamMove {
  const DamMove(this.from, this.path, this.captured);

  final Square from;
  final List<Square> path;
  final List<Square> captured;

  Square get to => path.last;
  bool get isCapture => captured.isNotEmpty;

  @override
  String toString() => 'DamMove($from→${path.join('→')} x$captured)';
}

/// The rules of Dam Haji (Malaysian checkers), with no drawing code.
///
/// Pieces: 1 = player man, 2 = player haji (king), -1 / -2 = computer.
/// The player starts at the bottom and moves up.
///  * Men step one square diagonally forward, but capture in all four
///    diagonal directions.
///  * Capturing is optional: any piece may move. Once a capture starts it
///    keeps going while it can.
///  * A man that finishes its move on the far row is crowned haji.
///  * A haji flies any distance along a diagonal and captures from afar,
///    landing on any empty square beyond the piece it jumps.
///  * You lose when it is your turn and you have no legal move.
class DamHaji {
  DamHaji() {
    reset();
  }

  /// Moves in a row without a capture before the game is called a draw.
  static const int drawAfter = 60;

  final List<int> board = List.filled(64, 0);
  bool playerTurn = true;
  int quietMoves = 0;

  void reset() {
    board.fillRange(0, 64, 0);
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if ((r + c).isOdd) {
          if (r < 3) board[sq(r, c)] = -1;
          if (r > 4) board[sq(r, c)] = 1;
        }
      }
    }
    playerTurn = true;
    quietMoves = 0;
  }

  DamHaji copy() => DamHaji()
    ..board.setAll(0, board)
    ..playerTurn = playerTurn
    ..quietMoves = quietMoves;

  int count({required bool player}) => board.where((p) => player ? p > 0 : p < 0).length;

  static bool _mine(int piece, bool player) => player ? piece > 0 : piece < 0;

  static const _dirs = [(-1, -1), (-1, 1), (1, -1), (1, 1)];

  /// Every move the side to play may make: captures first, then quiet steps.
  List<DamMove> legalMoves() {
    final caps = <DamMove>[];
    final steps = <DamMove>[];
    for (var s = 0; s < 64; s++) {
      final p = board[s];
      if (!_mine(p, playerTurn)) continue;
      _captures(s, s, p, [], [], caps);
      _steps(s, p, steps);
    }
    return [...caps, ...steps];
  }

  void _steps(Square s, int piece, List<DamMove> out) {
    final r = rowOf(s), c = colOf(s);
    final king = piece.abs() == 2;
    final forward = piece > 0 ? -1 : 1;
    for (final (dr, dc) in _dirs) {
      if (!king && dr != forward) continue;
      var nr = r + dr, nc = c + dc;
      while (onBoard(nr, nc) && board[sq(nr, nc)] == 0) {
        out.add(DamMove(s, [sq(nr, nc)], const []));
        if (!king) break;
        nr += dr;
        nc += dc;
      }
    }
  }

  /// Finds every complete capture sequence for the piece that started on
  /// [origin] and is now on [at]. Taken pieces stay on the board until the
  /// move ends, so they block but cannot be jumped twice.
  void _captures(Square origin, Square at, int piece, List<Square> path, List<Square> taken, List<DamMove> out) {
    final r = rowOf(at), c = colOf(at);
    final king = piece.abs() == 2;
    final player = piece > 0;
    var extended = false;

    bool empty(int row, int col) {
      final s = sq(row, col);
      return board[s] == 0 || s == origin;
    }

    for (final (dr, dc) in _dirs) {
      var nr = r + dr, nc = c + dc;
      if (king) {
        while (onBoard(nr, nc) && empty(nr, nc)) {
          nr += dr;
          nc += dc;
        }
      }
      if (!onBoard(nr, nc)) continue;
      final victim = sq(nr, nc);
      if (!_mine(board[victim], !player) || taken.contains(victim)) continue;
      var lr = nr + dr, lc = nc + dc;
      while (onBoard(lr, lc) && empty(lr, lc)) {
        final land = sq(lr, lc);
        extended = true;
        _captures(origin, land, piece, [...path, land], [...taken, victim], out);
        if (!king) break;
        lr += dr;
        lc += dc;
      }
    }
    if (!extended && taken.isNotEmpty) out.add(DamMove(origin, path, taken));
  }

  /// Plays [m]. Returns true if the piece was crowned.
  bool apply(DamMove m) {
    final piece = board[m.from];
    board[m.from] = 0;
    for (final t in m.captured) {
      board[t] = 0;
    }
    var crowned = false;
    var placed = piece;
    if (piece.abs() == 1 && rowOf(m.to) == (piece > 0 ? 0 : 7)) {
      placed = piece * 2;
      crowned = true;
    }
    board[m.to] = placed;
    quietMoves = m.isCapture ? 0 : quietMoves + 1;
    playerTurn = !playerTurn;
    return crowned;
  }

  bool get isDraw => quietMoves >= drawAfter;
  bool get isOver => isDraw || legalMoves().isEmpty;

  /// True if the player won, false if the computer won, null otherwise.
  bool? get playerWon {
    if (isDraw || legalMoves().isNotEmpty) return null;
    return !playerTurn;
  }
}

/// Alpha-beta search opponent for the computer side.
class DamAi {
  DamAi({this.depth = 4, Random? rng}) : _rng = rng ?? Random();

  final int depth;
  final Random _rng;

  DamMove choose(DamHaji game) {
    final moves = game.legalMoves()..shuffle(_rng);
    var best = moves.first;
    var bestScore = -1 << 30;
    for (final m in moves) {
      final g = game.copy()..apply(m);
      final s = -_negamax(g, depth - 1, -1 << 30, 1 << 30);
      if (s > bestScore) {
        bestScore = s;
        best = m;
      }
    }
    return best;
  }

  /// Score from the point of view of the side to move.
  int _negamax(DamHaji g, int depth, int alpha, int beta) {
    final moves = g.legalMoves();
    if (moves.isEmpty) return -100000 - depth;
    if (depth <= 0 || g.isDraw) return _evaluate(g);
    var best = -1 << 30;
    for (final m in moves) {
      final s = -_negamax(g.copy()..apply(m), depth - 1, -beta, -alpha);
      if (s > best) best = s;
      if (best > alpha) alpha = best;
      if (alpha >= beta) break;
    }
    return best;
  }

  static int _evaluate(DamHaji g) {
    var score = 0;
    for (var s = 0; s < 64; s++) {
      final p = g.board[s];
      if (p == 0) continue;
      final r = rowOf(s);
      var v = p.abs() == 2 ? 320 : 100;
      if (p.abs() == 1) v += 4 * (p > 0 ? 7 - r : r); // Closer to crowning.
      final c = colOf(s);
      if (c > 1 && c < 6 && r > 1 && r < 6) v += 5; // Centre squares.
      score += p > 0 ? v : -v;
    }
    return g.playerTurn ? score : -score;
  }
}
