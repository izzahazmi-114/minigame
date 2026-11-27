import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../services/sound.dart';
import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Pieces boiling in a pot: each floats up after a while and must be
/// scooped out before it bursts.
class FloatScoopLogic {
  FloatScoopLogic({required this.count, required Random rng})
    : floatAt = [for (var i = 0; i < count; i++) 2 + rng.nextDouble() * 3],
      scooped = List.filled(count, false),
      _delays = List.filled(count, 0);

  /// Seconds a piece can float before it bursts.
  static const double burstAfter = 4;

  final int count;

  /// When each piece floats up, in seconds from the start.
  final List<double> floatAt;
  final List<bool> scooped;
  final List<double> _delays;
  double t = 0;

  bool floating(int i) => !scooped[i] && t >= floatAt[i];
  bool get done => scooped.every((s) => s);
  bool get failed => [for (var i = 0; i < count; i++) floating(i) && t - floatAt[i] > burstAfter].any((b) => b);

  void tick(double dt) => t += dt;

  bool scoop(int i) {
    if (!floating(i)) return false;
    scooped[i] = true;
    _delays[i] = t - floatAt[i];
    return true;
  }

  int get grade {
    final mean = _delays.reduce((a, b) => a + b) / count;
    if (mean <= 1) return 3;
    if (mean <= 2) return 2;
    return 1;
  }
}

/// Float & scoop: tap each piece when it bobs up to the top.
class FloatScoopGame extends CookMove {
  FloatScoopGame(super.spec, {super.guided, Random? rng}) : logic = FloatScoopLogic(count: spec.count > 1 ? spec.count : 6, rng: rng ?? Random()) {
    final r = rng ?? Random();
    spots = [for (var i = 0; i < logic.count; i++) potCenter + Offset(cos(i * 2.4) * (40 + r.nextDouble() * 70), sin(i * 2.4) * (40 + r.nextDouble() * 70))];
  }

  static const Offset potCenter = Offset(0, -30);
  static const double potRadius = 170;

  final FloatScoopLogic logic;
  late final List<Offset> spots;

  void scoopPiece(int i) {
    if (isDone) return;
    if (logic.scoop(i)) {
      sfx(Sfx.pop, volume: 0.6);
      buzz();
      if (logic.done) finish(Graded(logic.grade));
    }
  }

  @override
  void onTap(Vector2 p) {
    for (var i = 0; i < logic.count; i++) {
      if (logic.floating(i) && (spots[i] - p.toOffset()).distance < 40) {
        scoopPiece(i);
        return;
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isDone) return;
    logic.tick(dt);
    sfxEvery(Sfx.bubble, 1.2, dt, volume: 0.35);
    if (logic.failed) finish(const Failed());
  }

  @override
  void paint(Canvas c) {
    drawRound(c, potCenter, potRadius + 16, const Color(0xFF5E6B73), rim: const Color(0xFF3E474D));
    c.drawCircle(potCenter, potRadius, Paint()..color = const Color(0xFFCFE6EE));
    // Bubbles.
    final bubble = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x88FFFFFF);
    for (var i = 0; i < 12; i++) {
      final k = (time * 0.7 + i * 0.37) % 1;
      c.drawCircle(potCenter + Offset(cos(i * 1.7) * 120 * k, sin(i * 2.9) * 110 * k), 4 + 6 * k, bubble);
    }
    for (var i = 0; i < logic.count; i++) {
      if (logic.scooped[i]) continue;
      final floating = logic.floating(i);
      final bob = floating ? sin(time * 6 + i) * 4 : 0.0;
      // Sinking pieces look faint and small under the water.
      final r = floating ? 26.0 : 18.0;
      final at = spots[i].translate(0, bob);
      c.drawCircle(at, r, Paint()..color = foodColor(spec.food).withValues(alpha: floating ? 1 : 0.35));
      if (floating) {
        final age = logic.t - logic.floatAt[i];
        final warn = age / FloatScoopLogic.burstAfter;
        if (guided || warn > 0.5) {
          c.drawCircle(
            at,
            r + 8,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..color = Color.lerp(const Color(0xFF4E9A4B), const Color(0xFFD93B30), warn.clamp(0.0, 1.0))!,
          );
        }
      }
    }
    drawSteam(c, potCenter.translate(0, -potRadius + 20), time);
    final left = logic.scooped.where((s) => !s).length;
    drawLabel(c, left == logic.count ? 'Wait for them to float…' : '$left left', const Offset(0, 260), size: 18);
  }
}
