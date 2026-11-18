import 'dart:collection';
import 'dart:math';

typedef Pos = ({int x, int y});

enum Dir {
  up(0, -1),
  down(0, 1),
  left(-1, 0),
  right(1, 0);

  const Dir(this.dx, this.dy);

  final int dx;
  final int dy;
}

Pos step(Pos p, Dir d) => (x: p.x + d.dx, y: p.y + d.dy);

int distance(Pos a, Pos b) => (a.x - b.x).abs() + (a.y - b.y).abs();

/// Spikes rise for one turn out of every [DungeonState.spikePeriod].
class Spike {
  Spike(this.pos, this.phase);

  final Pos pos;
  final int phase;
}

class Slime {
  Slime(this.pos);

  Pos pos;
}

class MoveResult {
  bool moved = false;
  bool coin = false;
  bool descended = false;
  int damage = 0;
  final List<Slime> popped = [];
  bool get died => _died;
  bool _died = false;
}

/// The rules of Dungeon Dash, with no drawing code. Everything happens in
/// turns: the hero moves one square, then spikes and slimes take their turn.
class DungeonState {
  DungeonState({Random? rng}) : _rng = rng ?? Random() {
    newRun();
  }

  static const int width = 7;
  static const int height = 9;
  static const int maxHearts = 3;
  static const int spikePeriod = 3;

  final Random _rng;

  int floor = 1;
  int hearts = maxHearts;
  int coinsCollected = 0;
  int turn = 0;

  late List<List<bool>> walls;
  late Pos player;
  late Pos exit;
  final Set<Pos> coins = {};
  final List<Spike> spikes = [];
  final List<Slime> slimes = [];

  void newRun() {
    floor = 1;
    hearts = maxHearts;
    coinsCollected = 0;
    generateFloor();
  }

  bool inBounds(Pos p) => p.x >= 0 && p.y >= 0 && p.x < width && p.y < height;

  bool isWall(Pos p) => walls[p.y][p.x];

  bool isOpen(Pos p) => inBounds(p) && !isWall(p);

  bool spikeUp(Spike s, [int? atTurn]) => ((atTurn ?? turn) + s.phase) % spikePeriod == 0;

  /// True when the spike will rise after the next move.
  bool spikeRising(Spike s) => !spikeUp(s) && spikeUp(s, turn + 1);

  Spike? spikeAt(Pos p) {
    for (final s in spikes) {
      if (s.pos == p) return s;
    }
    return null;
  }

  Slime? slimeAt(Pos p) {
    for (final s in slimes) {
      if (s.pos == p) return s;
    }
    return null;
  }

  /// Builds a new random floor. Deeper floors have more walls, spikes and
  /// slimes. There is always a path from the start to the stairs.
  void generateFloor() {
    turn = 0;
    while (true) {
      final wallChance = 0.13 + min(floor * 0.01, 0.07);
      walls = List.generate(height, (_) => List.generate(width, (_) => _rng.nextDouble() < wallChance));
      player = (x: width ~/ 2, y: height - 1);
      exit = (x: _rng.nextInt(width), y: 0);
      walls[player.y][player.x] = false;
      walls[exit.y][exit.x] = false;

      final reachable = _reachableFrom(player);
      if (!reachable.contains(exit)) continue;

      final free = reachable.where((p) => p != player && p != exit).toList()..shuffle(_rng);
      if (free.length < 20) continue;

      coins.clear();
      spikes.clear();
      slimes.clear();

      final spikeCount = min(2 + floor, 10);
      final coinCount = 3 + _rng.nextInt(3);
      final slimeCount = min((floor + 1) ~/ 2, 5);

      for (final p in free.take(spikeCount)) {
        spikes.add(Spike(p, _rng.nextInt(spikePeriod)));
      }
      final rest = free.skip(spikeCount).toList();
      coins.addAll(rest.take(coinCount));
      // Slimes start in the top half, away from the hero.
      final slimeSpots = rest.skip(coinCount).where((p) => p.y <= height - 4).take(slimeCount);
      slimes.addAll(slimeSpots.map(Slime.new));
      return;
    }
  }

  Set<Pos> _reachableFrom(Pos start) {
    final seen = <Pos>{start};
    final queue = Queue<Pos>()..add(start);
    while (queue.isNotEmpty) {
      final p = queue.removeFirst();
      for (final d in Dir.values) {
        final n = step(p, d);
        if (isOpen(n) && seen.add(n)) queue.add(n);
      }
    }
    return seen;
  }

  MoveResult move(Dir dir) {
    final result = MoveResult();
    if (hearts <= 0) return result;
    final target = step(player, dir);
    if (!isOpen(target)) return result;

    result.moved = true;
    player = target;

    if (coins.remove(target)) {
      result.coin = true;
      coinsCollected++;
    }

    if (target == exit) {
      floor++;
      result.descended = true;
      generateFloor();
      return result;
    }

    // Walking into a slime squashes it, but it still hurts.
    final bumped = slimeAt(player);
    if (bumped != null) _hit(result, bumped);

    turn++;

    // Slimes move every other turn, so the hero is faster.
    if (turn.isEven) {
      for (final slime in [...slimes]) {
        slime.pos = _slimeStep(slime);
        if (slime.pos == player) _hit(result, slime);
      }
    }

    final spike = spikeAt(player);
    if (spike != null && spikeUp(spike)) result.damage++;

    hearts = max(0, hearts - result.damage);
    result._died = hearts <= 0;
    return result;
  }

  void _hit(MoveResult result, Slime slime) {
    result.damage++;
    result.popped.add(slime);
    slimes.remove(slime);
  }

  /// Slimes chase the hero when close, otherwise they wander.
  Pos _slimeStep(Slime slime) {
    final options = Dir.values
        .map((d) => step(slime.pos, d))
        .where((p) => isOpen(p) && p != exit && slimeAt(p) == null)
        .toList();
    if (options.isEmpty) return slime.pos;

    if (distance(slime.pos, player) <= 5) {
      final best = options.map((p) => distance(p, player)).reduce(min);
      final closer = options.where((p) => distance(p, player) == best).toList();
      return closer[_rng.nextInt(closer.length)];
    }
    return options[_rng.nextInt(options.length)];
  }
}
