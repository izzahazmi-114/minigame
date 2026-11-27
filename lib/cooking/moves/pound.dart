import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../services/sound.dart';
import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Pounding in a lesung. A steady rhythm makes a fine paste; hitting too
/// fast splashes it out, and three splashes means starting again.
class PoundLogic {
  PoundLogic({this.beats = 16, this.splashGap = 0.18});

  static const int splashesToFail = 3;

  /// Good hits needed for a fine paste.
  final int beats;

  /// Hits closer together than this splash.
  final double splashGap;

  int hits = 0;
  int splashes = 0;
  double? _last;
  final List<double> _gaps = [];

  double get fineness => min(1, hits / beats);
  bool get done => hits >= beats;
  bool get failed => splashes >= splashesToFail;

  /// A hit at time [t] seconds.
  void hit(double t) {
    if (done || failed) return;
    final last = _last;
    _last = t;
    if (last != null && t - last < splashGap) {
      splashes++;
      return;
    }
    if (last != null) _gaps.add(t - last);
    hits++;
  }

  int get grade {
    if (_gaps.length < 2) return 3;
    final mean = _gaps.reduce((a, b) => a + b) / _gaps.length;
    final sd = sqrt(_gaps.map((g) => (g - mean) * (g - mean)).reduce((a, b) => a + b) / _gaps.length);
    if (sd <= 0.08) return 3;
    if (sd <= 0.16) return 2;
    return 1;
  }
}

/// Pound: tap the lesung in a steady beat.
class PoundGame extends CookMove {
  PoundGame(super.spec, {super.guided}) : logic = PoundLogic(splashGap: guided ? 0 : 0.18);

  static const Offset mortar = Offset(0, 0);

  /// A comfortable beat, shown as a pulse on guided tries.
  static const double beat = 0.45;

  final PoundLogic logic;
  double _hitAge = 9;
  int _lastSplashes = 0;
  double _splashAge = 9;

  void pound() {
    if (isDone) return;
    logic.hit(time);
    _hitAge = 0;
    sfx(Sfx.pestle);
    if (logic.splashes > _lastSplashes) {
      _lastSplashes = logic.splashes;
      _splashAge = 0;
      buzz(heavy: true);
    } else {
      buzz();
    }
    if (logic.failed) {
      finish(const Failed());
    } else if (logic.done) {
      finish(Graded(logic.grade));
    }
  }

  @override
  void onTap(Vector2 p) {
    if ((p.toOffset() - mortar).distance < 200) pound();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _hitAge += dt;
    _splashAge += dt;
  }

  @override
  void paint(Canvas c) {
    // The stone lesung from above.
    drawRound(c, mortar, 170, const Color(0xFF8C8C88), rim: const Color(0xFF6A6A66));
    drawRound(c, mortar, 120, const Color(0xFF6F6F6B));
    // The paste: chunky pieces melt into a smooth layer.
    final color = foodColor(spec.food);
    c.drawCircle(mortar, 100, Paint()..color = color.withValues(alpha: 0.25 + 0.75 * logic.fineness));
    final rng = Random(7);
    final chunks = ((1 - logic.fineness) * 18).round();
    for (var i = 0; i < chunks; i++) {
      final a = rng.nextDouble() * 2 * pi, r = rng.nextDouble() * 80;
      c.drawCircle(mortar + Offset(cos(a) * r, sin(a) * r), 10 + rng.nextDouble() * 8, Paint()..color = Color.lerp(color, const Color(0xFFFFFFFF), 0.25)!);
    }
    // Splash drops fly out on a too-fast hit.
    if (_splashAge < 0.5) {
      for (var i = 0; i < 8; i++) {
        final a = i / 8 * 2 * pi;
        c.drawCircle(mortar + Offset(cos(a), sin(a)) * (110 + _splashAge * 200), 7, Paint()..color = color);
      }
    }
    // The pestle comes down with each hit.
    final down = _hitAge < 0.12 ? 1 - _hitAge / 0.12 : 0.0;
    final pestle = mortar.translate(30, -40 + 30 * down);
    c.drawCircle(pestle.translate(0, 6), 46, Paint()..color = const Color(0x33000000));
    c.drawCircle(pestle, 44 - 6 * down, Paint()..color = const Color(0xFFA3A39E));
    if (guided) {
      final pulse = (time % beat) / beat;
      c.drawCircle(
        mortar,
        180 + pulse * 30,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Color.fromRGBO(78, 154, 75, 1 - pulse),
      );
      drawLabel(c, 'Tap with the green pulse', const Offset(0, 230), size: 15);
    }
    for (var i = 0; i < PoundLogic.splashesToFail; i++) {
      c.drawCircle(Offset((i - 1) * 26.0, 270), 9, Paint()..color = i < logic.splashes ? const Color(0xFFD93B30) : const Color(0x33000000));
    }
    drawLabel(c, 'Tap in a steady beat · not too fast!', const Offset(0, 305), size: 15);
  }
}
