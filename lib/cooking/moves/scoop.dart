import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// How full the glass is, against where it should stop.
class ScoopLogic {
  ScoopLogic({required this.target});

  final double target;
  double fill = 0;

  void add(double amount) => fill = min(1, fill + amount);

  int get grade {
    final off = (fill - target).abs();
    if (off <= 0.08) return 3;
    if (off <= 0.18) return 2;
    return 1;
  }
}

/// Scoop: drag a spoonful from the tin into the glass, then tap Done.
class ScoopGame extends CookMove {
  ScoopGame(super.spec, {super.guided}) : logic = ScoopLogic(target: spec.target);

  static const double spoonful = 0.1;
  static const Offset tin = Offset(-110, 80);
  static const Rect glass = Rect.fromLTWH(50, -60, 110, 200);
  static const Rect doneButton = Rect.fromLTWH(-80, 270, 160, 56);

  final ScoopLogic logic;

  /// Where the spoon is while carried; null when not carrying.
  Vector2? spoon;
  double _splash = 9;

  /// One spoonful lands in the glass.
  void scoopOnce() {
    if (isDone) return;
    logic.add(spoonful);
    _splash = 0;
    buzz();
  }

  void done() => finish(Graded(logic.grade));

  @override
  void onStrokeStart(Vector2 p) {
    if ((p.toOffset() - tin).distance < 70) spoon = p.clone();
  }

  @override
  void onStroke(Vector2 p) {
    if (spoon != null) spoon = p.clone();
  }

  @override
  void onStrokeEnd() {
    final s = spoon;
    spoon = null;
    if (s != null && glass.inflate(20).contains(s.toOffset())) scoopOnce();
  }

  @override
  void onTap(Vector2 p) {
    if (doneButton.contains(p.toOffset()) && logic.fill > 0) done();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _splash += dt;
  }

  @override
  void paint(Canvas c) {
    // The tin.
    drawRound(c, tin, 66, const Color(0xFF2F8F3E), rim: const Color(0xFF1F6B2C));
    drawRound(c, tin, 52, const Color(0xFF6B3E26));
    drawLabel(c, 'MILO', tin.translate(0, 90), size: 16);

    // The glass, its fill and the target line.
    final g = RRect.fromRectAndRadius(glass, const Radius.circular(14));
    c.drawRRect(g, Paint()..color = const Color(0x55FFFFFF));
    final h = glass.height * logic.fill;
    if (h > 0) {
      final bounce = _splash < 0.3 ? sin(_splash / 0.3 * pi) * 4 : 0.0;
      c.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(glass.left + 4, glass.bottom - h - bounce, glass.width - 8, h + bounce - 4), bottomLeft: const Radius.circular(10), bottomRight: const Radius.circular(10)),
        Paint()..color = foodColor(spec.food),
      );
    }
    c.drawRRect(
      g,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xAAFFFFFF),
    );
    final lineY = glass.bottom - glass.height * spec.target;
    if (guided) {
      c.drawRect(Rect.fromLTRB(glass.left - 6, lineY - glass.height * 0.08, glass.right + 6, lineY + glass.height * 0.08), Paint()..color = const Color(0x664E9A4B));
      drawLabel(c, 'Stop here', Offset(glass.center.dx, glass.top - 22), size: 15);
    }
    drawDashed(c, Offset(glass.left - 10, lineY), Offset(glass.right + 10, lineY), color: const Color(0xFFD93B30));

    // The spoon.
    final s = spoon;
    final at = s?.toOffset() ?? tin.translate(70, -60);
    c.drawLine(at, at.translate(60, 50), Paint()
      ..color = const Color(0xFFB9C2C9)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round);
    c.drawOval(Rect.fromCenter(center: at, width: 40, height: 28), Paint()..color = const Color(0xFFD5DCE1));
    if (s != null) c.drawOval(Rect.fromCenter(center: at.translate(0, -3), width: 30, height: 18), Paint()..color = foodColor(spec.food));

    drawButton(c, doneButton, 'Done', enabled: logic.fill > 0);
  }
}
