import 'dart:math';

import '../../shared/common_words.dart';
import '../../shared/target_typer.dart';

enum ZombieKind { walker, runner, brute }

/// One zombie shuffling toward the fence.
class Zombie with Typeable {
  Zombie(this.word, this.kind, this.x, this.speed);

  @override
  final String word;
  final ZombieKind kind;

  /// Across the street, -1 (left) to 1 (right).
  final double x;

  /// How far it has walked: 0 at the top, 1 at your fence.
  double progress = 0;

  /// Fraction of the street per second.
  final double speed;
}

/// The rules of Zombie Typer, with no drawing code.
///
/// Zombies come in waves, each carrying a word. Type a zombie's word to stop
/// it. Each one that reaches your fence costs a heart; lose all three and
/// it's over.
class ZombieTyper {
  ZombieTyper({Random? rng}) : _rng = rng ?? Random() {
    _startWave();
  }

  static const int startHearts = 3;
  static const double breakTime = 2.5;

  final Random _rng;
  final List<Zombie> zombies = [];
  late final TargetTyper<Zombie> typer = TargetTyper(urgency: (z) => z.progress);

  int wave = 0;
  int hearts = startHearts;
  int stopped = 0;
  int toSpawn = 0;
  double _spawnTimer = 0;

  /// Counts down between waves; zero while a wave is on.
  double breakLeft = 0;

  bool get over => hearts <= 0;

  int get waveSize => 4 + 2 * wave;
  double get spawnGap => max(0.9, 2.6 - 0.15 * wave);
  double get baseSpeed => 1 / (14 - min(8.0, wave * 0.7));

  /// Word lengths for this wave's walkers.
  (int, int) get lengths => switch (wave) {
    1 => (3, 4),
    2 || 3 => (3, 5),
    <= 6 => (4, 6),
    _ => (4, 8),
  };

  void _startWave() {
    wave++;
    toSpawn = waveSize;
    _spawnTimer = 0.5;
    breakLeft = breakTime;
  }

  List<String> _pool(int lo, int hi) => commonWords.where((w) => w.length >= lo && w.length <= hi).toList();

  Zombie spawn() {
    final roll = _rng.nextDouble();
    final kind = wave >= 4 && roll < 0.15
        ? ZombieKind.brute
        : (wave >= 3 && roll < 0.35 ? ZombieKind.runner : ZombieKind.walker);
    final (lo, hi) = switch (kind) {
      ZombieKind.runner => (3, 4),
      ZombieKind.brute => (7, 10),
      ZombieKind.walker => lengths,
    };
    final word = TargetTyper.pickWord(_pool(lo, hi), zombies, _rng.nextInt);
    final speed = baseSpeed * switch (kind) { ZombieKind.runner => 1.7, ZombieKind.brute => 0.6, ZombieKind.walker => 0.85 + _rng.nextDouble() * 0.3 };
    // Keep new zombies away from the last one's lane.
    var x = _rng.nextDouble() * 1.6 - 0.8;
    if (zombies.isNotEmpty && (zombies.last.x - x).abs() < 0.4) x = x > 0 ? x - 0.8 : x + 0.8;
    final z = Zombie(word, kind, x, speed);
    zombies.add(z);
    return z;
  }

  /// Types a letter. Stopped zombies are removed.
  (TypeHit, Zombie?) type(String letter) {
    if (over || breakLeft > 0) return (TypeHit.miss, null);
    final (hit, z) = typer.type(zombies, letter);
    if (hit == TypeHit.done) {
      zombies.remove(z);
      stopped++;
    }
    return (hit, z);
  }

  /// Points for stopping [z].
  static int pointsFor(Zombie z) => 10 * z.word.length + switch (z.kind) { ZombieKind.runner => 20, ZombieKind.brute => 50, ZombieKind.walker => 0 };

  int get waveBonus => 100 * wave;

  /// Moves time on. Returns the zombies that reached the fence, and whether
  /// the wave was just cleared.
  (List<Zombie>, bool) update(double dt) {
    if (over) return (const [], false);
    if (breakLeft > 0) {
      breakLeft = max(0, breakLeft - dt);
      return (const [], false);
    }
    if (toSpawn > 0) {
      _spawnTimer -= dt;
      if (_spawnTimer <= 0) {
        spawn();
        toSpawn--;
        _spawnTimer = spawnGap * (0.7 + _rng.nextDouble() * 0.6);
      }
    }
    final reached = <Zombie>[];
    for (final z in zombies) {
      z.progress += z.speed * dt;
      if (z.progress >= 1) reached.add(z);
    }
    for (final z in reached) {
      zombies.remove(z);
      typer.forget(z);
      hearts--;
    }
    if (!over && toSpawn == 0 && zombies.isEmpty) {
      _startWave();
      return (reached, true);
    }
    return (reached, false);
  }
}
