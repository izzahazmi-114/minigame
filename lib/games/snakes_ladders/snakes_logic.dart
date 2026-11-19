import 'dart:math';

/// The rules of Snakes and Ladders, with no drawing code.
///
/// Squares run 1–100, snaking from the bottom-left. Players start off the
/// board at 0. Landing at the foot of a ladder climbs it; landing on a
/// snake's head slides down. You need the exact roll to land on 100: any
/// extra bounces back.
class SnakesLadders {
  SnakesLadders({this.players = 3, Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  final int players;
  final Random _rng;

  static const Map<int, int> ladders = {4: 25, 13: 46, 33: 49, 42: 63, 50: 69, 62: 81, 74: 92};
  static const Map<int, int> snakes = {27: 5, 40: 3, 43: 18, 54: 31, 66: 45, 76: 58, 89: 53, 95: 77, 99: 41};

  late final List<int> positions = List.filled(players, 0);
  int current = 0;
  int rolls = 0;

  void reset() {
    positions.fillRange(0, players, 0);
    current = 0;
    rolls = 0;
  }

  /// Rolls and moves the current player. The turn then passes on.
  SnakesTurn takeTurn([int? forced]) {
    final r = forced ?? _rng.nextInt(6) + 1;
    final player = current;
    if (player == 0) rolls++;
    final from = positions[player];
    var landed = from + r;
    if (landed > 100) landed = 200 - landed;
    var end = landed;
    end = ladders[landed] ?? snakes[landed] ?? landed;
    positions[player] = end;
    if (end != 100) current = (current + 1) % players;
    return SnakesTurn(player, r, from, landed, end);
  }

  int? get winner {
    final i = positions.indexOf(100);
    return i < 0 ? null : i;
  }

  /// Centre of square [n] (1–100) in board cells, (column, row) from the
  /// top-left.
  static (int, int) cellOf(int n) {
    final i = n - 1;
    final rowFromBottom = i ~/ 10;
    var col = i % 10;
    if (rowFromBottom.isOdd) col = 9 - col;
    return (col, 9 - rowFromBottom);
  }
}

class SnakesTurn {
  const SnakesTurn(this.player, this.roll, this.from, this.landed, this.end);

  final int player;
  final int roll;
  final int from;

  /// The square the die count reached, before any snake or ladder.
  final int landed;
  final int end;

  bool get climbed => end > landed;
  bool get slid => end < landed;
}
