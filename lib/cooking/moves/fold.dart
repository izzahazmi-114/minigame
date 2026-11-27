import 'dart:ui';

import 'package:flame/components.dart';

import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Folding the four flaps of a sheet (0 top, 1 right, 2 bottom, 3 left) in
/// the right order. A wrong flap springs back open.
class FoldLogic {
  FoldLogic({required this.order});

  final List<int> order;
  int step = 0;
  int wrong = 0;

  bool get done => step >= order.length;
  bool isFolded(int flap) => order.take(step).contains(flap);

  bool foldFlap(int flap) {
    if (done) return false;
    if (flap != order[step]) {
      wrong++;
      return false;
    }
    step++;
    return true;
  }

  int get grade {
    if (wrong == 0) return 3;
    if (wrong <= 2) return 2;
    return 1;
  }
}

/// Fold / wrap: drag each flap over to the middle, in Nenek's order.
class FoldGame extends CookMove {
  FoldGame(super.spec, {super.guided}) : logic = FoldLogic(order: defaultOrder);

  /// Left, right, top, bottom: how a roti or a parcel is folded.
  static const List<int> defaultOrder = [3, 1, 0, 2];
  static const Offset center = Offset(0, -30);
  static const double half = 140;

  final FoldLogic logic;
  int? _dragging;
  Offset? _from;
  double _shake = 9;
  int? _shaken;

  static Offset flapPos(int flap) => center + switch (flap) {
    0 => const Offset(0, -half),
    1 => const Offset(half, 0),
    2 => const Offset(0, half),
    _ => const Offset(-half, 0),
  };

  void foldFlap(int flap) {
    if (isDone || logic.isFolded(flap)) return;
    if (logic.foldFlap(flap)) {
      buzz();
      if (logic.done) finish(Graded(logic.grade));
    } else {
      _shaken = flap;
      _shake = 0;
      tried();
    }
  }

  @override
  void onStrokeStart(Vector2 p) {
    for (var f = 0; f < 4; f++) {
      if (!logic.isFolded(f) && (flapPos(f) - p.toOffset()).distance < 60) {
        _dragging = f;
        _from = p.toOffset();
        return;
      }
    }
  }

  Offset? _to;

  @override
  void onStroke(Vector2 p) => _to = p.toOffset();

  @override
  void onStrokeEnd() {
    final f = _dragging, from = _from, to = _to;
    _dragging = null;
    _from = null;
    _to = null;
    if (f == null || from == null || to == null) return;
    // It counts when the flap is pulled most of the way to the middle.
    if ((to - center).distance < (from - center).distance - 70) foldFlap(f);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _shake += dt;
  }

  @override
  void paint(Canvas c) {
    final sheet = Rect.fromCenter(center: center, width: half * 2, height: half * 2);
    final color = foodColor(spec.food);
    final edge = Color.lerp(color, const Color(0xFF000000), 0.25)!;
    c.drawRect(sheet.shift(const Offset(0, 6)), Paint()..color = const Color(0x22000000));
    c.drawRect(sheet, Paint()..color = color);
    // Folded flaps lie over the middle, darker so the layers show.
    for (final f in logic.order.take(logic.step)) {
      final r = switch (f) {
        0 => Rect.fromLTWH(sheet.left, sheet.top, sheet.width, half),
        1 => Rect.fromLTWH(center.dx, sheet.top, half, sheet.height),
        2 => Rect.fromLTWH(sheet.left, center.dy, sheet.width, half),
        _ => Rect.fromLTWH(sheet.left, sheet.top, half, sheet.height),
      };
      final shrink = 0.5 + logic.step * 0.1;
      c.drawRect(Rect.fromCenter(center: Offset.lerp(r.center, center, 0.5)!, width: r.width * shrink, height: r.height * shrink), Paint()..color = edge.withValues(alpha: 0.55));
    }
    // Handles on the flaps still open; a wrong one wobbles.
    for (var f = 0; f < 4; f++) {
      if (logic.isFolded(f)) continue;
      var at = flapPos(f);
      if (f == _shaken && _shake < 0.4) at = at.translate((1 - _shake / 0.4) * 8 * (_shake * 60 % 2 < 1 ? 1 : -1), 0);
      final next = !logic.done && f == logic.order[logic.step];
      c.drawCircle(at, 20, Paint()..color = guided && next ? const Color(0xFF4E9A4B) : const Color(0xAAFFFFFF));
      if (guided && next) drawDashed(c, at, Offset.lerp(at, center, 0.7)!, color: const Color(0xFF4E9A4B), width: 5);
    }
    drawLabel(c, guided ? 'Pull the green flap to the middle' : 'Pull each flap to the middle', const Offset(0, 230), size: 15);
  }
}
