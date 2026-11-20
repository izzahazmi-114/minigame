import 'dart:math';
import 'dart:ui' show Offset;

// The rules of Kampung Defence, with no drawing code.
//
// Animals march along a path toward the durian orchard. Build towers on the
// grass beside the path to stop them. Distances are in tiles.

enum TowerKind { lastik, sumpit, meriam }

class TowerSpec {
  const TowerSpec(this.name, this.cost, this.range, this.rate, this.damage, {this.slow = 0, this.splash = 0, this.hitsAir = true, this.color = 0xFFFFFFFF});
  final String name;
  final int cost;
  final double range;

  /// Shots per second.
  final double rate;
  final double damage;

  /// Slows the target to this fraction of its speed (0 = no slow).
  final double slow;

  /// Radius of the blast, in tiles (0 = single target).
  final double splash;
  final bool hitsAir;
  final int color;

  static const Map<TowerKind, TowerSpec> of = {
    TowerKind.lastik: TowerSpec('Lastik', 50, 2.4, 1.7, 9, color: 0xFFFFB74D),
    TowerKind.sumpit: TowerSpec('Sumpit', 70, 3.1, 0.9, 5, slow: 0.45, color: 0xFF81C784),
    TowerKind.meriam: TowerSpec('Meriam Buluh', 110, 2.6, 0.55, 24, splash: 0.95, hitsAir: false, color: 0xFFE57373),
  };
}

class Tower {
  Tower(this.kind, this.x, this.y);
  final TowerKind kind;
  final int x, y;
  int level = 1;
  double cooldown = 0;
  int spent = 0;

  TowerSpec get spec => TowerSpec.of[kind]!;
  Offset get pos => Offset(x + 0.5, y + 0.5);
  double get range => spec.range * (1 + 0.12 * (level - 1));
  double get damage => spec.damage * (1 + 0.6 * (level - 1));
  double get rate => spec.rate * (1 + 0.15 * (level - 1));
  int get upgradeCost => (spec.cost * 0.8 * level).round();
  int get sellValue => (spent * 0.6).round();
  static const int maxLevel = 3;
}

enum EnemyKind { monyet, babi, gagak, harimau }

class EnemySpec {
  const EnemySpec(this.name, this.hp, this.speed, this.reward, {this.flying = false, this.size = 0.3});
  final String name;
  final double hp;

  /// Tiles per second.
  final double speed;
  final int reward;
  final bool flying;
  final double size;

  static const Map<EnemyKind, EnemySpec> of = {
    EnemyKind.monyet: EnemySpec('Monyet', 30, 1.5, 4),
    EnemyKind.babi: EnemySpec('Babi Hutan', 95, 0.85, 8, size: 0.38),
    EnemyKind.gagak: EnemySpec('Gagak', 22, 2.1, 5, flying: true, size: 0.26),
    EnemyKind.harimau: EnemySpec('Harimau', 650, 0.62, 50, size: 0.46),
  };
}

class Enemy {
  Enemy(this.kind, this.maxHp) : hp = maxHp;
  final EnemyKind kind;
  final double maxHp;
  double hp;

  /// Distance travelled along the path, in tiles.
  double travelled = 0;
  double slowTime = 0;
  double slowFactor = 1;
  bool dead = false;
  bool escaped = false;

  EnemySpec get spec => EnemySpec.of[kind]!;
}

class Shot {
  Shot(this.from, this.target, this.tower);
  Offset from;
  final Enemy target;
  final Tower tower;

  /// Where the target was last seen, so a shot still lands if it dies.
  Offset aim = Offset.zero;
  bool done = false;
}

class TdMap {
  const TdMap(this.cols, this.rows, this.path);
  final int cols, rows;

  /// Path corners in tile coordinates (cell centres), from entry to exit.
  final List<(int, int)> path;
}

const TdMap kampungMap = TdMap(8, 11, [(-1, 1), (5, 1), (5, 4), (1, 4), (1, 7), (6, 7), (6, 9), (2, 9), (2, 11)]);

class TdGame {
  TdGame({this.map = kampungMap, Random? rng}) : _rng = rng ?? Random() {
    _buildPath();
    reset();
  }

  static const int startCoins = 130;
  static const int startLives = 20;
  static const int totalWaves = 15;
  static const double shotSpeed = 9;

  final TdMap map;
  final Random _rng;
  late final List<Offset> _points;
  late final List<double> _segStart;
  late final double pathLength;
  late final Set<(int, int)> pathTiles;

  final List<Tower> towers = [];
  final List<Enemy> enemies = [];
  final List<Shot> shots = [];

  /// Splashes and hits this step, for effects: where, and how big.
  final List<(Offset, double)> blasts = [];
  int coins = startCoins;
  int lives = startLives;
  int wave = 0;
  int kills = 0;
  bool waveRunning = false;
  final List<(double, EnemyKind)> _spawnQueue = [];
  double _waveTime = 0;

  void reset() {
    towers.clear();
    enemies.clear();
    shots.clear();
    coins = startCoins;
    lives = startLives;
    wave = 0;
    kills = 0;
    waveRunning = false;
    _spawnQueue.clear();
  }

  void _buildPath() {
    _points = [for (final (x, y) in map.path) Offset(x + 0.5, y + 0.5)];
    _segStart = [0];
    var len = 0.0;
    for (var i = 1; i < _points.length; i++) {
      len += (_points[i] - _points[i - 1]).distance;
      _segStart.add(len);
    }
    pathLength = len;
    final tiles = <(int, int)>{};
    for (var i = 1; i < map.path.length; i++) {
      final (ax, ay) = map.path[i - 1];
      final (bx, by) = map.path[i];
      final dx = (bx - ax).sign, dy = (by - ay).sign;
      var x = ax, y = ay;
      tiles.add((x, y));
      while (x != bx || y != by) {
        x += dx;
        y += dy;
        tiles.add((x, y));
      }
    }
    pathTiles = tiles;
  }

  /// Position along the path after [d] tiles.
  Offset pointAt(double d) {
    if (d <= 0) return _points.first;
    for (var i = 1; i < _points.length; i++) {
      if (d <= _segStart[i]) {
        final t = (d - _segStart[i - 1]) / (_segStart[i] - _segStart[i - 1]);
        return Offset.lerp(_points[i - 1], _points[i], t)!;
      }
    }
    return _points.last;
  }

  Offset posOf(Enemy e) => pointAt(e.travelled);

  bool canBuild(int x, int y) =>
      x >= 0 && y >= 0 && x < map.cols && y < map.rows && !pathTiles.contains((x, y)) && towerAt(x, y) == null;

  Tower? towerAt(int x, int y) {
    for (final t in towers) {
      if (t.x == x && t.y == y) return t;
    }
    return null;
  }

  Tower? build(TowerKind k, int x, int y) {
    final spec = TowerSpec.of[k]!;
    if (!canBuild(x, y) || coins < spec.cost) return null;
    coins -= spec.cost;
    final t = Tower(k, x, y)..spent = spec.cost;
    towers.add(t);
    return t;
  }

  bool upgrade(Tower t) {
    if (t.level >= Tower.maxLevel || coins < t.upgradeCost) return false;
    coins -= t.upgradeCost;
    t.spent += t.upgradeCost;
    t.level++;
    return true;
  }

  void sell(Tower t) {
    coins += t.sellValue;
    towers.remove(t);
  }

  /// Who comes in wave [n] (1-based), and when (seconds after the start).
  static List<(double, EnemyKind)> waveFor(int n) {
    final list = <(double, EnemyKind)>[];
    var t = 0.0;
    void add(EnemyKind k, int count, double gap) {
      for (var i = 0; i < count; i++) {
        list.add((t, k));
        t += gap;
      }
    }

    add(EnemyKind.monyet, 5 + n, max(0.45, 0.9 - n * 0.03));
    if (n >= 3) add(EnemyKind.babi, n ~/ 2, 1.3);
    if (n >= 5) add(EnemyKind.gagak, 2 + n ~/ 2, 0.6);
    if (n >= 8) add(EnemyKind.monyet, n, 0.4);
    if (n == 10 || n == totalWaves) add(EnemyKind.harimau, n == totalWaves ? 2 : 1, 3);
    return list;
  }

  /// How much tougher everyone gets each wave.
  static double hpScale(int n) => 1 + 0.3 * (n - 1) + 0.02 * (n - 1) * (n - 1);

  bool get canStartWave => !waveRunning && wave < totalWaves && lives > 0;

  void startWave() {
    if (!canStartWave) return;
    wave++;
    waveRunning = true;
    _waveTime = 0;
    _spawnQueue
      ..clear()
      ..addAll(waveFor(wave));
  }

  bool get won => wave >= totalWaves && !waveRunning && lives > 0;
  bool get lost => lives <= 0;

  /// Coins for clearing wave [n].
  static int waveBonus(int n) => 15 + 3 * n;

  void step(double dt) {
    blasts.clear();
    if (!waveRunning) return;
    _waveTime += dt;
    while (_spawnQueue.isNotEmpty && _spawnQueue.first.$1 <= _waveTime) {
      final k = _spawnQueue.removeAt(0).$2;
      enemies.add(Enemy(k, EnemySpec.of[k]!.hp * hpScale(wave)));
    }

    for (final e in enemies) {
      if (e.slowTime > 0) {
        e.slowTime -= dt;
        if (e.slowTime <= 0) e.slowFactor = 1;
      }
      e.travelled += e.spec.speed * e.slowFactor * dt;
      if (e.travelled >= pathLength) {
        e.escaped = true;
        lives -= e.kind == EnemyKind.harimau ? 5 : 1;
      }
    }

    for (final t in towers) {
      t.cooldown -= dt;
      if (t.cooldown > 0) continue;
      final target = _target(t);
      if (target == null) continue;
      t.cooldown = 1 / t.rate;
      shots.add(Shot(t.pos, target, t)..aim = posOf(target));
    }

    for (final s in shots) {
      if (!s.target.dead && !s.target.escaped) s.aim = posOf(s.target);
      final d = s.aim - s.from;
      final move = shotSpeed * dt;
      if (d.distance <= move) {
        s.done = true;
        _hit(s);
      } else {
        s.from += d / d.distance * move;
      }
    }
    shots.removeWhere((s) => s.done);

    enemies.removeWhere((e) => e.dead || e.escaped);
    if (lives < 0) lives = 0;
    if (_spawnQueue.isEmpty && enemies.isEmpty) {
      waveRunning = false;
      shots.clear();
      if (lives > 0) coins += waveBonus(wave);
    }
  }

  /// The enemy furthest along the path within range.
  Enemy? _target(Tower t) {
    Enemy? best;
    for (final e in enemies) {
      if (e.dead || (e.spec.flying && !t.spec.hitsAir)) continue;
      if ((posOf(e) - t.pos).distance > t.range) continue;
      if (best == null || e.travelled > best.travelled) best = e;
    }
    return best;
  }

  void _hit(Shot s) {
    final spec = s.tower.spec;
    if (spec.splash > 0) {
      blasts.add((s.aim, spec.splash));
      for (final e in enemies) {
        if (e.dead || e.spec.flying) continue;
        if ((posOf(e) - s.aim).distance <= spec.splash) _damage(e, s.tower);
      }
      return;
    }
    if (s.target.dead || s.target.escaped) return;
    blasts.add((s.aim, 0));
    _damage(s.target, s.tower);
  }

  void _damage(Enemy e, Tower t) {
    e.hp -= t.damage;
    if (t.spec.slow > 0) {
      e.slowFactor = min(e.slowFactor, t.spec.slow);
      e.slowTime = 2.0;
    }
    if (e.hp <= 0 && !e.dead) {
      e.dead = true;
      kills++;
      coins += e.spec.reward;
    }
  }

  /// A random tile beside the path, for tests and hints.
  (int, int)? randomBuildSpot() {
    final spots = [
      for (var y = 0; y < map.rows; y++)
        for (var x = 0; x < map.cols; x++)
          if (canBuild(x, y)) (x, y),
    ];
    return spots.isEmpty ? null : spots[_rng.nextInt(spots.length)];
  }
}
