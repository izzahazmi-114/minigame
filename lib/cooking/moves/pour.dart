import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Liquid rising in a container while the jug is tipped.
class PourLogic {
  PourLogic({required this.target, this.rate = 0.35});

  final double target;

  /// How fast the level rises at full tilt, per second.
  final double rate;

  double level = 0;
  bool released = false;

  bool get failed => level > 1.0;

  /// Pours for [dt] seconds with the jug tipped [amount01] of the way.
  void tilt(double amount01, double dt) {
    if (released) return;
    level += rate * amount01.clamp(0.0, 1.0) * dt;
  }

  void release() => released = true;

  int get grade {
    final off = (level - target).abs();
    if (off <= 0.05) return 3;
    if (off <= 0.12) return 2;
    return 1;
  }
}

/// Pour: press and drag the jug down to tip it; let go to stop.
class PourGame extends CookMove {
  PourGame(super.spec, {super.guided}) : logic = PourLogic(target: spec.target, rate: guided ? 0.2 : 0.35);

  static const Rect cup = Rect.fromLTWH(-70, 0, 140, 220);
  static const Offset jugHome = Offset(-40, -170);

  final PourLogic logic;

  /// How far the jug is tipped, 0–1, while a finger holds it.
  double tip = 0;
  Vector2? _start;

  /// Pours for [dt] seconds at [amount] tilt (used by the finger and tests).
  void pour(double amount, double dt) {
    if (isDone) return;
    logic.tilt(amount, dt);
    if (logic.failed) finish(const Failed());
  }

  void stopPouring() {
    if (isDone || logic.level <= 0) return;
    logic.release();
    finish(Graded(logic.grade));
  }

  @override
  void onStrokeStart(Vector2 p) => _start = p.clone();

  @override
  void onStroke(Vector2 p) {
    final s = _start;
    if (s == null) return;
    tip = ((p.y - s.y) / 160).clamp(0.0, 1.0);
  }

  @override
  void onStrokeEnd() {
    _start = null;
    tip = 0;
    stopPouring();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (tip > 0.05) pour(tip, dt);
  }

  @override
  void paint(Canvas c) {
    final liquid = foodColor(spec.food);
    // The glass and what's in it.
    final g = RRect.fromRectAndRadius(cup, const Radius.circular(16));
    c.drawRRect(g, Paint()..color = const Color(0x66FFFFFF));
    final h = cup.height * min(logic.level, 1.0);
    if (h > 0) {
      c.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(cup.left + 5, cup.bottom - h, cup.width - 10, h - 5), bottomLeft: const Radius.circular(12), bottomRight: const Radius.circular(12)),
        Paint()..color = liquid,
      );
    }
    c.drawRRect(
      g,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xCCFFFFFF),
    );
    final lineY = cup.bottom - cup.height * spec.target;
    if (guided) {
      final band = cup.height * 0.05;
      c.drawRect(Rect.fromLTRB(cup.left - 6, lineY - band, cup.right + 6, lineY + band), Paint()..color = const Color(0x664E9A4B));
      drawLabel(c, 'Let go here', Offset(cup.right + 52, lineY), size: 14);
    }
    drawDashed(c, Offset(cup.left - 12, lineY), Offset(cup.right + 12, lineY), color: const Color(0xFFD93B30));

    // The jug, tipping as you drag.
    c.save();
    c.translate(jugHome.dx, jugHome.dy);
    c.rotate(tip * 1.1);
    final jug = RRect.fromRectAndRadius(const Rect.fromLTWH(-50, -60, 100, 110), const Radius.circular(18));
    c.drawRRect(jug, Paint()..color = const Color(0xFFE9EEF1));
    c.drawRRect(
      jug,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF9AA6AE),
    );
    c.drawPath(
      Path()
        ..moveTo(50, -50)
        ..lineTo(72, -58)
        ..lineTo(50, -30)
        ..close(),
      Paint()..color = const Color(0xFFE9EEF1),
    );
    c.drawRect(const Rect.fromLTWH(-44, -10, 88, 54), Paint()..color = liquid.withValues(alpha: 0.8));
    c.restore();

    // The stream while pouring.
    if (tip > 0.05 && !isDone) {
      final spout = jugHome.translate(60 - tip * 40, -40 + tip * 60);
      final bottom = Offset(spout.dx, cup.bottom - h);
      c.drawLine(spout, bottom, Paint()
        ..color = liquid
        ..strokeWidth = 4 + tip * 8
        ..strokeCap = StrokeCap.round);
    }
    if (logic.level == 0) drawLabel(c, 'Drag down to tip the jug', const Offset(0, 300), size: 16);
  }
}
