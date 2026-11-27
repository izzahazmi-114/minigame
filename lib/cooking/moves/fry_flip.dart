import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../services/sound.dart';
import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Frying side by side: each side browns over [cookTime] seconds and must
/// be flipped while golden.
class FryFlipLogic {
  FryFlipLogic({this.cookTime = 6, this.sides = 2}) : doneness = List.filled(sides, 0);

  static const double burnsAt = 1.15;

  final double cookTime;
  final int sides;
  final List<double> doneness;
  final List<int> _grades = [];
  int side = 0;

  bool get done => side >= sides;
  bool get burnt => doneness.any((d) => d >= burnsAt);

  void tick(double dt) {
    if (done) return;
    doneness[side] += dt / cookTime;
  }

  /// Locks in the current side's colour and turns to the next.
  void flip() {
    if (done) return;
    final d = doneness[side];
    _grades.add(
      d >= 0.55 && d <= 0.8
          ? 3
          : d >= 0.4 && d <= 0.9
          ? 2
          : 1,
    );
    side++;
  }

  int get grade => dishStars(_grades);
}

/// Fry & flip: watch it turn golden, then flick up to flip it.
class FryFlipGame extends CookMove {
  FryFlipGame(super.spec, {super.guided}) : logic = FryFlipLogic(cookTime: guided ? 6 * 1.6 : 6, sides: max(1, spec.count));

  static const Offset pan = Offset(0, -30);

  final FryFlipLogic logic;
  Offset? _from;
  double _flipAge = 9;

  void flip() {
    if (isDone) return;
    logic.flip();
    _flipAge = 0;
    buzz(heavy: true);
    if (logic.done) finish(Graded(logic.grade));
  }

  @override
  void onStrokeStart(Vector2 p) => _from = p.toOffset();

  @override
  void onStroke(Vector2 p) {
    final from = _from;
    if (from != null && from.dy - p.y > 70) {
      _from = null;
      flip();
    }
  }

  @override
  void onStrokeEnd() => _from = null;

  @override
  void update(double dt) {
    super.update(dt);
    _flipAge += dt;
    if (isDone) return;
    logic.tick(dt);
    sfxEvery(Sfx.sizzle, 0.85, dt, volume: 0.4);
    if (logic.burnt) finish(const Failed());
  }

  /// Raw → golden → dark brown → black.
  static Color shade(Color raw, double d) {
    const golden = Color(0xFFE0A040);
    const dark = Color(0xFF6B3A14);
    if (d < 0.65) return Color.lerp(raw, golden, d / 0.65)!;
    if (d < 1) return Color.lerp(golden, dark, (d - 0.65) / 0.35)!;
    return Color.lerp(dark, const Color(0xFF1E1A18), ((d - 1) / 0.15).clamp(0.0, 1.0))!;
  }

  @override
  void paint(Canvas c) {
    drawRound(c, pan, 175, const Color(0xFF3B3F42), rim: const Color(0xFF26292B));
    final cur = logic.done ? logic.sides - 1 : logic.side;
    final d = logic.doneness[cur];
    // A flip lifts the food for a moment.
    final lift = _flipAge < 0.35 ? sin(_flipAge / 0.35 * pi) : 0.0;
    final food = Rect.fromCenter(center: pan.translate(0, -60 * lift), width: 230 * (1 - 0.3 * lift), height: 230);
    c.drawOval(food, Paint()..color = shade(foodColor(spec.food), d));
    if (d > 0.3) drawSteam(c, pan.translate(0, -120), time, alpha: min(1, d));
    // The colour guide: where golden is.
    final bar = const Rect.fromLTWH(-150, 220, 300, 18);
    for (var i = 0; i < 30; i++) {
      final x = i / 30;
      c.drawRect(Rect.fromLTWH(bar.left + bar.width * x, bar.top, bar.width / 30 + 1, bar.height), Paint()..color = shade(foodColor(spec.food), x * FryFlipLogic.burnsAt));
    }
    if (guided) {
      c.drawRect(
        Rect.fromLTRB(bar.left + bar.width * 0.55 / FryFlipLogic.burnsAt, bar.top - 4, bar.left + bar.width * 0.8 / FryFlipLogic.burnsAt, bar.bottom + 4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFF4E9A4B),
      );
    }
    final mark = bar.left + bar.width * (d / FryFlipLogic.burnsAt).clamp(0.0, 1.0);
    c.drawLine(Offset(mark, bar.top - 8), Offset(mark, bar.bottom + 8), Paint()
      ..color = const Color(0xFF4A3426)
      ..strokeWidth = 3);
    final label = logic.sides > 1 ? 'Side ${min(logic.side + 1, logic.sides)} of ${logic.sides} · flick up to flip' : 'Flick up when golden';
    drawLabel(c, label, const Offset(0, 268), size: 16);
  }
}
