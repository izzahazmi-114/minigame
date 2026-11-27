import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../services/sound.dart';
import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Knife cuts across a piece of food. Even spacing and straight cuts
/// score best.
class SliceLogic {
  SliceLogic({required this.cuts, required this.food});

  static const double maxSlant = 15 * pi / 180;

  final int cuts;
  final Rect food;

  /// Where each cut crosses the middle of the food.
  final List<double> positions = [];
  final List<double> slants = [];

  bool get done => positions.length >= cuts;

  /// A swipe from [a] to [b]. It's a cut only if it crosses the whole food
  /// from top to bottom.
  bool cut(Offset a, Offset b) {
    if (done) return false;
    final top = min(a.dy, b.dy), bottom = max(a.dy, b.dy);
    if (top > food.top + 10 || bottom < food.bottom - 10) return false;
    final dy = b.dy - a.dy;
    final x = a.dx + (b.dx - a.dx) * ((food.center.dy - a.dy) / dy);
    if (x <= food.left || x >= food.right) return false;
    positions.add(x);
    slants.add(atan((b.dx - a.dx).abs() / dy.abs()));
    return true;
  }

  int get grade {
    if (positions.isEmpty) return 1;
    final edges = [food.left, ...List.of(positions)..sort(), food.right];
    final widths = [for (var i = 1; i < edges.length; i++) edges[i] - edges[i - 1]];
    final mean = widths.reduce((a, b) => a + b) / widths.length;
    final sd = sqrt(widths.map((w) => (w - mean) * (w - mean)).reduce((a, b) => a + b) / widths.length);
    final cv = sd / mean;
    var g = cv <= 0.12
        ? 3
        : cv <= 0.25
        ? 2
        : 1;
    if (slants.any((s) => s > maxSlant)) g--;
    return max(1, g);
  }
}

/// Slice: swipe down across the food, top to bottom, for each slice.
class SliceGame extends CookMove {
  SliceGame(super.spec, {super.guided}) : logic = SliceLogic(cuts: max(1, spec.count), food: foodRect);

  static const Rect foodRect = Rect.fromLTWH(-160, -85, 320, 110);

  /// The chopping board under the food.
  static final Rect boardRect = Rect.fromLTRB(foodRect.left - 36, foodRect.top - 60, foodRect.right + 36, foodRect.bottom + 60);

  final SliceLogic logic;
  Offset? _from;
  Offset? _to;
  double _chopAge = 9;

  void cut(Offset a, Offset b) {
    if (isDone) return;
    if (logic.cut(a, b)) {
      _chopAge = 0;
      sfx(Sfx.chop);
      buzz();
      if (logic.done) finish(Graded(logic.grade));
    }
  }

  @override
  void onStrokeStart(Vector2 p) {
    _from = p.toOffset();
    _to = _from;
  }

  @override
  void onStroke(Vector2 p) => _to = p.toOffset();

  @override
  void onStrokeEnd() {
    final a = _from, b = _to;
    _from = null;
    _to = null;
    if (a != null && b != null) cut(a, b);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _chopAge += dt;
  }

  @override
  void paint(Canvas c) {
    // The chopping board.
    c.drawRRect(RRect.fromRectAndRadius(boardRect, const Radius.circular(24)), Paint()..color = const Color(0xFFD7A86E));
    c.drawRRect(
      RRect.fromRectAndRadius(boardRect, const Radius.circular(24)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFFB98A52),
    );
    // The food, in pieces between the cuts.
    final edges = [foodRect.left, ...List.of(logic.positions)..sort(), foodRect.right];
    final color = foodColor(spec.food);
    for (var i = 1; i < edges.length; i++) {
      final gap = logic.positions.isEmpty ? 0.0 : 3.0;
      final piece = Rect.fromLTRB(edges[i - 1] + gap, foodRect.top, edges[i] - gap, foodRect.bottom);
      c.drawRRect(RRect.fromRectAndRadius(piece, const Radius.circular(30)), Paint()..color = color);
      c.drawRRect(RRect.fromRectAndRadius(piece.deflate(10), const Radius.circular(24)), Paint()..color = Color.lerp(color, const Color(0xFFFFFFFF), 0.35)!);
    }
    // Guide lines on a guided try.
    if (guided) {
      for (var i = 1; i <= logic.cuts; i++) {
        final x = foodRect.left + foodRect.width * i / (logic.cuts + 1);
        drawDashed(c, Offset(x, foodRect.top - 30), Offset(x, foodRect.bottom + 30), color: const Color(0xFF4E9A4B), width: 4);
      }
    }
    // The knife follows the finger.
    final a = _from, b = _to;
    if (a != null && b != null) {
      c.drawLine(a, b, Paint()
        ..color = const Color(0x88FFFFFF)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round);
    }
    final knifeAt = b ?? Offset(foodRect.right - 20, foodRect.top - 90 + (_chopAge < 0.15 ? 40 : 0));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: knifeAt, width: 22, height: 120), const Radius.circular(6)), Paint()..color = const Color(0xFFDDE3E7));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: knifeAt.translate(0, -85), width: 18, height: 60), const Radius.circular(6)), Paint()..color = const Color(0xFF5A3A22));
    drawLabel(c, '${logic.positions.length} / ${logic.cuts} slices · swipe down', const Offset(0, 160), size: 16);
  }
}
