import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Pushing dough back and forth. A fold is a long push the opposite way to
/// the last one.
class KneadLogic {
  KneadLogic({int folds = 6}) : needed = folds;

  static const double minLength = 120;

  /// Folds needed to finish.
  final int needed;

  /// Folds done so far.
  int folds = 0;
  Offset? _lastDir;
  final List<double> _times = [];

  bool get done => folds >= needed;
  double get smoothness => min(1, folds / needed);

  /// One push from [from] to [to] that took [seconds]. Returns whether it
  /// counted as a fold.
  bool stroke(Offset from, Offset to, {required double seconds}) {
    final d = to - from;
    if (d.distance < minLength) return false;
    final dir = d / d.distance;
    final last = _lastDir;
    if (last != null && dir.dx * last.dx + dir.dy * last.dy > 0) return false;
    _lastDir = dir;
    folds++;
    _times.add(seconds);
    return true;
  }

  int get grade {
    if (_times.isEmpty) return 1;
    final mean = _times.reduce((a, b) => a + b) / _times.length;
    return mean >= 0.25 && mean <= 0.9 ? 3 : 2;
  }
}

/// Knead: push the dough one way, then back, until it's smooth.
class KneadGame extends CookMove {
  KneadGame(super.spec, {super.guided}) : logic = KneadLogic(folds: spec.count > 1 ? spec.count : 6);

  static const Offset doughCenter = Offset(0, -20);

  final KneadLogic logic;
  Offset? _start;
  double _startTime = 0;
  Offset _squash = Offset.zero;
  double _squashAge = 9;

  /// One push of the dough from [from] to [to] taking [seconds].
  void knead(Offset from, Offset to, double seconds) {
    if (isDone) return;
    if (logic.stroke(from, to, seconds: seconds)) {
      final d = to - from;
      _squash = d / d.distance;
      _squashAge = 0;
      buzz();
      if (logic.done) finish(Graded(logic.grade));
    } else {
      tried();
    }
  }

  @override
  void onStrokeStart(Vector2 p) {
    _start = p.toOffset();
    _startTime = time;
  }

  /// The last place the finger was seen; a push ends there.
  Offset? _lastSeen;

  @override
  void pointerMove(int id, Vector2 p) {
    _lastSeen = p.toOffset();
    super.pointerMove(id, p);
  }

  @override
  void pointerUp(int id) {
    final s = _start, e = _lastSeen;
    super.pointerUp(id);
    if (s != null && e != null) knead(s, e, time - _startTime);
    _start = null;
    _lastSeen = null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _squashAge += dt;
  }

  @override
  void paint(Canvas c) {
    drawRound(c, doughCenter, 190, const Color(0xFFD9B98F), rim: const Color(0xFFB58E60));
    final k = _squashAge < 0.3 ? sin(_squashAge / 0.3 * pi) : 0.0;
    final w = 170 + _squash.dx.abs() * 40 * k;
    final h = 130 + _squash.dy.abs() * 40 * k;
    final dough = Rect.fromCenter(center: doughCenter + _squash * 20 * k, width: w, height: h);
    c.drawOval(dough.shift(const Offset(0, 6)), Paint()..color = const Color(0x22000000));
    c.drawOval(dough, Paint()..color = foodColor(spec.food));
    // Lumps fade as the dough gets smooth.
    final lumps = Paint()..color = const Color(0x22000000).withValues(alpha: 0.15 * (1 - logic.smoothness));
    for (var i = 0; i < 7; i++) {
      c.drawCircle(doughCenter + Offset(cos(i * 1.9) * 50, sin(i * 2.3) * 34), 10, lumps);
    }
    if (guided) {
      final dir = logic.folds.isEven ? 1.0 : -1.0;
      drawDashed(c, doughCenter.translate(-110 * dir, 0), doughCenter.translate(110 * dir, 0), color: const Color(0xCC4E9A4B), width: 5);
      drawLabel(c, dir > 0 ? 'Push right →' : '← Push left', doughCenter.translate(0, 130), size: 16);
    }
    drawLabel(c, '${logic.folds} / ${logic.needed} folds', const Offset(0, 260), size: 18);
  }
}
