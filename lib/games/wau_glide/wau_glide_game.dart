import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'wau_logic.dart';

/// Wau Glide: tap to lift a traditional Malaysian kite through gaps between
/// bamboo poles. Grab ketupat on the way for extra points.
class WauGlideGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  WauGlideGame({Random? rng}) : glide = WauGlide(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);

  final WauGlide glide;
  final ValueNotifier<String> status = ValueNotifier('');
  double time = 0;
  double? _crashTimer;

  @override
  String get scoreKey => 'wau_glide';

  @override
  Color backgroundColor() => const Color(0xFFFFD59E);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(WauView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    glide.reset();
    _crashTimer = null;
    status.value = 'Tap to fly';
  }

  void flap() {
    if (isGameOver.value || paused || _crashTimer != null) return;
    glide.flap();
    sfx(Sfx.swing, volume: 0.45);
  }

  @override
  void onTapDown(TapDownEvent event) => flap();

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final k = event.logicalKey;
    if (k != LogicalKeyboardKey.space && k != LogicalKeyboardKey.arrowUp && k != LogicalKeyboardKey.keyW) return KeyEventResult.ignored;
    if (event is KeyDownEvent) flap();
    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;

    final crash = _crashTimer;
    if (crash != null) {
      _crashTimer = crash + dt;
      if (_crashTimer! > 1.0) endGame();
      return;
    }

    final treatsBefore = glide.treats;
    final gained = glide.step(min(dt, 1 / 30));
    if (gained > 0) {
      addScore(gained);
      buzz();
      sfx(Sfx.tick, volume: 0.6);
      status.value = '${glide.passed} gaps';
    }
    if (glide.treats > treatsBefore) {
      addScore(3);
      sfx(Sfx.coin);
      world.add(FloatingText('Ketupat +3', at: Vector2(WauGlide.kiteX, glide.y - 30), color: const Color(0xFF2E7D32), fontSize: 18));
      world.add(Burst(at: Vector2(WauGlide.kiteX + 10, glide.y), color: const Color(0xFFC5E1A5), count: 12, speed: 120));
    }
    if (glide.crashed) {
      _crashTimer = 0;
      shake(10);
      sfx(Sfx.crash);
      buzz(heavy: true);
      world.add(Burst(at: Vector2(WauGlide.kiteX, glide.y), color: const Color(0xFFE53935), count: 26, speed: 200, size: 5));
      status.value = 'Crashed after ${glide.passed} gaps';
    }
  }
}

class WauView extends Component with HasGameReference<WauGlideGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    final w = g.glide;
    final view = g.camera.visibleWorldRect;

    // Late-afternoon sky with a low sun.
    canvas.drawRect(
      view,
      Paint()
        ..shader = ui.Gradient.linear(view.topCenter, Offset(0, WauGlide.groundY), [const Color(0xFF7EC8F2), const Color(0xFFFFD59E)]),
    );
    canvas.drawCircle(const Offset(110, 120), 46, Paint()..color = const Color(0x66FFF3C4));
    canvas.drawCircle(const Offset(110, 120), 32, Paint()..color = const Color(0xFFFFF3C4));

    // Clouds, far hills and kampung houses scroll at different speeds.
    final d = w.distance;
    for (var i = 0; i < 4; i++) {
      final x = (i * 160 - d * 0.15) % 640 - 320;
      final y = -260.0 + (i * 53) % 90;
      for (final (ox, oy, r) in const [(0.0, 0.0, 22.0), (22.0, -8.0, 26.0), (46.0, 0.0, 20.0)]) {
        canvas.drawCircle(Offset(x + ox, y + oy), r, Paint()..color = const Color(0xDDFFFFFF));
      }
    }
    final hills = Path()..moveTo(view.left, WauGlide.groundY);
    for (var x = view.left; x <= view.right + 10; x += 10) {
      hills.lineTo(x, WauGlide.groundY - 70 - sin((x + d * 0.3) * 0.012) * 30 - sin((x + d * 0.3) * 0.031) * 12);
    }
    hills
      ..lineTo(view.right, WauGlide.groundY)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0xFF8DBF8B));
    for (var i = 0; i < 4; i++) {
      final x = (i * 150 - d * 0.5) % 600 - 300;
      _house(canvas, Offset(x, WauGlide.groundY - 6));
    }

    for (final t in w.trees) {
      _bamboo(canvas, t.x, view.top, t.gapY - t.gapSize / 2, cap: false);
      _bamboo(canvas, t.x, t.gapY + t.gapSize / 2, WauGlide.groundY, cap: true);
      if (t.hasTreat) _ketupat(canvas, Offset(t.x, t.gapY + sin(g.time * 3 + t.x) * 4));
    }

    // Paddy field ground.
    final ground = Rect.fromLTRB(view.left, WauGlide.groundY, view.right, view.bottom);
    canvas.drawRect(ground, Paint()..color = const Color(0xFF9CCC65));
    final rows = Paint()
      ..color = const Color(0xFF7CB342)
      ..strokeWidth = 3;
    for (var x = view.left - (d % 24); x < view.right; x += 24) {
      canvas.drawLine(Offset(x, WauGlide.groundY + 8), Offset(x - 30, view.bottom), rows);
    }

    if (!w.crashed || g.time % 0.2 < 0.12) _kite(canvas, w, g.time);

    if (!w.started && !g.isGameOver.value) {
      drawCenteredText(canvas, 'Tap to fly!', const Offset(0, 120), color: const Color(0xFF5D4037), size: 26);
    }
    drawCenteredText(canvas, '${w.passed}', const Offset(0, -250), color: const Color(0xFFFFFFFF), size: 54);
  }

  void _bamboo(Canvas canvas, double x, double y0, double y1, {required bool cap}) {
    if (y1 <= y0) return;
    const w = WauGlide.treeWidth;
    final r = Rect.fromLTRB(x - w / 2, y0, x + w / 2, y1);
    canvas.drawRect(r.shift(const Offset(5, 0)), Paint()..color = const Color(0x33000000));
    canvas.drawRect(r, Paint()
      ..shader = ui.Gradient.linear(Offset(r.left, 0), Offset(r.right, 0), [const Color(0xFF558B2F), const Color(0xFF9CCC65), const Color(0xFF33691E)], [0, 0.35, 1]));
    // Nodes every so often.
    final node = Paint()..color = const Color(0xFF33691E);
    final start = cap ? y0 : y1;
    final dir = cap ? 1 : -1;
    for (var k = 0;; k++) {
      final ny = start + dir * (14 + k * 46);
      if (ny < y0 || ny > y1) break;
      canvas.drawRect(Rect.fromLTRB(r.left - 2, ny - 3, r.right + 2, ny + 3), node);
    }
    // A collar at the open end.
    final collar = cap ? Rect.fromLTRB(r.left - 5, y0, r.right + 5, y0 + 14) : Rect.fromLTRB(r.left - 5, y1 - 14, r.right + 5, y1);
    canvas.drawRRect(RRect.fromRectAndRadius(collar, const Radius.circular(4)), Paint()..color = const Color(0xFF689F38));
  }

  void _house(Canvas canvas, Offset base) {
    final body = Rect.fromLTWH(base.dx - 20, base.dy - 26, 40, 22);
    canvas.drawRect(Rect.fromLTWH(base.dx - 16, base.dy - 4, 3, 6), Paint()..color = const Color(0xFF6D4C41));
    canvas.drawRect(Rect.fromLTWH(base.dx + 13, base.dy - 4, 3, 6), Paint()..color = const Color(0xFF6D4C41));
    canvas.drawRect(body, Paint()..color = const Color(0xFFBCAAA4));
    canvas.drawPath(
      Path()
        ..moveTo(base.dx - 26, base.dy - 26)
        ..lineTo(base.dx, base.dy - 46)
        ..lineTo(base.dx + 26, base.dy - 26)
        ..close(),
      Paint()..color = const Color(0xFF8D6E63),
    );
  }

  void _ketupat(Canvas canvas, Offset c) {
    final diamond = Path()
      ..moveTo(c.dx, c.dy - 13)
      ..lineTo(c.dx + 13, c.dy)
      ..lineTo(c.dx, c.dy + 13)
      ..lineTo(c.dx - 13, c.dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = const Color(0xFFC0CA33));
    final weave = Paint()
      ..color = const Color(0xFF827717)
      ..strokeWidth = 1.5;
    canvas.drawLine(c.translate(-6.5, -6.5), c.translate(6.5, 6.5), weave);
    canvas.drawLine(c.translate(6.5, -6.5), c.translate(-6.5, 6.5), weave);
    canvas.drawLine(c.translate(0, -13), c.translate(-4, -20), weave);
    canvas.drawLine(c.translate(0, -13), c.translate(4, -20), weave);
  }

  /// A wau bulan: wide wings on top, a crescent-moon tail below, and a
  /// ribbon fluttering behind.
  void _kite(Canvas canvas, WauGlide w, double time) {
    final c = Offset(WauGlide.kiteX, w.y);

    final ribbon = Path()..moveTo(c.dx - 4, c.dy + 6);
    for (var k = 1; k <= 12; k++) {
      ribbon.lineTo(c.dx - 4 - k * 6.0, c.dy + 6 + sin(time * 10 - k * 0.7) * k * 0.9 + k * 1.5);
    }
    canvas.drawPath(ribbon, Paint()
      ..color = const Color(0xFFFFC107)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(w.tilt);
    const s = 1.0;
    final wings = Path()
      ..moveTo(0, -20 * s)
      ..quadraticBezierTo(16 * s, -16 * s, 26 * s, -6 * s)
      ..quadraticBezierTo(12 * s, -2 * s, 4 * s, 2 * s)
      ..lineTo(-4 * s, 2 * s)
      ..quadraticBezierTo(-12 * s, -2 * s, -26 * s, -6 * s)
      ..quadraticBezierTo(-16 * s, -16 * s, 0, -20 * s)
      ..close();
    final moon = Path()
      ..moveTo(-18 * s, 6 * s)
      ..quadraticBezierTo(0, 26 * s, 18 * s, 6 * s)
      ..quadraticBezierTo(0, 16 * s, -18 * s, 6 * s)
      ..close();
    final waist = Path()
      ..moveTo(0, -4 * s)
      ..lineTo(6 * s, 6 * s)
      ..lineTo(0, 14 * s)
      ..lineTo(-6 * s, 6 * s)
      ..close();
    final shadow = Paint()..color = const Color(0x33000000);
    canvas.drawPath(wings.shift(const Offset(3, 4)), shadow);
    canvas.drawPath(moon.shift(const Offset(3, 4)), shadow);
    canvas.drawPath(wings, Paint()..color = const Color(0xFFE53935));
    canvas.drawPath(moon, Paint()..color = const Color(0xFF1E88E5));
    canvas.drawPath(waist, Paint()..color = const Color(0xFFFFC107));
    final trim = Paint()
      ..color = const Color(0xFF4E342E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawPath(wings, trim);
    canvas.drawPath(moon, trim);
    canvas.drawLine(const Offset(0, -20 * s), const Offset(0, 14 * s), trim);
    // Swirl decoration on each wing.
    for (final side in [-1.0, 1.0]) {
      canvas.drawCircle(Offset(side * 12, -9), 3.2, Paint()..color = const Color(0xFFFFF59D));
    }
    canvas.restore();
  }
}
