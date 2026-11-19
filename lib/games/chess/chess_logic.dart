import 'dart:math';

/// Piece codes. Positive is white (the player), negative is black.
const int pawn = 1, knight = 2, bishop = 3, rook = 4, queen = 5, king = 6;

int rowOf(int s) => s ~/ 8;
int colOf(int s) => s % 8;
int sq(int row, int col) => row * 8 + col;
bool onBoard(int row, int col) => row >= 0 && row < 8 && col >= 0 && col < 8;

/// Material value of a piece type in pawns, used for scoring captures.
const List<int> pieceValue = [0, 1, 3, 3, 5, 9, 0];

class ChessMove {
  const ChessMove(this.from, this.to, {this.promo = 0});

  final int from;
  final int to;

  /// The piece type a pawn becomes, or 0.
  final int promo;

  @override
  bool operator ==(Object other) => other is ChessMove && other.from == from && other.to == to && other.promo == promo;

  @override
  int get hashCode => Object.hash(from, to, promo);

  @override
  String toString() => 'ChessMove($from→$to${promo != 0 ? '=$promo' : ''})';
}

class _Undo {
  _Undo(this.move, this.moved, this.captured, this.capturedAt, this.castling, this.ep, this.halfmove);

  final ChessMove move;
  final int moved;
  final int captured;
  final int capturedAt;
  final int castling;
  final int ep;
  final int halfmove;
}

enum ChessResult { none, whiteWins, blackWins, stalemate, drawFifty, drawMaterial, drawRepetition }

/// The rules of chess, with no drawing code. Row 0 is black's back rank.
///
/// Castling, en passant and promotion are supported. Pawns always promote to
/// a queen, which keeps tapping simple.
class Chess {
  Chess() {
    reset();
  }

  final List<int> board = List.filled(64, 0);
  bool whiteToMove = true;

  /// Bits: 1 white king side, 2 white queen side, 4 black king side,
  /// 8 black queen side.
  int castling = 15;

  /// The square a pawn may capture onto en passant, or -1.
  int ep = -1;

  /// Moves since the last capture or pawn move, in half moves.
  int halfmove = 0;

  final Map<String, int> _seen = {};
  final List<_Undo> _history = [];

  static const _back = [rook, knight, bishop, queen, king, bishop, knight, rook];

  void reset() {
    board.fillRange(0, 64, 0);
    for (var c = 0; c < 8; c++) {
      board[sq(0, c)] = -_back[c];
      board[sq(1, c)] = -pawn;
      board[sq(6, c)] = pawn;
      board[sq(7, c)] = _back[c];
    }
    whiteToMove = true;
    castling = 15;
    ep = -1;
    halfmove = 0;
    _seen.clear();
    _history.clear();
    _seen[_key] = 1;
  }

  /// Clears the board, for setting up positions in tests.
  void clear() {
    board.fillRange(0, 64, 0);
    castling = 0;
    ep = -1;
    halfmove = 0;
    _seen.clear();
    _history.clear();
  }

  String get _key => '${board.join(',')}|$whiteToMove|$castling|$ep';

  static const _knightJumps = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)];
  static const _diag = [(-1, -1), (-1, 1), (1, -1), (1, 1)];
  static const _straight = [(-1, 0), (1, 0), (0, -1), (0, 1)];
  static const _all = [..._diag, ..._straight];

  int kingSquare(bool white) => board.indexOf(white ? king : -king);

  /// True if [s] is attacked by the side [byWhite].
  bool attacked(int s, bool byWhite) {
    final r = rowOf(s), c = colOf(s);
    final sign = byWhite ? 1 : -1;
    // Pawns: a white pawn attacks upwards, so it sits one row below.
    final pr = byWhite ? r + 1 : r - 1;
    for (final dc in const [-1, 1]) {
      if (onBoard(pr, c + dc) && board[sq(pr, c + dc)] == pawn * sign) return true;
    }
    for (final (dr, dc) in _knightJumps) {
      if (onBoard(r + dr, c + dc) && board[sq(r + dr, c + dc)] == knight * sign) return true;
    }
    for (final (dr, dc) in _all) {
      if (onBoard(r + dr, c + dc) && board[sq(r + dr, c + dc)] == king * sign) return true;
    }
    for (final (dr, dc) in _diag) {
      var nr = r + dr, nc = c + dc;
      while (onBoard(nr, nc)) {
        final p = board[sq(nr, nc)];
        if (p != 0) {
          if (p == bishop * sign || p == queen * sign) return true;
          break;
        }
        nr += dr;
        nc += dc;
      }
    }
    for (final (dr, dc) in _straight) {
      var nr = r + dr, nc = c + dc;
      while (onBoard(nr, nc)) {
        final p = board[sq(nr, nc)];
        if (p != 0) {
          if (p == rook * sign || p == queen * sign) return true;
          break;
        }
        nr += dr;
        nc += dc;
      }
    }
    return false;
  }

  bool get inCheck {
    final k = kingSquare(whiteToMove);
    return k >= 0 && attacked(k, !whiteToMove);
  }

  /// Moves that follow the piece rules but may leave the king in check.
  List<ChessMove> pseudoMoves({bool capturesOnly = false}) {
    final out = <ChessMove>[];
    final white = whiteToMove;
    final sign = white ? 1 : -1;
    bool enemy(int p) => white ? p < 0 : p > 0;

    for (var s = 0; s < 64; s++) {
      final p = board[s] * sign;
      if (p <= 0) continue;
      final r = rowOf(s), c = colOf(s);
      switch (p) {
        case pawn:
          final dir = white ? -1 : 1;
          final lastRow = white ? 0 : 7;
          void add(int to) {
            if (rowOf(to) == lastRow) {
              out.add(ChessMove(s, to, promo: queen));
            } else {
              out.add(ChessMove(s, to));
            }
          }

          final f = r + dir;
          if (!onBoard(f, c)) break;
          if (!capturesOnly && board[sq(f, c)] == 0) {
            add(sq(f, c));
            final startRow = white ? 6 : 1;
            if (r == startRow && board[sq(f + dir, c)] == 0) out.add(ChessMove(s, sq(f + dir, c)));
          }
          for (final dc in const [-1, 1]) {
            if (!onBoard(f, c + dc)) continue;
            final t = sq(f, c + dc);
            if (enemy(board[t]) || t == ep) add(t);
          }
        case knight:
          for (final (dr, dc) in _knightJumps) {
            if (!onBoard(r + dr, c + dc)) continue;
            final t = sq(r + dr, c + dc);
            if (board[t] == 0 ? !capturesOnly : enemy(board[t])) out.add(ChessMove(s, t));
          }
        case king:
          for (final (dr, dc) in _all) {
            if (!onBoard(r + dr, c + dc)) continue;
            final t = sq(r + dr, c + dc);
            if (board[t] == 0 ? !capturesOnly : enemy(board[t])) out.add(ChessMove(s, t));
          }
          if (!capturesOnly) _castles(s, out);
        default:
          final dirs = p == bishop ? _diag : (p == rook ? _straight : _all);
          for (final (dr, dc) in dirs) {
            var nr = r + dr, nc = c + dc;
            while (onBoard(nr, nc)) {
              final t = sq(nr, nc);
              if (board[t] == 0) {
                if (!capturesOnly) out.add(ChessMove(s, t));
              } else {
                if (enemy(board[t])) out.add(ChessMove(s, t));
                break;
              }
              nr += dr;
              nc += dc;
            }
          }
      }
    }
    return out;
  }

  void _castles(int s, List<ChessMove> out) {
    final white = whiteToMove;
    final row = white ? 7 : 0;
    if (s != sq(row, 4)) return;
    final kingSide = white ? 1 : 4, queenSide = white ? 2 : 8;
    final r = white ? rook : -rook;
    final enemyWhite = !white;
    if (attacked(s, enemyWhite)) return;
    if (castling & kingSide != 0 &&
        board[sq(row, 5)] == 0 &&
        board[sq(row, 6)] == 0 &&
        board[sq(row, 7)] == r &&
        !attacked(sq(row, 5), enemyWhite) &&
        !attacked(sq(row, 6), enemyWhite)) {
      out.add(ChessMove(s, sq(row, 6)));
    }
    if (castling & queenSide != 0 &&
        board[sq(row, 3)] == 0 &&
        board[sq(row, 2)] == 0 &&
        board[sq(row, 1)] == 0 &&
        board[sq(row, 0)] == r &&
        !attacked(sq(row, 3), enemyWhite) &&
        !attacked(sq(row, 2), enemyWhite)) {
      out.add(ChessMove(s, sq(row, 2)));
    }
  }

  /// Every legal move for the side to play.
  List<ChessMove> legalMoves() {
    final white = whiteToMove;
    final out = <ChessMove>[];
    for (final m in pseudoMoves()) {
      apply(m);
      final k = kingSquare(white);
      if (!attacked(k, !white)) out.add(m);
      undo();
    }
    return out;
  }

  /// Plays [m] without recording it for repetition. Returns the captured
  /// piece (0 if none). Use [undo] to take it back.
  int apply(ChessMove m) {
    final moved = board[m.from];
    final type = moved.abs();
    var captured = board[m.to];
    var capturedAt = m.to;
    if (type == pawn && m.to == ep && captured == 0) {
      capturedAt = sq(rowOf(m.from), colOf(m.to));
      captured = board[capturedAt];
      board[capturedAt] = 0;
    }
    _history.add(_Undo(m, moved, captured, capturedAt, castling, ep, halfmove));

    board[m.from] = 0;
    board[m.to] = m.promo != 0 ? m.promo * moved.sign : moved;

    if (type == king && (colOf(m.to) - colOf(m.from)).abs() == 2) {
      final row = rowOf(m.from);
      if (colOf(m.to) == 6) {
        board[sq(row, 5)] = board[sq(row, 7)];
        board[sq(row, 7)] = 0;
      } else {
        board[sq(row, 3)] = board[sq(row, 0)];
        board[sq(row, 0)] = 0;
      }
    }

    if (type == king) castling &= moved > 0 ? ~3 : ~12;
    for (final s in [m.from, m.to]) {
      if (s == sq(7, 7)) castling &= ~1;
      if (s == sq(7, 0)) castling &= ~2;
      if (s == sq(0, 7)) castling &= ~4;
      if (s == sq(0, 0)) castling &= ~8;
    }

    ep = type == pawn && (rowOf(m.to) - rowOf(m.from)).abs() == 2 ? (m.from + m.to) ~/ 2 : -1;
    halfmove = type == pawn || captured != 0 ? 0 : halfmove + 1;
    whiteToMove = !whiteToMove;
    return captured;
  }

  void undo() {
    final u = _history.removeLast();
    final m = u.move;
    whiteToMove = !whiteToMove;
    board[m.from] = u.moved;
    board[m.to] = 0;
    board[u.capturedAt] = u.captured;
    if (u.moved.abs() == king && (colOf(m.to) - colOf(m.from)).abs() == 2) {
      final row = rowOf(m.from);
      if (colOf(m.to) == 6) {
        board[sq(row, 7)] = board[sq(row, 5)];
        board[sq(row, 5)] = 0;
      } else {
        board[sq(row, 0)] = board[sq(row, 3)];
        board[sq(row, 3)] = 0;
      }
    }
    castling = u.castling;
    ep = u.ep;
    halfmove = u.halfmove;
  }

  /// Plays a real game move and records the position for repetition.
  int play(ChessMove m) {
    final captured = apply(m);
    _seen.update(_key, (n) => n + 1, ifAbsent: () => 1);
    return captured;
  }

  bool get _insufficientMaterial {
    final rest = [for (final p in board) if (p != 0 && p.abs() != king) p.abs()];
    if (rest.isEmpty) return true;
    return rest.length == 1 && (rest.first == knight || rest.first == bishop);
  }

  ChessResult get result {
    if (legalMoves().isEmpty) {
      if (!inCheck) return ChessResult.stalemate;
      return whiteToMove ? ChessResult.blackWins : ChessResult.whiteWins;
    }
    if (halfmove >= 100) return ChessResult.drawFifty;
    if (_insufficientMaterial) return ChessResult.drawMaterial;
    if ((_seen[_key] ?? 0) >= 3) return ChessResult.drawRepetition;
    return ChessResult.none;
  }
}

/// Alpha-beta search opponent. Plays black.
class ChessAi {
  ChessAi({this.depth = 2, Random? rng}) : _rng = rng ?? Random();

  final int depth;
  final Random _rng;

  static const int mate = 100000;
  static const List<int> _value = [0, 100, 320, 330, 500, 900, 0];

  /// Small bonus for central squares, indexed by distance from the centre.
  static int _centre(int s) {
    final r = rowOf(s), c = colOf(s);
    final d = (2 * r - 7).abs() + (2 * c - 7).abs(); // 2 (centre) .. 14 (corner)
    return 14 - d;
  }

  ChessMove choose(Chess game) {
    final moves = game.legalMoves()..shuffle(_rng);
    _order(game, moves);
    var best = moves.first;
    var alpha = -mate * 2;
    for (final m in moves) {
      game.apply(m);
      final s = -_search(game, depth - 1, -mate * 2, -alpha, 1);
      game.undo();
      if (s > alpha) {
        alpha = s;
        best = m;
      }
    }
    return best;
  }

  void _order(Chess g, List<ChessMove> moves) {
    int key(ChessMove m) {
      final victim = g.board[m.to].abs();
      if (victim == 0) return m.promo != 0 ? 800 : 0;
      return _value[victim] * 10 - _value[g.board[m.from].abs()] ~/ 10;
    }

    moves.sort((a, b) => key(b).compareTo(key(a)));
  }

  int _search(Chess g, int depth, int alpha, int beta, int ply) {
    if (depth <= 0) return _quiesce(g, alpha, beta, 0);
    final moves = g.pseudoMoves();
    _order(g, moves);
    final white = g.whiteToMove;
    var any = false;
    for (final m in moves) {
      g.apply(m);
      if (g.attacked(g.kingSquare(white), !white)) {
        g.undo();
        continue;
      }
      any = true;
      final s = -_search(g, depth - 1, -beta, -alpha, ply + 1);
      g.undo();
      if (s > alpha) alpha = s;
      if (alpha >= beta) return alpha;
    }
    if (!any) return g.inCheck ? -mate + ply : 0;
    return alpha;
  }

  int _quiesce(Chess g, int alpha, int beta, int qdepth) {
    final stand = evaluate(g);
    if (stand >= beta) return stand;
    if (stand > alpha) alpha = stand;
    if (qdepth >= 4) return alpha;
    final moves = g.pseudoMoves(capturesOnly: true);
    _order(g, moves);
    final white = g.whiteToMove;
    for (final m in moves) {
      g.apply(m);
      if (g.attacked(g.kingSquare(white), !white)) {
        g.undo();
        continue;
      }
      final s = -_quiesce(g, -beta, -alpha, qdepth + 1);
      g.undo();
      if (s >= beta) return s;
      if (s > alpha) alpha = s;
    }
    return alpha;
  }

  /// Score from the point of view of the side to move.
  static int evaluate(Chess g) {
    var score = 0;
    for (var s = 0; s < 64; s++) {
      final p = g.board[s];
      if (p == 0) continue;
      final type = p.abs();
      var v = _value[type];
      switch (type) {
        case pawn:
          final advance = p > 0 ? 6 - rowOf(s) : rowOf(s) - 1;
          v += advance * 8 + (colOf(s) >= 2 && colOf(s) <= 5 ? 6 : 0);
        case knight || bishop:
          v += _centre(s) * 3;
        case queen:
          v += _centre(s);
        case king:
          // Stay home behind the pawns early on.
          final home = p > 0 ? 7 : 0;
          v += rowOf(s) == home ? 10 : -10;
      }
      score += p > 0 ? v : -v;
    }
    return g.whiteToMove ? score : -score;
  }
}
