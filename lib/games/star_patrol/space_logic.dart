import 'dart:math';

enum EnemyKind { drone, weaver, gunner, boss }

class Enemy {
  Enemy(this.kind, this.x, this.y, this.hp) : maxHp = hp;

  final EnemyKind kind;
  double x;
  double y;
  int hp;
  final int maxHp;
  double t = 0;
  double fireTimer = 1.2;

  /// Where a weaver started, so it can sway around it.
  late final double baseX = x;

  double get radius => switch (kind) { EnemyKind.boss => 56, EnemyKind.gunner => 20, _ => 17 };
  int get points => switch (kind) { EnemyKind.drone => 10, EnemyKind.weaver => 15, EnemyKind.gunner => 25, EnemyKind.boss => 300 };
}

class Shot {
  Shot(this.x, this.y, this.vx, this.vy);

  double x;
  double y;
  final double vx;
  final double vy;
}

enum PowerKind { doubleShot, shield }

class PowerUp {
  PowerUp(this.kind, this.x, this.y);

  final PowerKind kind;
  final double x;
  double y;
}

/// Things that happened in one step, for effects and scoring.
class SpaceEvents {
  final List<Enemy> destroyed = [];
  final List<(double, double)> hits = [];
  final List<PowerKind> powerUps = [];
  bool playerHit = false;
  bool shieldBroke = false;
  bool bossArrived = false;
}

/// The rules of Star Patrol, with no drawing code.
///
/// Screen units, centred on 0, with y growing downward. The ship fires on
/// its own; you steer it. Waves get tougher, and a boss turns up every
/// [bossEvery] waves.
class SpaceBattle {
  SpaceBattle({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  final Random _rng;

  static const double halfWidth = 190;
  static const double top = -380;
  static const double bottom = 380;
  static const double shipY = 270;
  static const double shipRadius = 16;
  static const int startLives = 3;
  static const int bossEvery = 5;
  static const double invulnerableTime = 1.6;
  static const double powerTime = 9;

  final List<Enemy> enemies = [];
  final List<Shot> shots = [];
  final List<Shot> enemyShots = [];
  final List<PowerUp> powerUps = [];

  double shipX = 0;
  int lives = startLives;
  int wave = 0;
  bool shield = false;
  double doubleShot = 0;
  double invulnerable = 0;
  double _fire = 0;
  double _spawn = 0;
  int _toSpawn = 0;
  int kills = 0;

  bool get gameOver => lives <= 0;
  bool get bossAlive => enemies.any((e) => e.kind == EnemyKind.boss);

  void reset() {
    enemies.clear();
    shots.clear();
    enemyShots.clear();
    powerUps.clear();
    shipX = 0;
    lives = startLives;
    wave = 0;
    shield = false;
    doubleShot = 0;
    invulnerable = 0;
    _fire = 0;
    _spawn = 1;
    _toSpawn = 0;
    kills = 0;
  }

  void moveShip(double dx) => shipX = (shipX + dx).clamp(-halfWidth + 20, halfWidth - 20);

  SpaceEvents step(double dt) {
    final ev = SpaceEvents();
    if (gameOver) return ev;
    invulnerable = max(0, invulnerable - dt);
    doubleShot = max(0, doubleShot - dt);

    // Fire.
    _fire -= dt;
    if (_fire <= 0) {
      _fire = 0.17;
      if (doubleShot > 0) {
        shots.add(Shot(shipX - 10, shipY - 20, -40, -820));
        shots.add(Shot(shipX + 10, shipY - 20, 40, -820));
        shots.add(Shot(shipX, shipY - 24, 0, -860));
      } else {
        shots.add(Shot(shipX, shipY - 24, 0, -860));
      }
    }

    _spawnWaves(dt, ev);

    for (final s in [...shots, ...enemyShots]) {
      s.x += s.vx * dt;
      s.y += s.vy * dt;
    }
    shots.removeWhere((s) => s.y < top - 20);
    enemyShots.removeWhere((s) => s.y > bottom + 20 || s.y < top - 20 || s.x.abs() > halfWidth + 30);

    for (final e in enemies) {
      _moveEnemy(e, dt);
    }

    // Our shots against enemies.
    for (final s in shots.toList()) {
      for (final e in enemies) {
        if (e.hp <= 0) continue;
        if ((s.x - e.x) * (s.x - e.x) + (s.y - e.y) * (s.y - e.y) < e.radius * e.radius) {
          e.hp--;
          shots.remove(s);
          ev.hits.add((s.x, s.y));
          if (e.hp <= 0) {
            ev.destroyed.add(e);
            kills++;
            final dropChance = e.kind == EnemyKind.boss ? 1.0 : 0.07;
            if (_rng.nextDouble() < dropChance) {
              powerUps.add(PowerUp(PowerKind.values[_rng.nextInt(2)], e.x, e.y));
            }
          }
          break;
        }
      }
    }
    enemies.removeWhere((e) => e.hp <= 0 || e.y > bottom + 60);

    for (final p in powerUps) {
      p.y += 120 * dt;
    }
    powerUps.removeWhere((p) {
      if ((p.x - shipX).abs() < 26 && (p.y - shipY).abs() < 26) {
        ev.powerUps.add(p.kind);
        if (p.kind == PowerKind.shield) {
          shield = true;
        } else {
          doubleShot = powerTime;
        }
        return true;
      }
      return p.y > bottom + 20;
    });

    // Enemies and their shots against the ship.
    if (invulnerable <= 0) {
      var hit = false;
      enemyShots.removeWhere((s) {
        if (hit) return false;
        if ((s.x - shipX).abs() < shipRadius && (s.y - shipY).abs() < shipRadius + 4) {
          hit = true;
          return true;
        }
        return false;
      });
      for (final e in enemies) {
        final d = e.radius + shipRadius - 6;
        if ((e.x - shipX) * (e.x - shipX) + (e.y - shipY) * (e.y - shipY) < d * d) {
          hit = true;
          if (e.kind != EnemyKind.boss) e.hp = 0;
        }
      }
      enemies.removeWhere((e) => e.hp <= 0);
      if (hit) {
        if (shield) {
          shield = false;
          ev.shieldBroke = true;
        } else {
          lives--;
          ev.playerHit = true;
        }
        invulnerable = invulnerableTime;
      }
    }
    return ev;
  }

  void _spawnWaves(double dt, SpaceEvents ev) {
    if (_toSpawn == 0 && enemies.isEmpty) {
      wave++;
      if (wave % bossEvery == 0) {
        enemies.add(Enemy(EnemyKind.boss, 0, top - 60, 40 + wave * 6));
        ev.bossArrived = true;
        _toSpawn = 0;
        return;
      }
      _toSpawn = 6 + wave * 2;
      _spawn = 0.8;
    }
    if (_toSpawn == 0) return;
    _spawn -= dt;
    if (_spawn > 0) return;
    _spawn = max(0.28, 0.75 - wave * 0.04);
    _toSpawn--;
    final roll = _rng.nextDouble();
    final kind = wave >= 3 && roll < 0.25
        ? EnemyKind.gunner
        : (wave >= 2 && roll < 0.55 ? EnemyKind.weaver : EnemyKind.drone);
    final x = (_rng.nextDouble() * 2 - 1) * (halfWidth - 40);
    final hp = switch (kind) { EnemyKind.gunner => 3 + wave ~/ 4, EnemyKind.weaver => 2, _ => 1 + wave ~/ 6 };
    enemies.add(Enemy(kind, x, top - 30, hp));
  }

  void _moveEnemy(Enemy e, double dt) {
    e.t += dt;
    final pace = 1 + wave * 0.05;
    switch (e.kind) {
      case EnemyKind.drone:
        e.y += 120 * pace * dt;
      case EnemyKind.weaver:
        e.y += 95 * pace * dt;
        e.x = (e.baseX + sin(e.t * 2.6) * 70).clamp(-halfWidth + 20, halfWidth - 20);
      case EnemyKind.gunner:
        // Comes in, hovers and shoots, then leaves.
        if (e.t < 1.4) {
          e.y += 140 * dt;
        } else if (e.t > 7) {
          e.y += 160 * dt;
        }
        e.fireTimer -= dt;
        if (e.fireTimer <= 0 && e.t < 7) {
          e.fireTimer = max(0.9, 1.8 - wave * 0.06);
          final dx = shipX - e.x, dy = shipY - e.y;
          final len = sqrt(dx * dx + dy * dy);
          enemyShots.add(Shot(e.x, e.y + 16, dx / len * 260, dy / len * 260));
        }
      case EnemyKind.boss:
        if (e.y < top + 150) {
          e.y += 70 * dt;
        } else {
          e.x = sin(e.t * 0.8) * (halfWidth - 70);
        }
        e.fireTimer -= dt;
        if (e.fireTimer <= 0 && e.y >= top + 150) {
          e.fireTimer = 1.3;
          for (var k = -2; k <= 2; k++) {
            final a = pi / 2 + k * 0.22;
            enemyShots.add(Shot(e.x, e.y + 40, cos(a) * 230, sin(a) * 230));
          }
        }
    }
  }
}
