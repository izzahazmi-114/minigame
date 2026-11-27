import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Dough stretched thin, as a grid of thickness values (1 = a ball of
/// dough, 0 = nothing). Rubbing thins the cell under your finger a little
/// at a time; yanking too fast, or overworking one spot, tears a hole.
class SpreadLogic {
  SpreadLogic({this.cells = 6, this.size = 300, this.tearSpeed = 1600, this.minThickness = 0.15})
    : thickness = List.generate(cells, (_) => List.filled(cells, 1.0));

  static const double thinPerRub = 0.05;
  static const double thinEnough = 0.35;

  final int cells;

  /// Width of the dough square, centred on (0, 0).
  final double size;

  /// Finger speed (world units per second) that tears the dough.
  final double tearSpeed;

  /// Thinner than this is a hole.
  final double minThickness;

  final List<List<double>> thickness;
  bool torn = false;

  double get cellSize => size / cells;
  double get mean => thickness.expand((r) => r).reduce((a, b) => a + b) / (cells * cells);
  bool get done => !torn && mean <= thinEnough;

  Offset cellCenter(int r, int c) => Offset(-size / 2 + (c + 0.5) * cellSize, -size / 2 + (r + 0.5) * cellSize);

  /// A finger rubbing at [at] (relative to the dough centre) moving at
  /// [speed].
  void stretch(Offset at, double speed) {
    if (torn || done) return;
    if (speed > tearSpeed) {
      torn = true;
      return;
    }
    for (var r = 0; r < cells; r++) {
      for (var c = 0; c < cells; c++) {
        if ((cellCenter(r, c) - at).distance > cellSize * 0.7) continue;
        thickness[r][c] *= 1 - thinPerRub;
        if (thickness[r][c] < minThickness) torn = true;
      }
    }
  }

  int get grade {
    final all = thickness.expand((r) => r).toList();
    final m = mean;
    final sd = sqrt(all.map((t) => (t - m) * (t - m)).reduce((a, b) => a + b) / all.length);
    if (sd <= 0.08) return 3;
    if (sd <= 0.15) return 2;
    return 1;
  }
}

/// Spread thin: rub outward over the dough to stretch it paper-thin,
/// without tearing it.
class SpreadGame extends CookMove {
  SpreadGame(super.spec, {super.guided}) : logic = guided ? SpreadLogic(tearSpeed: double.infinity, minThickness: 0) : SpreadLogic();

  static const Offset doughCenter = Offset(0, -30);

  final SpreadLogic logic;
  Offset? _last;
  double _lastTime = 0;

  /// Rubs at [local] (relative to the dough centre) at [speed].
  void stretchAt(Offset local, double speed) {
    if (isDone) return;
    logic.stretch(local, speed);
    if (guided) {
      // A guided try can't tear: thin cells just stop getting thinner.
      for (final row in logic.thickness) {
        for (var i = 0; i < row.length; i++) {
          row[i] = max(row[i], 0.16);
        }
      }
    }
    if (logic.torn) {
      finish(const Failed());
    } else if (logic.done) {
      finish(Graded(logic.grade));
    }
  }

  @override
  void onStrokeStart(Vector2 p) {
    _last = p.toOffset();
    _lastTime = time;
  }

  @override
  void onStroke(Vector2 p) {
    final at = p.toOffset();
    final last = _last;
    final dt = max(time - _lastTime, 1 / 120);
    if (last != null) stretchAt(at - doughCenter, (at - last).distance / dt);
    _last = at;
    _lastTime = time;
  }

  @override
  void onStrokeEnd() => _last = null;

  @override
  void paint(Canvas c) {
    // The oiled steel table.
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: doughCenter, width: 380, height: 380), const Radius.circular(20)), Paint()..color = const Color(0xFFC9D1D6));
    final base = foodColor(spec.food);
    final cs = logic.cellSize;
    // One sheet of dough that grows as it thins…
    final grow = 0.75 + 0.3 * (1 - logic.mean);
    final sheet = Rect.fromCenter(center: doughCenter, width: logic.size * grow, height: logic.size * grow);
    c.drawRRect(RRect.fromRectAndRadius(sheet, Radius.circular(sheet.width * 0.3)), Paint()..color = base.withValues(alpha: 0.5));
    for (var r = 0; r < logic.cells; r++) {
      for (var col = 0; col < logic.cells; col++) {
        final t = logic.thickness[r][col];
        final center = doughCenter + logic.cellCenter(r, col) * grow;
        // …with thick patches darker and thin ones see-through.
        final rect = Rect.fromCenter(center: center, width: cs * 1.1 * grow, height: cs * 1.1 * grow);
        c.drawOval(rect, Paint()..color = base.withValues(alpha: 0.15 + 0.6 * t));
        if (guided && t > SpreadLogic.thinEnough + 0.1) {
          c.drawCircle(center, 6, Paint()..color = const Color(0xCC4E9A4B));
        }
      }
    }
    if (guided) drawLabel(c, 'Rub the green dots, gently', const Offset(0, 220), size: 15);
    final bar = const Rect.fromLTWH(-150, 250, 300, 16);
    c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(8)), Paint()..color = const Color(0x33000000));
    final k = ((1 - logic.mean) / (1 - SpreadLogic.thinEnough)).clamp(0.0, 1.0);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * k, bar.height), const Radius.circular(8)), Paint()..color = const Color(0xFF4E9A4B));
    drawLabel(c, 'Slowly, cu… no holes!', const Offset(0, 290), size: 16);
  }
}
