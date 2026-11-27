import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Tracing a knot along a path of points, in order.
class TieLogic {
  TieLogic({required this.path, this.tolerance = 26});

  final List<Offset> path;
  double tolerance;

  /// Index of the next point to reach.
  int next = 0;
  int _on = 0;
  int _off = 0;

  bool get done => next >= path.length;
  double get progress => next / path.length;

  void trace(Offset p) {
    if (done) return;
    if ((p - path[next]).distance <= tolerance) {
      next++;
      _on++;
      return;
    }
    // Close to where you've been or where you're going still counts as on.
    final near = path.sublist(max(0, next - 1), min(path.length, next + 1)).any((q) => (p - q).distance <= tolerance * 1.5);
    near ? _on++ : _off++;
  }

  void reset() {
    next = 0;
    _on = 0;
    _off = 0;
  }

  int get grade {
    final total = _on + _off;
    final share = total == 0 ? 0 : _off / total;
    if (share <= 0.1) return 3;
    if (share <= 0.3) return 2;
    return 1;
  }
}

/// Tie: trace the knot in one stroke without lifting your finger.
class TieGame extends CookMove {
  TieGame(super.spec, {super.guided}) : logic = TieLogic(path: knotPath(), tolerance: guided ? 40 : 26);

  final TieLogic logic;

  /// A pandan knot: up from the left, one loop around, and out to the right.
  static List<Offset> knotPath() {
    final out = <Offset>[];
    for (var i = 0; i <= 6; i++) {
      out.add(Offset(-140 + i * 18.0, 120 - i * 25.0));
    }
    const c = Offset(0, -60);
    final start = (out.last - c).direction;
    for (var i = 1; i <= 24; i++) {
      final a = start + i / 24 * 2 * pi;
      out.add(c + Offset(cos(a), sin(a)) * 90);
    }
    final last = out.last;
    for (var i = 1; i <= 8; i++) {
      out.add(Offset.lerp(last, const Offset(150, 120), i / 8)!);
    }
    return out;
  }

  @override
  void onGuided() => logic.tolerance = 40;

  /// Traces [points] as one stroke (finger down, along, up).
  void traceStroke(List<Offset> points) {
    pointerDown(99, Vector2(points.first.dx, points.first.dy));
    for (final p in points.skip(1)) {
      pointerMove(99, Vector2(p.dx, p.dy));
    }
    pointerUp(99);
  }

  @override
  void onStrokeStart(Vector2 p) {
    // A guided try keeps its place, so the knot can be done in pieces.
    if (!guided) logic.reset();
    logic.trace(p.toOffset());
  }

  @override
  void onStroke(Vector2 p) {
    if (isDone) return;
    logic.trace(p.toOffset());
    if (logic.done) finish(Graded(logic.grade));
  }

  @override
  void onStrokeEnd() {
    if (!isDone && logic.next > 0 && !guided) {
      tried();
      logic.reset();
    }
  }

  @override
  void paint(Canvas c) {
    final path = logic.path;
    // The whole knot, faint; brighter on a guided try.
    for (var i = 1; i < path.length; i++) {
      drawDashed(c, path[i - 1], path[i], color: guided ? const Color(0xFF4E9A4B) : const Color(0x66FFFFFF), width: guided ? 5 : 3, dash: 6);
    }
    // The leaf follows what you've traced.
    final leaf = Paint()
      ..color = foodColor(spec.food)
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    if (logic.next > 1) {
      final p = Path()..moveTo(path.first.dx, path.first.dy);
      for (final q in path.take(logic.next).skip(1)) {
        p.lineTo(q.dx, q.dy);
      }
      c.drawPath(p, leaf);
    }
    final target = logic.done ? path.last : path[logic.next];
    c.drawCircle(target, 14 + sin(time * 5) * 3, Paint()..color = const Color(0xCCFFFFFF));
    if (logic.next == 0) drawLabel(c, 'Start here', path.first.translate(0, 34), size: 15);
    drawLabel(c, guided ? 'Follow the green line. You can lift and carry on.' : 'Trace the knot without lifting your finger', const Offset(0, 230), size: 15);
  }
}
