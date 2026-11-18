import 'dart:math';

/// Who is moving.
enum Side { player, computer }

enum SowKind { pickup, drop, capture, sweep }

/// One step of a move, in order, so the screen can replay it seed by seed.
class SowEvent {
  const SowEvent(this.kind, this.pit, {this.count = 1, this.from});

  final SowKind kind;

  /// The hole the hand is over (for a capture or sweep: the store).
  final int pit;
  final int count;

  /// For a capture or sweep: the hole the seeds came from.
  final int? from;
}

/// The rules of Congkak, with no drawing code.
///
/// Holes are numbered round the board in sowing order:
///  * 0–6: the player's row, left to right along the bottom
///  * 7: the player's store (rumah), on the right
///  * 8–14: the computer's row, right to left along the top
///  * 15: the computer's store, on the left
///
/// A move lifts every seed from one of your holes and drops them one by one
/// into the following holes, skipping the other player's store. Where the
/// last seed lands decides what happens next:
///  * your own store: you move again;
///  * a hole that already had seeds: lift them all and keep sowing;
///  * an empty hole on your side: capture it plus the seeds opposite;
///  * an empty hole on the other side: your turn ends.
class Congkak {
  Congkak({this.seedsPerHole = 7}) {
    reset();
  }

  static const int holes = 7;
  static const int playerStore = 7;
  static const int computerStore = 15;
  static const int pitCount = 16;

  /// Safety limit on lift-and-keep-sowing chains within one move.
  static const int maxRelays = 40;

  final int seedsPerHole;
  final List<int> pits = List.filled(pitCount, 0);
  Side turn = Side.player;
  bool over = false;

  void reset() {
    for (var i = 0; i < pitCount; i++) {
      pits[i] = isStore(i) ? 0 : seedsPerHole;
    }
    turn = Side.player;
    over = false;
  }

  Congkak copy() => Congkak(seedsPerHole: seedsPerHole)
    ..pits.setAll(0, pits)
    ..turn = turn
    ..over = over;

  static bool isStore(int i) => i == playerStore || i == computerStore;
  static int storeOf(Side s) => s == Side.player ? playerStore : computerStore;
  static Side? sideOf(int i) => i < 7 ? Side.player : (i > 7 && i < 15 ? Side.computer : null);
  static int opposite(int i) => 14 - i;
  static List<int> holesOf(Side s) => s == Side.player ? [0, 1, 2, 3, 4, 5, 6] : [8, 9, 10, 11, 12, 13, 14];
  static Side other(Side s) => s == Side.player ? Side.computer : Side.player;

  int store(Side s) => pits[storeOf(s)];
  int get totalSeeds => pits.fold(0, (a, b) => a + b);

  List<int> legalMoves() => over ? [] : holesOf(turn).where((i) => pits[i] > 0).toList();

  int _next(int i, Side mover) {
    var n = (i + 1) % pitCount;
    if (n == storeOf(other(mover))) n = (n + 1) % pitCount;
    return n;
  }

  /// Plays the hole [pit] for whoever's turn it is. Returns every step taken.
  List<SowEvent> move(int pit) {
    if (over || sideOf(pit) != turn || pits[pit] == 0) {
      throw ArgumentError('Illegal move $pit');
    }
    final mover = turn;
    final events = <SowEvent>[];
    var hand = pits[pit];
    pits[pit] = 0;
    events.add(SowEvent(SowKind.pickup, pit, count: hand));
    var i = pit;
    var relays = 0;

    while (true) {
      while (hand > 0) {
        i = _next(i, mover);
        pits[i]++;
        hand--;
        events.add(SowEvent(SowKind.drop, i));
      }
      if (i == storeOf(mover)) break; // Extra turn: turn stays the same.
      if (pits[i] > 1 && relays < maxRelays) {
        relays++;
        hand = pits[i];
        pits[i] = 0;
        events.add(SowEvent(SowKind.pickup, i, count: hand));
        continue;
      }
      if (sideOf(i) == mover && pits[i] == 1 && pits[opposite(i)] > 0) {
        final taken = pits[opposite(i)];
        events
          ..add(SowEvent(SowKind.capture, storeOf(mover), count: taken, from: opposite(i)))
          ..add(SowEvent(SowKind.capture, storeOf(mover), from: i));
        pits[opposite(i)] = 0;
        pits[i] = 0;
        pits[storeOf(mover)] += taken + 1;
      }
      turn = other(mover);
      break;
    }
    _checkEnd(events);
    return events;
  }

  /// The game ends when whoever must move has no seeds; the other player then
  /// keeps everything left on their own side.
  void _checkEnd(List<SowEvent> events) {
    if (holesOf(turn).any((i) => pits[i] > 0)) return;
    final keeper = other(turn);
    for (final i in holesOf(keeper)) {
      if (pits[i] > 0) {
        events.add(SowEvent(SowKind.sweep, storeOf(keeper), count: pits[i], from: i));
        pits[storeOf(keeper)] += pits[i];
        pits[i] = 0;
      }
    }
    over = true;
  }

  /// The winner, or null for a draw or a game still going.
  Side? get winner {
    if (!over || store(Side.player) == store(Side.computer)) return null;
    return store(Side.player) > store(Side.computer) ? Side.player : Side.computer;
  }
}

/// A simple look-ahead opponent. [depth] counts moves, and an extra turn
/// counts as a move by the same side.
class CongkakAi {
  CongkakAi({this.depth = 3, Random? rng}) : _rng = rng ?? Random();

  final int depth;
  final Random _rng;

  int choose(Congkak game) {
    final me = game.turn;
    final moves = game.legalMoves()..shuffle(_rng);
    var best = moves.first;
    var bestScore = -1 << 30;
    for (final m in moves) {
      final g = game.copy()..move(m);
      final s = _search(g, depth - 1, me);
      if (s > bestScore) {
        bestScore = s;
        best = m;
      }
    }
    return best;
  }

  int _search(Congkak g, int depth, Side me) {
    if (g.over || depth <= 0) return g.store(me) - g.store(Congkak.other(me));
    final maximize = g.turn == me;
    var best = maximize ? -1 << 30 : 1 << 30;
    for (final m in g.legalMoves()) {
      final s = _search(g.copy()..move(m), depth - 1, me);
      best = maximize ? max(best, s) : min(best, s);
    }
    return best;
  }
}
