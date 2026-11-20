import 'dart:math';

import 'package:flame/components.dart' hide Vector2;
import 'package:flame/events.dart';
import 'package:flame/game.dart' hide Vector2;
import 'package:flame_forge2d/flame_forge2d.dart' show Vector2, initializeForge2D;
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'bridge_levels.dart';
import 'bridge_logic.dart';

/// Draw the Bridge: draw lines that stay put, then press Go and watch the
/// car drive across. Get it to the flag without falling or hitting spikes.
class DrawBridgeGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  DrawBridgeGame({List<BridgeLevel>? levels}) : levels = levels ?? bridgeLevels;

  static final Vector2 viewSize = Vector2(420, 760);
  static const double scale = 38;
  static const double offsetY = -60;
  static const double buttonY = 332;

  static const List<String> buttonLabels = ['Undo', 'Clear', 'Hint', 'GO!'];
  static Offset buttonAt(int i) => Offset(-150 + i * 100.0, buttonY);

  final List<BridgeLevel> levels;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 0;
  BridgePuzzle? puzzle;
  int totalStars = 0;
  int solvedCount = 0;
  bool hinted = false;
  double hintTime = 0;
  double? _endTimer;
  String banner = '';
  double _acc = 0;
  double time = 0;

  @override
  String get scoreKey => 'draw_bridge';

  @override
  Color backgroundColor() => const Color(0xFFBFE6FF);

  static Offset toPx(Vector2 m) => Offset(m.x * scale, m.y * scale + offsetY);
  static Vector2 toM(Offset p) => Vector2(p.dx / scale, (p.dy - offsetY) / scale);

  BridgePuzzle get p => puzzle!;

  @override
  Future<void> onLoad() async {
    await initializeForge2D();
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(BridgeView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 0;
    totalStars = 0;
    solvedCount = 0;
    _open();
  }

  void _open() {
    puzzle?.dispose();
    puzzle = BridgePuzzle(levels[level]);
    hinted = false;
    hintTime = 0;
    _endTimer = null;
    banner = '';
    _status();
  }

  void _status() {
    final l = levels[level];
    status.value = switch (p.state) {
      BridgeState.drawing => 'Level ${level + 1}/${levels.length} · ${l.name} · Draw, then GO!',
      BridgeState.driving => 'Go go go!',
      BridgeState.won => 'Made it! ${'★' * p.stars}',
      BridgeState.crashed => '${p.crashReason} Fix your bridge and try again',
    };
  }

  @override
  void onRemove() {
    puzzle?.dispose();
    super.onRemove();
  }

  // ---- Input ----

  Offset _local(Vector2 canvasPos) {
    final v = camera.globalToLocal(canvasPos);
    return Offset(v.x, v.y);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || isGameOver.value) return;
    final at = _local(event.canvasPosition);
    for (var i = 0; i < buttonLabels.length; i++) {
      final b = buttonAt(i);
      if ((at - b).dx.abs() < 46 && (at - b).dy.abs() < 24) {
        press(i);
        return;
      }
    }
  }

  void press(int i) {
    if (p.state == BridgeState.crashed) {
      // Any button after a crash puts the car back first.
      p.reset();
      _status();
      if (i == 3) return;
    }
    if (p.state != BridgeState.drawing) return;
    buzz();
    switch (i) {
      case 0:
        if (p.undo()) sfx(Sfx.whoosh, volume: 0.5);
      case 1:
        if (p.strokes.isNotEmpty) {
          p.reset(keepInk: false);
          sfx(Sfx.whoosh, volume: 0.5);
        }
      case 2:
        hinted = true;
        hintTime = 3.5;
        sfx(Sfx.powerup, volume: 0.5);
      case 3:
        p.go();
        sfx(Sfx.swing);
    }
    _status();
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (paused || puzzle == null) return;
    final at = _local(event.canvasPosition);
    if (at.dy > buttonY - 40) return;
    if (p.state == BridgeState.crashed) p.reset();
    if (p.beginStroke(toM(at))) sfx(Sfx.tap, volume: 0.3);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (puzzle == null || p.drawing.isEmpty) return;
    p.extendStroke(toM(_local(event.canvasEndPosition)));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (puzzle == null) return;
    if (p.endStroke()) sfx(Sfx.place, volume: 0.6);
    _status();
  }

  // ---- Clock ----

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value || puzzle == null) return;
    if (hintTime > 0) hintTime -= dt;

    final before = p.state;
    _acc += min(dt, 0.1);
    while (_acc >= 1 / 60) {
      _acc -= 1 / 60;
      p.step(1 / 60);
    }
    if (p.state != before) {
      _status();
      if (p.state == BridgeState.won) _won();
      if (p.state == BridgeState.crashed) {
        sfx(Sfx.crash);
        shake(8);
        buzz(heavy: true);
      }
    }

    final e = _endTimer;
    if (e != null) {
      _endTimer = e + dt;
      if (_endTimer! > 2.0) {
        if (level >= levels.length - 1) {
          endGame();
        } else {
          level++;
          _open();
        }
      }
    }
  }

  void _won() {
    final stars = hinted ? min(2, p.stars) : p.stars;
    totalStars += stars;
    solvedCount++;
    final pts = stars * 100;
    addScore(pts);
    sfx(Sfx.win);
    buzz(heavy: true);
    banner = '${'★' * stars}${'☆' * (3 - stars)}';
    final at = toPx(p.car.position);
    world.add(Burst(at: Vector2(at.dx, at.dy), color: const Color(0xFFFFC93C), count: 30, speed: 200));
    world.add(FloatingText('+$pts', at: Vector2(at.dx, at.dy - 40), color: const Color(0xFFFF8F00), fontSize: 30, rise: 50, life: 1.4));
    _endTimer = 0;
  }
}

class BridgeView extends Component with HasGameReference<DrawBridgeGame> {
  static const Color ink = Color(0xFF1E3A8A);
  static const Color earth = Color(0xFF8D6E4A);
  static const Color grass = Color(0xFF5DBB63);

  Offset px(Vector2 m) => DrawBridgeGame.toPx(m);

  @override
  void render(Canvas canvas) {
    final g = game;
    final pz = g.puzzle;
    if (pz == null) return;
    final l = pz.level;

    // Sky and hills.
    canvas.drawRect(const Rect.fromLTRB(-260, -400, 260, 400), Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8FD3FF), Color(0xFFE9F7FF)]).createShader(const Rect.fromLTRB(-260, -400, 260, 400)));
    for (var k = 0; k < 3; k++) {
      canvas.drawCircle(Offset(-160 + k * 170.0, 330), 150, Paint()..color = const Color(0x2266BB6A));
    }

    // No-ink zones.
    for (final z in l.noInk) {
      final r = Rect.fromPoints(px(Vector2(z.left, max(z.top, -6.5))), px(Vector2(z.right, min(z.bottom, 8.6))));
      canvas.drawRect(r, Paint()..color = const Color(0x22FF1744));
      canvas.save();
      canvas.clipRect(r);
      final hatch = Paint()
        ..color = const Color(0x44FF1744)
        ..strokeWidth = 2;
      for (var x = r.left - r.height; x < r.right; x += 14) {
        canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), hatch);
      }
      canvas.restore();
      canvas.drawRect(r, Paint()
        ..color = const Color(0x88FF1744)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }

    // Ground: earth below, grass on top. Spikes for danger.
    for (final gr in l.ground) {
      if (gr.danger) {
        _spikes(canvas, gr.points);
        continue;
      }
      if (gr.fill) {
        final path = Path()..moveTo(px(gr.points.first).dx, px(Vector2(0, 9.6)).dy);
        for (final pt in gr.points) {
          path.lineTo(px(pt).dx, px(pt).dy);
        }
        path
          ..lineTo(px(gr.points.last).dx, px(Vector2(0, 9.6)).dy)
          ..close();
        canvas.drawPath(path, Paint()..color = earth);
      }
      final top = Path()..moveTo(px(gr.points.first).dx, px(gr.points.first).dy);
      for (final pt in gr.points.skip(1)) {
        top.lineTo(px(pt).dx, px(pt).dy);
      }
      canvas.drawPath(top, Paint()
        ..color = grass
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round);
    }

    // Flag.
    final fb = px(Vector2(l.flagX, pz.flagY + 0.52));
    canvas.drawLine(fb, fb.translate(0, -62), Paint()
      ..color = const Color(0xFF5D4037)
      ..strokeWidth = 3);
    final wave = sin(g.time * 6) * 4;
    canvas.drawPath(
        Path()
          ..moveTo(fb.dx, fb.dy - 62)
          ..lineTo(fb.dx + 30, fb.dy - 54 + wave)
          ..lineTo(fb.dx, fb.dy - 44)
          ..close(),
        Paint()..color = const Color(0xFFFF5252));

    // Hint ghost.
    if (g.hintTime > 0) {
      final a = (g.hintTime / 3.5).clamp(0.0, 1.0);
      for (final s in l.solution) {
        _line(canvas, s, Color.fromRGBO(30, 160, 255, 0.45 * a), dashed: true);
      }
    }

    // Ink.
    for (final s in pz.strokes) {
      _line(canvas, s, ink);
    }
    if (pz.drawing.length > 1) _line(canvas, pz.drawing, const Color(0xFF3B5BDB));

    _car(canvas, pz);

    // Ink meter.
    final frac = (pz.inkLeft / l.inkLimit).clamp(0.0, 1.0);
    const bar = Rect.fromLTWH(-150, 290, 300, 10);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height), const Radius.circular(5)), Paint()..color = ink);
    drawCenteredText(canvas, 'Ink', const Offset(-172, 295), size: 12, color: ink);

    // Buttons.
    for (var i = 0; i < DrawBridgeGame.buttonLabels.length; i++) {
      final c = DrawBridgeGame.buttonAt(i);
      final go = i == 3;
      final enabled = pz.state == BridgeState.drawing || pz.state == BridgeState.crashed;
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 88, height: 44), const Radius.circular(22));
      canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x33000000));
      canvas.drawRRect(r, Paint()..color = (go ? const Color(0xFF2E9E6A) : const Color(0xFF3F5A8A)).withValues(alpha: enabled ? 1 : 0.4));
      drawCenteredText(canvas, go && pz.state == BridgeState.crashed ? 'Retry' : DrawBridgeGame.buttonLabels[i], c, size: go ? 18 : 15);
    }

    if (pz.state == BridgeState.drawing && pz.strokes.isEmpty && pz.drawing.isEmpty) {
      drawCenteredText(canvas, 'Draw a bridge with your finger', const Offset(0, -250), size: 16, color: const Color(0xFF1E3A8A));
    }
    if (pz.state == BridgeState.crashed) {
      drawBanner(canvas, pz.crashReason, const Offset(0, -180), fill: const Color(0xEE7F1D1D), color: const Color(0xFFFFFFFF));
    }
    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, const Offset(0, -180), fill: const Color(0xEE1E3A8A));
  }

  void _line(Canvas canvas, List<Vector2> pts, Color color, {bool dashed = false}) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = BridgePuzzle.inkRadius * 2 * DrawBridgeGame.scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (dashed) {
      for (var i = 1; i < pts.length; i++) {
        final a = px(pts[i - 1]), b = px(pts[i]);
        final n = max(1, ((b - a).distance / 12).floor());
        for (var k = 0; k < n; k += 2) {
          canvas.drawLine(Offset.lerp(a, b, k / n)!, Offset.lerp(a, b, min(1.0, (k + 1) / n))!, paint);
        }
      }
      return;
    }
    final path = Path()..moveTo(px(pts.first).dx, px(pts.first).dy);
    for (final pt in pts.skip(1)) {
      path.lineTo(px(pt).dx, px(pt).dy);
    }
    canvas.drawPath(path, paint);
  }

  void _spikes(Canvas canvas, List<Vector2> pts) {
    final paint = Paint()..color = const Color(0xFF9E9E9E);
    final dark = Paint()..color = const Color(0xFF616161);
    for (var i = 1; i < pts.length; i++) {
      final a = px(pts[i - 1]), b = px(pts[i]);
      final n = max(1, ((b - a).distance / 14).floor());
      for (var k = 0; k < n; k++) {
        final l = Offset.lerp(a, b, k / n)!, r = Offset.lerp(a, b, (k + 1) / n)!;
        final tip = Offset.lerp(l, r, 0.5)!.translate(0, -16);
        canvas.drawPath(Path()..addPolygon([l, tip, r], true), k.isEven ? paint : dark);
      }
      canvas.drawRect(Rect.fromPoints(a, b.translate(0, 300)), Paint()..color = const Color(0xFF6D4C41));
    }
  }

  void _car(Canvas canvas, BridgePuzzle pz) {
    final s = DrawBridgeGame.scale;
    for (final w in [pz.wheelA, pz.wheelB]) {
      final c = px(w.position);
      canvas.drawCircle(c, BridgePuzzle.wheelR * s, Paint()..color = const Color(0xFF263238));
      canvas.drawCircle(c, BridgePuzzle.wheelR * s * 0.5, Paint()..color = const Color(0xFFB0BEC5));
      final a = w.angle;
      canvas.drawLine(c, c + Offset(cos(a), sin(a)) * BridgePuzzle.wheelR * s * 0.8, Paint()
        ..color = const Color(0xFF263238)
        ..strokeWidth = 2);
    }
    canvas.save();
    final c = px(pz.car.position);
    canvas.translate(c.dx, c.dy);
    canvas.rotate(pz.car.angle);
    // Cabin, then body.
    canvas.drawPath(
        Path()..addPolygon([Offset(-0.32 * s, -0.12 * s), Offset(0.16 * s, -0.12 * s), Offset(0.1 * s, -0.34 * s), Offset(-0.26 * s, -0.34 * s)], true),
        Paint()..color = const Color(0xFFFFE082));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 1.0 * s, height: 0.28 * s), const Radius.circular(5)), Paint()..color = const Color(0xFFE53935));
    canvas.drawCircle(Offset(0.44 * s, -0.02 * s), 3, Paint()..color = const Color(0xFFFFF59D));
    canvas.restore();
  }
}
