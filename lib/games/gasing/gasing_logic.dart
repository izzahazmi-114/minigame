import 'dart:math';
import 'dart:ui' show Offset;

// The physics and rules of Gasing Battle, with no drawing code.
//
// Spinning tops (gasing) fight in a wooden bowl. The bowl slopes toward
// the middle, so tops roll back in, but a hard hit can knock one over the
// rim. Every top slowly loses spin, and loses more when struck. A top that
// leaves the bowl or stops spinning is out.

enum GasingType { serang, bertahan, tahan }

/// What each kind of top is good at.
class GasingStats {
  const GasingStats(this.name, this.label, this.radius, this.mass, this.attack, this.defense, this.decay, this.color);
  final String name;
  final String label;
  final double radius;
  final double mass;
  final double attack;
  final double defense;

  /// Spin lost per second on its own.
  final double decay;
  final int color;

  static const Map<GasingType, GasingStats> of = {
    GasingType.serang: GasingStats('Serang', 'Attack: hits hard, tires fast', 20, 1.0, 1.45, 0.8, 5.2, 0xFFE53935),
    GasingType.bertahan: GasingStats('Bertahan', 'Defence: heavy and hard to push', 25, 1.7, 0.9, 1.45, 5.6, 0xFF1E88E5),
    GasingType.tahan: GasingStats('Tahan Lama', 'Stamina: spins the longest', 22, 1.15, 0.85, 1.0, 3.6, 0xFF43A047),
  };
}

class Gasing {
  Gasing(this.type, this.pos, {this.spinBonus = 1}) : stats = GasingStats.of[type]!;

  final GasingType type;
  final GasingStats stats;
  final double spinBonus;
  Offset pos;
  Offset vel = Offset.zero;
  double spin = 0;
  double angle = 0;
  bool out = false;

  /// Why it went out, for the screen.
  String? outReason;

  static const double maxSpin = 100;
  double get spinFrac => (spin / maxSpin).clamp(0.0, 1.0);
  bool get alive => !out;
}

class GasingArena {
  GasingArena({Random? rng}) : _rng = rng ?? Random();

  static const double radius = 175;
  static const double bowlPull = 0.9; // Toward the middle, per second².
  static const double friction = 0.45;
  static const double dashCost = 7;
  static const double dashCooldown = 1.4;

  final Random _rng;
  final List<Gasing> tops = [];
  final List<double> cooldown = [0, 0];

  /// Hits this frame: where, and how hard, for effects.
  final List<(Offset, double)> hits = [];
  double time = 0;

  void setUp(Gasing a, Gasing b) {
    tops
      ..clear()
      ..addAll([a, b]);
    cooldown.fillRange(0, 2, 0);
    time = 0;
  }

  /// Launches top [i] with a velocity and a starting spin (0..1 power).
  void launch(int i, Offset velocity, double power) {
    final t = tops[i];
    t.vel = velocity;
    t.spin = (Gasing.maxSpin * (0.7 + 0.3 * power.clamp(0.0, 1.0)) * t.spinBonus).clamp(0, Gasing.maxSpin * 1.2);
  }

  bool canDash(int i) => tops[i].alive && cooldown[i] <= 0 && tops[i].spin > dashCost * 1.5;

  /// A quick push in [dir] (a unit vector), costing some spin.
  bool dash(int i, Offset dir) {
    if (!canDash(i)) return false;
    final t = tops[i];
    final d = dir.distance == 0 ? Offset.zero : dir / dir.distance;
    t.vel += d * (240 / sqrt(t.stats.mass));
    t.spin -= dashCost;
    cooldown[i] = dashCooldown;
    return true;
  }

  void step(double dt) {
    time += dt;
    hits.clear();
    for (var i = 0; i < 2; i++) {
      cooldown[i] = max(0, cooldown[i] - dt);
    }
    for (final t in tops) {
      if (t.out) continue;
      // The bowl pulls toward the middle; friction slows; spin curves the path.
      final pull = t.pos * -bowlPull;
      final curve = Offset(-t.vel.dy, t.vel.dx) * (0.35 * t.spinFrac);
      t.vel += (pull + curve) * dt;
      t.vel *= max(0, 1 - friction * dt);
      // A tired top wobbles.
      if (t.spinFrac < 0.25) {
        t.vel += Offset(_rng.nextDouble() - 0.5, _rng.nextDouble() - 0.5) * (60 * (0.25 - t.spinFrac) * 4 * dt);
      }
      t.pos += t.vel * dt;
      t.spin -= t.stats.decay * dt;
      t.angle += (6 + 30 * t.spinFrac) * dt;
      if (t.spin <= 0) {
        t.spin = 0;
        t.out = true;
        t.outReason = 'stopped spinning';
      } else if (t.pos.distance > radius + t.stats.radius * 0.4) {
        t.out = true;
        t.outReason = 'flew out of the bowl';
      }
    }
    _collide();
  }

  void _collide() {
    final a = tops[0], b = tops[1];
    if (a.out || b.out) return;
    final d = b.pos - a.pos;
    final dist = d.distance;
    final minD = a.stats.radius + b.stats.radius;
    if (dist >= minD || dist == 0) return;
    final n = d / dist;
    // Push apart.
    final overlap = minD - dist;
    final ma = a.stats.mass, mb = b.stats.mass;
    a.pos -= n * (overlap * mb / (ma + mb));
    b.pos += n * (overlap * ma / (ma + mb));
    // Bounce, with extra kick from each top's spin and attack.
    final rel = (b.vel - a.vel).dx * n.dx + (b.vel - a.vel).dy * n.dy;
    if (rel > 0) return;
    final impulse = -(1 + 0.85) * rel / (1 / ma + 1 / mb);
    final kickA = 1 + a.stats.attack * a.spinFrac * 0.6; // A's spin pushes B.
    final kickB = 1 + b.stats.attack * b.spinFrac * 0.6;
    a.vel -= n * (impulse / ma * kickB);
    b.vel += n * (impulse / mb * kickA);
    // Spin lost from the hit.
    final hard = -rel;
    a.spin -= hard * 0.045 * b.stats.attack / a.stats.defense * (0.6 + b.spinFrac);
    b.spin -= hard * 0.045 * a.stats.attack / b.stats.defense * (0.6 + a.spinFrac);
    hits.add((a.pos + n * a.stats.radius, hard));
  }

  /// 0 or 1 if one top is left, -1 for a draw, null while both spin.
  int? get winner {
    final a = tops[0].alive, b = tops[1].alive;
    if (a && b) return null;
    if (!a && !b) return -1;
    return a ? 0 : 1;
  }
}

/// One of the computer opponents in the tournament.
class Rival {
  const Rival(this.name, this.type, this.skill, this.spinBonus);
  final String name;
  final GasingType type;

  /// 0..1: aim, dash timing.
  final double skill;
  final double spinBonus;
}

const List<Rival> rivals = [
  Rival('Adik Amin', GasingType.tahan, 0.15, 0.9),
  Rival('Pak Mat', GasingType.bertahan, 0.3, 0.95),
  Rival('Ah Kow', GasingType.serang, 0.4, 1.0),
  Rival('Kak Siti', GasingType.tahan, 0.5, 1.02),
  Rival('Raju', GasingType.serang, 0.6, 1.05),
  Rival('Uncle Lim', GasingType.bertahan, 0.7, 1.08),
  Rival('Tok Wan', GasingType.tahan, 0.8, 1.1),
  Rival('Juara Kampung', GasingType.serang, 0.95, 1.12),
];

/// How a computer launches and fights.
class GasingBot {
  GasingBot(this.rival, {Random? rng}) : _rng = rng ?? Random();
  final Rival rival;
  final Random _rng;

  /// Launch velocity toward the middle, more accurate with skill.
  (Offset, double) launchFrom(Offset start) {
    final toMiddle = -start / start.distance;
    final err = (1 - rival.skill) * 0.9 * (_rng.nextDouble() - 0.5);
    final dir = Offset(toMiddle.dx * cos(err) - toMiddle.dy * sin(err), toMiddle.dx * sin(err) + toMiddle.dy * cos(err));
    final power = 0.55 + 0.45 * (rival.skill * 0.6 + _rng.nextDouble() * 0.4);
    return (dir * (220 + 160 * power), power);
  }

  /// Whether to dash this frame, and which way.
  Offset? think(GasingArena a, double dt) {
    if (!a.canDash(1)) return null;
    // Better rivals strike more often and more cleverly.
    if (_rng.nextDouble() > dt * (0.6 + 2.2 * rival.skill)) return null;
    final me = a.tops[1], you = a.tops[0];
    var aim = you.pos - me.pos;
    // Skilled rivals aim to push you outward, not just at you.
    if (rival.skill > 0.5) aim += you.pos * 0.4;
    // Stay away from the rim.
    if (me.pos.distance > GasingArena.radius * 0.7) aim = -me.pos;
    return aim;
  }
}
