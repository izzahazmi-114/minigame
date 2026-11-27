import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

class DoughBall {
  DoughBall(this.size);

  /// 0–1: how big a pinch it was.
  final double size;

  /// 0–1: how round it's been rolled.
  double roundness = 0;
}

/// Pinching dough into balls and rolling each one round.
class RollBallsLogic {
  RollBallsLogic({required this.count});

  /// Full circles of the finger to make a ball perfectly round.
  static const double turnsToRound = 3;

  /// How round a ball must be before the next can be pinched.
  static const double readyToMoveOn = 0.4;
  static const double roundEnough = 0.7;

  final int count;
  final List<DoughBall> balls = [];

  DoughBall? get current => balls.isEmpty ? null : balls.last;

  bool get done => balls.length == count && current!.roundness >= roundEnough;

  /// Pinches off a new ball. Refused once all are made, or while the
  /// current one is still a lump.
  bool pinch(double size) {
    final c = current;
    if (balls.length >= count || (c != null && c.roundness < readyToMoveOn)) return false;
    balls.add(DoughBall(size.clamp(0.0, 1.0)));
    return true;
  }

  void roll(double turns) {
    final c = current;
    if (c == null) return;
    c.roundness = min(1, c.roundness + turns / turnsToRound);
  }

  int get grade {
    if (balls.isEmpty) return 1;
    final sizes = balls.map((b) => b.size).toList();
    final mean = sizes.reduce((a, b) => a + b) / sizes.length;
    final sd = sqrt(sizes.map((s) => (s - mean) * (s - mean)).reduce((a, b) => a + b) / sizes.length);
    var g = sd <= 0.06
        ? 3
        : sd <= 0.12
        ? 2
        : 1;
    if (balls.any((b) => b.roundness < roundEnough)) g--;
    return max(1, g);
  }
}

/// Roll balls: hold the dough to pinch a piece (longer = bigger), then
/// circle your finger on it until it's round.
class RollBallsGame extends CookMove {
  RollBallsGame(super.spec, {super.guided}) : logic = RollBallsLogic(count: spec.count > 1 ? spec.count : 6);

  static const Offset lump = Offset(0, -200);
  static const Offset workSpot = Offset(0, 30);

  /// Seconds of holding for a full-size pinch.
  static const double holdForFull = 1.2;

  final RollBallsLogic logic;

  double? _holdStart;
  Offset? _lastRoll;

  void pinchBall(double size) {
    if (isDone) return;
    if (logic.pinch(size)) {
      buzz();
    } else {
      tried();
    }
  }

  void rollBall(double turns) {
    if (isDone) return;
    logic.roll(turns);
    if (logic.done) finish(Graded(logic.grade));
  }

  bool _onLump(Vector2 p) => (p.toOffset() - lump).distance < 80;

  /// Touch-down starts the pinch at once, even if the finger never moves
  /// (a still finger is a tap, not a drag).
  @override
  void onTapDown(TapDownEvent event) {
    if (!isDone && _onLump(camera.globalToLocal(event.canvasPosition))) _holdStart = time;
  }

  @override
  void onTap(Vector2 p) => _endPinch();

  void _endPinch() {
    final start = _holdStart;
    _holdStart = null;
    if (start != null) pinchBall(((time - start) / holdForFull).clamp(0.15, 1.0));
  }

  @override
  void onStrokeStart(Vector2 p) {
    final at = p.toOffset();
    if (_onLump(p)) {
      _holdStart ??= time;
    } else if (logic.current != null && (at - workSpot).distance < 120) {
      _lastRoll = at;
    }
  }

  @override
  void onStroke(Vector2 p) {
    final last = _lastRoll;
    if (last == null) return;
    final at = p.toOffset();
    final a = last - workSpot, b = at - workSpot;
    if (a.distance > 10 && b.distance > 10) {
      var d = b.direction - a.direction;
      while (d > pi) {
        d -= 2 * pi;
      }
      while (d < -pi) {
        d += 2 * pi;
      }
      rollBall(d.abs() / (2 * pi));
    }
    _lastRoll = at;
  }

  @override
  void onStrokeEnd() {
    _lastRoll = null;
    _endPinch();
  }

  @override
  void paint(Canvas c) {
    final color = foodColor(spec.food);
    // The big lump of dough to pinch from.
    final left = 1 - logic.balls.length / logic.count;
    c.drawOval(Rect.fromCenter(center: lump, width: 80 + 120 * left, height: 60 + 70 * left), Paint()..color = color);
    // Holding shows the pinch growing.
    final hold = _holdStart;
    if (hold != null) {
      final s = ((time - hold) / holdForFull).clamp(0.15, 1.0);
      c.drawCircle(lump.translate(0, 70), 14 + 26 * s, Paint()..color = color.withValues(alpha: 0.8));
    }
    if (guided) {
      c.drawCircle(
        lump.translate(0, 70),
        14 + 26 * 0.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xCC4E9A4B),
      );
      drawLabel(c, 'Hold until it fills the ring', lump.translate(0, 120), size: 14);
    }

    // The ball being rolled: lumpy at first, round at the end.
    final cur = logic.current;
    if (cur != null) {
      final r = 20 + 30 * cur.size;
      final path = Path();
      for (var i = 0; i <= 24; i++) {
        final a = i / 24 * 2 * pi;
        final bump = 1 + (1 - cur.roundness) * 0.18 * sin(a * 5 + cur.size * 10);
        final pt = workSpot + Offset(cos(a), sin(a)) * r * bump;
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      c.drawPath(path..close(), Paint()..color = color);
      if (guided && cur.roundness < 1) {
        c.drawCircle(
          workSpot,
          r + 34,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xCCFFFFFF),
        );
      }
    }

    // Finished balls on the tray.
    final done = cur == null ? logic.balls : logic.balls.sublist(0, logic.balls.length - 1);
    for (var i = 0; i < done.length; i++) {
      final at = Offset((i - (logic.count - 1) / 2) * 52, 250);
      c.drawCircle(at, 14 + 12 * done[i].size, Paint()..color = color);
    }
    drawLabel(c, '${logic.balls.length} / ${logic.count}', const Offset(0, 310), size: 16);
  }
}
