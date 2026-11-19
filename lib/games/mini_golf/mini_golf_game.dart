import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'golf_logic.dart';

/// How one finished hole went, for the scorecard.
typedef HoleResult = ({int par, int strokes, bool sunk, int points});

/// Mini Golf Doodle: drag back to aim and set the power, release to putt.
/// Each hole is a short sketched course with walls and bouncers.
class MiniGolfGame extends FlameGame with DragCallbacks, MiniGame<World> {
  MiniGolfGame({List<Hole>? course}) : golf = MiniGolf(course: course);

  static final Vector2 viewSize = Vector2(420, 760);

  /// Pause after a hole ends before the next one starts.
  static const double holeEndTime = 1.4;

  final MiniGolf golf;
  final ValueNotifier<String> status = ValueNotifier('');

  Vector2? dragStart;
  Vector2? dragNow;

  /// Time since the hole ended (sunk or out of strokes), or null.
  double? holeEnded;
  String banner = '';

  /// Time since the current hole started, for its intro card.
  double holeAge = 0;

  /// Finished holes so far this round.
  final List<HoleResult> card = [];

  /// Where the ball went on the latest shot, so the player can adjust.
  final List<Vector2> trail = [];

  @override
  String get scoreKey => 'mini_golf';

  @override
  Color backgroundColor() => const Color(0xFFFBF8EF);

  /// The current pull from drag start to finger, or null when not aiming.
  Vector2? get pull {
    final a = dragStart, b = dragNow;
    return a == null || b == null ? null : b - a;
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(CourseView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    card.clear();
    _beginHole(0);
  }

  void _beginHole(int i) {
    golf.startHole(i);
    holeEnded = null;
    holeAge = 0;
    trail.clear();
    dragStart = dragNow = null;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Hole ${golf.holeIndex + 1}/${golf.course.length} · Par ${golf.hole.par} · Strokes ${golf.strokes}';
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (isGameOver.value || paused || !golf.canShoot || holeEnded != null) return;
    dragStart = camera.globalToLocal(event.canvasPosition);
    dragNow = dragStart!.clone();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (dragStart == null) return;
    dragNow = camera.globalToLocal(event.canvasEndPosition);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    final p = pull;
    dragStart = dragNow = null;
    if (p == null || isGameOver.value || paused) return;
    if (golf.shoot(p)) {
      trail
        ..clear()
        ..add(golf.ball.clone());
      buzz();
      sfx(Sfx.hit);
      _updateStatus();
    }
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    dragStart = dragNow = null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    holeAge += dt;

    final ended = holeEnded;
    if (ended != null) {
      holeEnded = ended + dt;
      if (holeEnded! >= holeEndTime) {
        if (golf.isLastHole) {
          endGame();
        } else {
          _beginHole(golf.holeIndex + 1);
        }
      }
      return;
    }

    final wasSunk = golf.sunk;
    final splashes = golf.splashes;
    final hits = golf.step(min(dt, 1 / 30));
    if (golf.splashes > splashes) {
      final at = trail.isNotEmpty ? trail.last : golf.ball.clone();
      world.add(Burst(at: at, color: const Color(0xFF4FA3E0), count: 18, speed: 140, size: 4));
      world.add(FloatingText('Splash! +${MiniGolf.waterPenalty}', at: at - Vector2(0, 20), color: const Color(0xFF2E86DE), fontSize: 22));
      shake(4);
      buzz();
      sfx(Sfx.splash);
      trail.clear();
      _updateStatus();
    }
    for (final b in hits) {
      world.add(Burst(at: b.center.clone(), color: const Color(0xFFE5404F), count: 6, speed: 90, size: 3, life: 0.35));
      shake(3);
      buzz();
      sfx(Sfx.bounce);
    }
    if (golf.moving && trail.isNotEmpty && trail.last.distanceTo(golf.ball) > 10) {
      trail.add(golf.ball.clone());
    }

    if (golf.sunk && !wasSunk) {
      addScore(golf.holePoints);
      banner = _nameFor(golf.strokes, golf.hole.par);
      world.add(Burst(at: golf.hole.cup.clone(), color: const Color(0xFF2E86DE), count: 24, speed: 180, size: 4));
      if (golf.holePoints > 0) {
        world.add(FloatingText('+${golf.holePoints}', at: golf.hole.cup - Vector2(0, 24), color: const Color(0xFF2E86DE), fontSize: 26));
      }
      buzz(heavy: golf.strokes <= golf.hole.par);
      sfx(golf.strokes <= golf.hole.par ? Sfx.cheer : Sfx.ding);
      _record();
      holeEnded = 0;
    } else if (golf.outOfStrokes) {
      banner = 'Out of strokes';
      sfx(Sfx.error);
      _record();
      holeEnded = 0;
    }
  }

  void _record() {
    card.add((par: golf.hole.par, strokes: golf.strokes, sunk: golf.sunk, points: golf.holePoints));
  }

  static String _nameFor(int strokes, int par) {
    if (strokes == 1) return 'Hole in one!';
    return switch (strokes - par) {
      <= -2 => 'Eagle!',
      -1 => 'Birdie!',
      0 => 'Par',
      1 => 'Bogey',
      _ => '+${strokes - par}',
    };
  }
}

/// Draws the course like a pencil sketch on notebook paper.
class CourseView extends Component with HasGameReference<MiniGolfGame> {
  static const Color _pencil = Color(0xFF3A3A44);
  static const Color _paperLine = Color(0xFFBFD7EA);
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final golf = g.golf;
    final hole = golf.hole;
    final view = g.camera.visibleWorldRect;

    _drawPaper(canvas, view);
    for (final p in hole.patches) {
      _drawPatch(canvas, p);
    }

    // Cup and flag.
    final cup = hole.cup.toOffset();
    canvas.drawCircle(cup, MiniGolf.cupRadius + 3, Paint()..color = const Color(0xFFD8E9C9));
    canvas.drawCircle(cup, MiniGolf.cupRadius, Paint()..color = const Color(0xFF22222A));
    if (!golf.sunk) {
      final wave = sin(_time * 5) * 3;
      canvas.drawLine(cup, cup.translate(0, -46), _stroke(_pencil, 2));
      final flag = Path()
        ..moveTo(cup.dx, cup.dy - 46)
        ..quadraticBezierTo(cup.dx + 14, cup.dy - 44 + wave, cup.dx + 26, cup.dy - 38)
        ..lineTo(cup.dx, cup.dy - 30)
        ..close();
      canvas.drawPath(flag, Paint()..color = const Color(0xFFE5404F));
      canvas.drawPath(flag, _stroke(_pencil, 1.4));
    }

    // Tee mark.
    canvas.drawLine(hole.tee.toOffset().translate(-8, 0), hole.tee.toOffset().translate(8, 0), _stroke(const Color(0xFF9A9AA6), 2));

    for (var i = 0; i < hole.walls.length; i++) {
      _sketchLine(canvas, hole.walls[i].a, hole.walls[i].b, i);
    }

    for (final b in hole.bouncers) {
      final boing = b.sinceHit < 0.25 ? sin(b.sinceHit / 0.25 * pi) * 5 : 0.0;
      final c = b.center.toOffset();
      canvas.drawCircle(c, b.radius + boing, Paint()..color = const Color(0xFFFFC4C9));
      for (var k = 0; k < 2; k++) {
        canvas.drawCircle(c.translate(k * 1.2 - 0.6, k * -1.0 + 0.5), b.radius + boing - k * 1.5, _stroke(_pencil, 1.6));
      }
      canvas.drawCircle(c, (b.radius + boing) * 0.45, _stroke(const Color(0xFFE5404F), 2));
    }

    for (final sp in hole.spinners) {
      _drawSpinner(canvas, sp, golf.time);
    }

    _drawTrail(canvas);
    _drawAim(canvas);

    if (!golf.sunk) {
      final ball = golf.ball.toOffset();
      canvas.drawCircle(ball.translate(2, 3), MiniGolf.ballRadius, Paint()..color = const Color(0x22000000));
      canvas.drawCircle(ball, MiniGolf.ballRadius, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(ball, MiniGolf.ballRadius, _stroke(_pencil, 2));
      if (golf.canShoot && g.dragStart == null && !g.isGameOver.value) {
        final pulse = 4 + sin(_time * 4) * 2;
        canvas.drawCircle(ball, MiniGolf.ballRadius + pulse + 4, _stroke(const Color(0x553A3A44), 1.2));
      }
    }

    if (g.holeEnded != null) {
      _text(canvas, g.banner, const Offset(0, -10), 34);
    } else if (g.holeAge < 1.6) {
      _drawHoleCard(canvas, g.holeAge);
    }
  }

  /// A faint pencil line along the latest shot.
  void _drawTrail(Canvas canvas) {
    final pts = game.trail;
    if (pts.length < 2) return;
    final paint = _stroke(const Color(0x553A3A44), 1.6)..strokeCap = StrokeCap.round;
    for (var i = 0; i < pts.length - 1; i += 2) {
      canvas.drawLine(pts[i].toOffset(), pts[i + 1].toOffset(), paint);
    }
  }

  /// "Hole 3 · Par 3" scribbled on a sticky note that slides in and out.
  void _drawHoleCard(Canvas canvas, double age) {
    final inT = Curves.easeOutBack.transform((age / 0.35).clamp(0.0, 1.0));
    final outT = Curves.easeIn.transform(((age - 1.2) / 0.4).clamp(0.0, 1.0));
    final y = -40 - 300 * (1 - inT) - 400 * outT;
    final golf = game.golf;
    canvas.save();
    canvas.translate(0, y);
    canvas.rotate(-0.04);
    final note = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 210, height: 110), const Radius.circular(6));
    canvas.drawRRect(note.shift(const Offset(4, 6)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(note, Paint()..color = const Color(0xFFFFF3A3));
    canvas.drawRRect(note, _stroke(_pencil, 1.6));
    canvas.drawRect(Rect.fromCenter(center: const Offset(0, -55), width: 60, height: 16), Paint()..color = const Color(0x99BFD7EA));
    final name = golf.hole.name;
    _text(canvas, 'Hole ${golf.holeIndex + 1}', Offset(0, name.isEmpty ? -16 : -24), 36);
    if (name.isNotEmpty) _text(canvas, name, const Offset(0, 8), 16);
    _text(canvas, 'Par ${golf.hole.par}', Offset(0, name.isEmpty ? 26 : 32), name.isEmpty ? 22 : 18);
    canvas.restore();
  }

  /// Sand as a speckled patch; water as pale blue with moving ripples.
  void _drawPatch(Canvas canvas, Patch p) {
    final r = Rect.fromLTRB(p.left, p.top, p.right, p.bottom);
    final shape = RRect.fromRectAndRadius(r, const Radius.circular(10));
    if (p.ground == Ground.sand) {
      canvas.drawRRect(shape, Paint()..color = const Color(0xFFF3E2B3));
      final rng = Random(p.left.toInt() * 13 + p.top.toInt());
      final dot = Paint()..color = const Color(0xFFC9A96A);
      final count = (r.width * r.height / 260).round();
      for (var i = 0; i < count; i++) {
        canvas.drawCircle(Offset(r.left + rng.nextDouble() * r.width, r.top + rng.nextDouble() * r.height), 1.1, dot);
      }
      canvas.drawRRect(shape, _stroke(const Color(0xFFB08D4F), 1.6));
    } else {
      canvas.drawRRect(shape, Paint()..color = const Color(0xFFBFE1F7));
      canvas.save();
      canvas.clipRRect(shape);
      final wave = _stroke(const Color(0xFF6BB3E3), 1.4);
      for (var y = r.top + 10; y < r.bottom; y += 14) {
        final path = Path()..moveTo(r.left, y);
        for (var x = r.left; x <= r.right; x += 8) {
          path.lineTo(x, y + sin(x * 0.08 + _time * 2 + y) * 2.5);
        }
        canvas.drawPath(path, wave);
      }
      canvas.restore();
      canvas.drawRRect(shape, _stroke(const Color(0xFF2E86DE), 1.6));
    }
  }

  /// A windmill-style wooden blade on a hub.
  void _drawSpinner(Canvas canvas, Spinner sp, double t) {
    final (a, b) = sp.endsAt(t);
    final shadow = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = MiniGolf.barThickness * 2 + 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a.toOffset().translate(2, 3), b.toOffset().translate(2, 3), shadow);
    canvas.drawLine(a.toOffset(), b.toOffset(), Paint()
      ..color = const Color(0xFFD7A86E)
      ..strokeWidth = MiniGolf.barThickness * 2
      ..strokeCap = StrokeCap.round);
    _sketchLine(canvas, a, b, sp.center.y.toInt());
    final c = sp.center.toOffset();
    canvas.drawCircle(c, 9, Paint()..color = const Color(0xFFE5404F));
    canvas.drawCircle(c, 9, _stroke(_pencil, 1.8));
    canvas.drawCircle(c, 3, Paint()..color = _pencil);
  }

  void _drawPaper(Canvas canvas, Rect view) {
    final line = _stroke(_paperLine, 1);
    for (var y = (view.top / 28).floor() * 28.0; y < view.bottom; y += 28) {
      canvas.drawLine(Offset(view.left, y), Offset(view.right, y), line);
    }
    final margin = view.left + 34;
    canvas.drawLine(Offset(margin, view.top), Offset(margin, view.bottom), _stroke(const Color(0x66E5404F), 1.5));
  }

  void _drawAim(Canvas canvas) {
    final p = game.pull;
    final golf = game.golf;
    if (p == null || !golf.canShoot) return;
    final shot = MiniGolf.shotFor(-p);
    final power = shot.length / MiniGolf.maxShotSpeed;
    if (power < 0.02) return;
    final ball = golf.ball;
    final dir = shot.normalized();

    // Rubber band behind the ball.
    final back = ball - dir * (power * 50);
    canvas.drawLine(ball.toOffset(), back.toOffset(), _stroke(const Color(0x883A3A44), 3));

    // Dotted guide in the shot direction, longer for harder shots.
    final dots = Paint()..color = Color.lerp(const Color(0xFF3FA34D), const Color(0xFFE5404F), power)!;
    final length = 40 + power * 200;
    for (var t = 18.0; t < length; t += 14) {
      canvas.drawCircle((ball + dir * t).toOffset(), 2.6, dots);
    }
    final tip = ball + dir * length;
    final side = Vector2(-dir.y, dir.x);
    final head = Path()
      ..moveTo(tip.x + dir.x * 10, tip.y + dir.y * 10)
      ..lineTo(tip.x + side.x * 7, tip.y + side.y * 7)
      ..lineTo(tip.x - side.x * 7, tip.y - side.y * 7)
      ..close();
    canvas.drawPath(head, dots);

    // Power meter under the ball.
    final meter = Rect.fromLTWH(ball.x - 30, ball.y + 20, 60, 8);
    canvas.drawRect(meter, _stroke(_pencil, 1.4));
    canvas.drawRect(Rect.fromLTWH(meter.left, meter.top, meter.width * power, meter.height), dots);
  }

  /// A wobbly pencil line drawn twice, the same way every frame.
  void _sketchLine(Canvas canvas, Vector2 a, Vector2 b, int seed) {
    final rng = Random(seed * 31 + a.x.toInt() * 7 + b.y.toInt());
    final paint = _stroke(_pencil, 2.4)..strokeCap = StrokeCap.round;
    final d = b - a;
    final n = Vector2(-d.y, d.x)..normalize();
    for (var pass = 0; pass < 2; pass++) {
      final path = Path()..moveTo(a.x + rng.nextDouble() * 2 - 1, a.y + rng.nextDouble() * 2 - 1);
      final mid = a + d * 0.5 + n * (rng.nextDouble() * 4 - 2);
      path.quadraticBezierTo(mid.x, mid.y, b.x + rng.nextDouble() * 2 - 1, b.y + rng.nextDouble() * 2 - 1);
      canvas.drawPath(path, paint..strokeWidth = pass == 0 ? 2.6 : 1.4);
    }
  }

  void _text(Canvas canvas, String text, Offset center, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: _pencil, fontSize: size, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;
}
