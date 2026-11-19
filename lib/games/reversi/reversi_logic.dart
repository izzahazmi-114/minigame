import 'dart:math';

/// The rules of Reversi, with no drawing code.
///
/// Cells hold 1 for the player (dark, moves first), -1 for the computer and
/// 0 when empty. A move must trap a straight line of enemy discs between the
/// new disc and another of yours; every trapped disc flips. A side with no
/// move passes, and the game ends when neither side can move.
class Reversi {
  Reversi() {
    reset();
  }

  final List<int> board = List.filled(64, 0);

  /// 1 when it is the player's turn, -1 for the computer.
  int turn = 1;

  static const _dirs = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)];

  void reset() {
    board.fillRange(0, 64, 0);
    board[27] = -1;
    board[36] = -1;
    board[28] = 1;
    board[35] = 1;
    turn = 1;
  }

  Reversi copy() => Reversi()
    ..board.setAll(0, board)
    ..turn = turn;

  int count(int side) => board.where((c) => c == side).length;

  /// The discs that would flip if [side] played at [s]; empty if illegal.
  List<int> flips(int s, int side) {
    if (board[s] != 0) return const [];
    final out = <int>[];
    final r = s ~/ 8, c = s % 8;
    for (final (dr, dc) in _dirs) {
      final line = <int>[];
      var nr = r + dr, nc = c + dc;
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8 && board[nr * 8 + nc] == -side) {
        line.add(nr * 8 + nc);
        nr += dr;
        nc += dc;
      }
      if (line.isNotEmpty && nr >= 0 && nr < 8 && nc >= 0 && nc < 8 && board[nr * 8 + nc] == side) {
        out.addAll(line);
      }
    }
    return out;
  }

  List<int> movesFor(int side) => [for (var s = 0; s < 64; s++) if (flips(s, side).isNotEmpty) s];

  List<int> get legalMoves => movesFor(turn);

  /// Places a disc for the side to move. Returns the flipped squares. Then
  /// hands the turn over, or keeps it if the other side has to pass.
  List<int> play(int s) {
    final f = flips(s, turn);
    if (f.isEmpty) throw ArgumentError('Illegal move at $s');
    board[s] = turn;
    for (final x in f) {
      board[x] = turn;
    }
    if (movesFor(-turn).isNotEmpty) turn = -turn;
    return f;
  }

  bool get isOver => movesFor(1).isEmpty && movesFor(-1).isEmpty;
}

/// Computer opponent: a short alpha-beta search that values corners and
/// mobility.
class ReversiAi {
  ReversiAi({this.depth = 3, Random? rng}) : _rng = rng ?? Random();

  final int depth;
  final Random _rng;

  static const List<int> _weights = [
    100, -20, 10, 5, 5, 10, -20, 100, //
    -20, -50, -2, -2, -2, -2, -50, -20,
    10, -2, 1, 1, 1, 1, -2, 10,
    5, -2, 1, 0, 0, 1, -2, 5,
    5, -2, 1, 0, 0, 1, -2, 5,
    10, -2, 1, 1, 1, 1, -2, 10,
    -20, -50, -2, -2, -2, -2, -50, -20,
    100, -20, 10, 5, 5, 10, -20, 100,
  ];

  int choose(Reversi game) {
    final side = game.turn;
    final moves = game.legalMoves..shuffle(_rng);
    var best = moves.first;
    var bestScore = -1 << 30;
    for (final m in moves) {
      final g = game.copy()..play(m);
      final s = _search(g, depth - 1, -1 << 30, 1 << 30, side);
      if (s > bestScore) {
        bestScore = s;
        best = m;
      }
    }
    return best;
  }

  /// Minimax with alpha-beta, scored for [me].
  int _search(Reversi g, int depth, int alpha, int beta, int me) {
    if (g.isOver) {
      final diff = g.count(me) - g.count(-me);
      return diff * 1000;
    }
    if (depth <= 0) return evaluate(g, me);
    final moves = g.legalMoves;
    if (g.turn == me) {
      var best = -1 << 30;
      for (final m in moves) {
        best = max(best, _search(g.copy()..play(m), depth - 1, alpha, beta, me));
        alpha = max(alpha, best);
        if (alpha >= beta) break;
      }
      return best;
    } else {
      var best = 1 << 30;
      for (final m in moves) {
        best = min(best, _search(g.copy()..play(m), depth - 1, alpha, beta, me));
        beta = min(beta, best);
        if (alpha >= beta) break;
      }
      return best;
    }
  }

  static int evaluate(Reversi g, int me) {
    var score = 0;
    for (var s = 0; s < 64; s++) {
      score += g.board[s] * _weights[s];
    }
    final mobility = g.movesFor(me).length - g.movesFor(-me).length;
    return score * me + mobility * 5;
  }
}
