import 'dart:math';

/// A cell on the 15 × 15 board, as (column, row) from the top-left.
typedef Cell = (int, int);

/// The shared loop of 52 squares, clockwise, starting at the left arm.
final List<Cell> ludoTrack = _buildTrack();

List<Cell> _buildTrack() {
  final t = <Cell>[];
  for (var x = 0; x <= 5; x++) {
    t.add((x, 6));
  }
  for (var y = 5; y >= 0; y--) {
    t.add((6, y));
  }
  t.add((7, 0));
  for (var y = 0; y <= 5; y++) {
    t.add((8, y));
  }
  for (var x = 9; x <= 14; x++) {
    t.add((x, 6));
  }
  t.add((14, 7));
  for (var x = 14; x >= 9; x--) {
    t.add((x, 8));
  }
  for (var y = 9; y <= 14; y++) {
    t.add((8, y));
  }
  t.add((7, 14));
  for (var y = 14; y >= 9; y--) {
    t.add((6, y));
  }
  for (var x = 5; x >= 0; x--) {
    t.add((x, 8));
  }
  t.add((0, 7));
  return t;
}

/// The rules of Ludo for four colours, with no drawing code.
///
/// Colour 0 (bottom) is the player; 1 (left), 2 (top) and 3 (right) are the
/// computer, playing clockwise.
///
/// Each token has a progress value: -1 in its yard, 0–50 on the shared loop
/// (counted from its colour's start square), 51–55 up its home column, and
/// 56 when it reaches home.
///  * A 6 is needed to leave the yard.
///  * Landing on a rival's token (off a safe square) sends it to its yard.
///  * A 6, a capture or reaching home earns another roll; three 6s in a row
///    lose the turn.
///  * Home needs an exact roll. First to bring all four tokens home wins.
class Ludo {
  Ludo({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  final Random _rng;

  static const int players = 4;
  static const int home = 56;
  static const List<int> startIndex = [40, 1, 14, 27];

  /// Start squares and star squares, where tokens can't be captured.
  static const Set<int> safeSquares = {1, 9, 14, 22, 27, 35, 40, 48};

  final List<List<int>> tokens = List.generate(players, (_) => List.filled(4, -1));
  int current = 0;

  /// The last roll, or null while waiting for one.
  int? roll;
  int sixes = 0;

  void reset() {
    for (final t in tokens) {
      t.fillRange(0, 4, -1);
    }
    current = 0;
    roll = null;
    sixes = 0;
  }

  /// The loop index (0–51) of a progress value on the shared track, or null
  /// if it is in the yard, home column or home.
  static int? trackIndex(int colour, int progress) {
    if (progress < 0 || progress > 50) return null;
    return (startIndex[colour] + progress) % 52;
  }

  /// The centre of a token's spot, in board cells from the top-left
  /// (so cell (3, 4) has its centre at (3.5, 4.5)).
  static (double, double) spotOf(int colour, int progress, int token) {
    (double, double) mid(Cell c) => (c.$1 + 0.5, c.$2 + 0.5);
    final t = trackIndex(colour, progress);
    if (t != null) return mid(ludoTrack[t]);
    if (progress >= 51 && progress <= 55) {
      final step = progress - 50; // 1..5
      return mid(switch (colour) {
        0 => (7, 14 - step),
        1 => (step, 7),
        2 => (7, step),
        _ => (14 - step, 7),
      });
    }
    if (progress == home) {
      return switch (colour) { 0 => (7.5, 8.2), 1 => (6.8, 7.5), 2 => (7.5, 6.8), _ => (8.2, 7.5) };
    }
    // The yard: four spots around the middle of each 6 × 6 corner.
    final (cx, cy) = yardCentre(colour);
    return (cx + (token % 2 == 0 ? -1.1 : 1.1), cy + (token < 2 ? -1.1 : 1.1));
  }

  static (double, double) yardCentre(int colour) => switch (colour) { 0 => (3, 12), 1 => (3, 3), 2 => (12, 3), _ => (12, 12) };

  /// Rolls the die for the current player.
  int rollDie([int? forced]) {
    final r = forced ?? _rng.nextInt(6) + 1;
    roll = r;
    if (r == 6) {
      sixes++;
    } else {
      sixes = 0;
    }
    return r;
  }

  /// Tokens the current player may move with the current roll.
  List<int> get movable {
    final r = roll;
    if (r == null || sixes >= 3) return const [];
    final mine = tokens[current];
    return [
      for (var i = 0; i < 4; i++)
        if ((mine[i] < 0 && r == 6) || (mine[i] >= 0 && mine[i] + r <= home)) i,
    ];
  }

  /// Where [token] would land with the current roll.
  int target(int token) {
    final p = tokens[current][token];
    return p < 0 ? 0 : p + roll!;
  }

  /// Moves [token] for the current player. Returns what happened.
  LudoMove move(int token) {
    if (!movable.contains(token)) throw ArgumentError('Token $token cannot move');
    final from = tokens[current][token];
    final to = target(token);
    tokens[current][token] = to;

    final captured = <(int, int)>[];
    final t = trackIndex(current, to);
    if (t != null && !safeSquares.contains(t)) {
      for (var c = 0; c < players; c++) {
        if (c == current) continue;
        for (var i = 0; i < 4; i++) {
          if (trackIndex(c, tokens[c][i]) == t) {
            tokens[c][i] = -1;
            captured.add((c, i));
          }
        }
      }
    }
    final reachedHome = to == home;
    final again = (roll == 6 || captured.isNotEmpty || reachedHome) && !hasWon(current);
    final result = LudoMove(current, token, from, to, captured, again);
    _endTurn(again);
    return result;
  }

  /// Ends the turn when the current player can't move.
  void pass() => _endTurn(false);

  void _endTurn(bool again) {
    roll = null;
    if (again && sixes < 3) return;
    sixes = 0;
    current = (current + 1) % players;
  }

  bool hasWon(int colour) => tokens[colour].every((p) => p == home);

  int? get winner {
    for (var c = 0; c < players; c++) {
      if (hasWon(c)) return c;
    }
    return null;
  }

  int homeCount(int colour) => tokens[colour].where((p) => p == home).length;
}

class LudoMove {
  const LudoMove(this.colour, this.token, this.from, this.to, this.captured, this.again);

  final int colour;
  final int token;
  final int from;
  final int to;
  final List<(int, int)> captured;
  final bool again;
}

/// Picks a token for a computer player: capture, then reach home, then
/// leave the yard, then get to safety, otherwise push the leading token.
int ludoAiChoose(Ludo g) {
  final options = g.movable;
  var best = options.first;
  var bestScore = -1 << 30;
  for (final i in options) {
    final from = g.tokens[g.current][i];
    final to = g.target(i);
    var s = to; // Prefer progress.
    final t = Ludo.trackIndex(g.current, to);
    if (t != null) {
      for (var c = 0; c < Ludo.players; c++) {
        if (c == g.current) continue;
        if (g.tokens[c].any((p) => Ludo.trackIndex(c, p) == t) && !Ludo.safeSquares.contains(t)) s += 200;
      }
      if (Ludo.safeSquares.contains(t)) s += 30;
    }
    if (to == Ludo.home) s += 150;
    if (from < 0) s += 120;
    if (to > 50 && from <= 50) s += 60; // Into the home column, out of danger.
    if (s > bestScore) {
      bestScore = s;
      best = i;
    }
  }
  return best;
}
