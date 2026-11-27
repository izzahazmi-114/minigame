import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/cook_data.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Where each item should go, and where the player put it.
class PlateLogic {
  PlateLogic({required this.targets, this.snap = 40}) : placed = List.filled(targets.length, null);

  final List<Offset> targets;

  /// How close a drop must be to its spot to stay.
  double snap;
  final List<Offset?> placed;

  bool get done => placed.every((p) => p != null);

  /// Drops [item] at [at]. Returns false, leaving it unplaced, if it's too
  /// far from its spot.
  bool drop(int item, Offset at) {
    if ((at - targets[item]).distance > snap) return false;
    placed[item] = at;
    return true;
  }

  int get grade {
    final ds = [for (var i = 0; i < targets.length; i++) if (placed[i] != null) (placed[i]! - targets[i]).distance];
    if (ds.isEmpty) return 1;
    final mean = ds.reduce((a, b) => a + b) / ds.length;
    if (mean <= 10) return 3;
    if (mean <= 22) return 2;
    return 1;
  }
}

/// Plate: drag each item from the tray onto its spot.
class PlateGame extends CookMove {
  PlateGame(super.spec, {super.guided})
    : items = spec.items.isNotEmpty ? spec.items : List.filled(spec.count, spec.food) {
    logic = PlateLogic(targets: _spots(items.length), snap: guided ? 70 : 40);
  }

  static const Offset plateCenter = Offset(0, -70);
  static const double trayY = 270;

  final List<FoodId> items;
  late final PlateLogic logic;

  int? _held;
  Offset? _heldAt;

  static List<Offset> _spots(int n) {
    if (n == 1) return [plateCenter];
    final r = n <= 4 ? 70.0 : 100.0;
    return [for (var i = 0; i < n; i++) plateCenter + Offset(cos(i / n * 2 * pi - pi / 2) * r, sin(i / n * 2 * pi - pi / 2) * r)];
  }

  @override
  void onGuided() => logic.snap = 70;

  Offset trayPos(int i) => Offset((i - (items.length - 1) / 2) * min(70, 380 / items.length), trayY);

  /// Drops item [i] at [at]: it stays if close to its spot, else springs back.
  void dropItem(int i, Offset at) {
    if (isDone || logic.placed[i] != null) return;
    if (logic.drop(i, at)) {
      buzz();
      if (logic.done) finish(Graded(logic.grade));
    } else {
      tried();
    }
  }

  @override
  void onStrokeStart(Vector2 p) {
    for (var i = 0; i < items.length; i++) {
      if (logic.placed[i] == null && (trayPos(i) - p.toOffset()).distance < 34) {
        _held = i;
        _heldAt = p.toOffset();
        return;
      }
    }
  }

  @override
  void onStroke(Vector2 p) {
    if (_held != null) _heldAt = p.toOffset();
  }

  @override
  void onStrokeEnd() {
    final i = _held, at = _heldAt;
    _held = null;
    _heldAt = null;
    if (i != null && at != null) dropItem(i, at);
  }

  @override
  void paint(Canvas c) {
    drawRound(c, plateCenter, 170, const Color(0xFFFFFFFF), rim: const Color(0xFFE2D6C4));
    // Faint spots show where things go; a guided try makes them clear.
    for (var i = 0; i < items.length; i++) {
      if (logic.placed[i] != null) continue;
      c.drawCircle(
        logic.targets[i],
        guided ? 34 : 28,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = guided ? 4 : 2
          ..color = guided ? const Color(0xCC4E9A4B) : const Color(0x44000000),
      );
    }
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-200, trayY - 44, 200, trayY + 44), const Radius.circular(22)), Paint()..color = const Color(0x55FFFFFF));
    for (var i = 0; i < items.length; i++) {
      final at = logic.placed[i] ?? (i == _held ? _heldAt! : trayPos(i));
      drawFoodPiece(c, items[i], at, 26);
    }
  }
}

/// A small round piece of [f], for trays and plates.
void drawFoodPiece(Canvas c, FoodId f, Offset at, double r) {
  c.drawCircle(at.translate(0, 3), r, Paint()..color = const Color(0x33000000));
  c.drawCircle(at, r, Paint()..color = foodColor(f));
  c.drawCircle(at.translate(-r * 0.3, -r * 0.3), r * 0.25, Paint()..color = const Color(0x55FFFFFF));
}
