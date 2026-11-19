import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'selipar_logic.dart';

/// Baling Selipar: knock down the tin cans with a slipper, then rebuild the
/// tower before you get tagged.
class BalingSeliparGame extends FlameGame with DragCallbacks, TapCallbacks, MiniGame<World> {
  BalingSeliparGame({Random? rng}) : selipar = Selipar(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);

  final Selipar selipar;
  final ValueNotifier<String> status = ValueNotifier('');

  Vector2? dragStart;
  Vector2? dragNow;

  /// Time spent in the current end-of-round phase, for banners.
  double phaseTime = 0;
  Phase _lastPhase = Phase.throwing;

  @override
  String get scoreKey => 'baling_selipar';

  @override
  Color backgroundColor() => const Color(0xFF9ED9F2);

  Vector2? get pull {
    final a = dragStart, b = dragNow;
    return a == null || b == null ? null : b - a;
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(YardView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    selipar.newGame();
    _lastPhase = selipar.phase;
    phaseTime = 0;
    dragStart = dragNow = null;
    _updateStatus();
  }

  void _updateStatus() {
    final s = selipar;
    status.value = s.phase == Phase.rebuilding
        ? 'Round ${s.round} · Rebuild!'
        : 'Round ${s.round} · Slippers ${s.slippersLeft}';
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (isGameOver.value || paused || !selipar.canThrow) return;
    dragStart = camera.globalToLocal(event.canvasPosition);
    dragNow = dragStart!.clone();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (dragStart != null) dragNow = camera.globalToLocal(event.canvasEndPosition);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    final p = pull;
    dragStart = dragNow = null;
    if (p != null && !isGameOver.value && !paused && selipar.throwSlipper(p)) {
      buzz();
      sfx(Sfx.whoosh);
      _updateStatus();
    }
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    dragStart = dragNow = null;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver.value || paused) return;
    final can = selipar.tapAt(camera.globalToLocal(event.canvasPosition));
    if (can != null) {
      addScore(5);
      buzz();
      sfx(Sfx.place);
      world.add(FloatingText('+5', at: can.position - Vector2(0, 20), color: const Color(0xFF7FE07F), fontSize: 18));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;

    final hits = selipar.step(min(dt, 1 / 30));
    for (final c in hits) {
      addScore(10);
      world.add(Burst(at: c.position.clone(), color: const Color(0xFFFFD447), count: 8, speed: 110, size: 3));
      world.add(FloatingText('+10', at: c.position - Vector2(0, 24), fontSize: 18));
    }
    if (hits.isNotEmpty) {
      shake(3);
      buzz();
      sfx(Sfx.crash, volume: 0.6);
    }

    final s = selipar;
    if (s.phase != _lastPhase) {
      _lastPhase = s.phase;
      phaseTime = 0;
      _onPhase(s.phase);
      _updateStatus();
    }
    phaseTime += dt;

    switch (s.phase) {
      case Phase.roundClear when phaseTime > 1.5:
        s.nextRound();
        _lastPhase = s.phase;
        _updateStatus();
      case Phase.caught || Phase.missed when phaseTime > 1.1:
        endGame();
      default:
        break;
    }
  }

  void _onPhase(Phase p) {
    switch (p) {
      case Phase.roundClear:
        final bonus = 20 * selipar.round + (selipar.rebuildLeft.ceil() * 5);
        addScore(bonus);
        buzz(heavy: true);
        sfx(Sfx.success);
        world.add(FloatingText('Tower rebuilt! +$bonus', at: Vector2(0, -120), color: const Color(0xFFFFE14C), fontSize: 26, rise: 60, life: 1.4));
      case Phase.caught:
        shake(10);
        sfx(Sfx.lose);
      default:
        break;
    }
  }
}

/// Draws the kampung yard, the tower, the slipper and the chaser.
class YardView extends Component with HasGameReference<BalingSeliparGame> {
  static const List<Color> _labels = [
    Color(0xFFE5404F),
    Color(0xFF2E86DE),
    Color(0xFF3FA34D),
    Color(0xFFFFB300),
    Color(0xFF8E5BD8),
  ];
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final s = g.selipar;
    final view = g.camera.visibleWorldRect;

    _drawScenery(canvas, view);

    // Crate.
    final crate = Rect.fromLTRB(
      Selipar.crateX - s.crateWidth / 2,
      Selipar.crateTop,
      Selipar.crateX + s.crateWidth / 2,
      Selipar.groundY,
    );
    canvas.drawRect(crate, Paint()..color = const Color(0xFFB07A44));
    final plank = Paint()
      ..color = const Color(0xFF7A5028)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(crate, plank);
    canvas.drawLine(crate.topLeft, crate.bottomRight, plank);
    canvas.drawLine(crate.topRight, crate.bottomLeft, plank);

    _drawThrower(canvas, s);

    for (var i = 0; i < s.cans.length; i++) {
      _drawCan(canvas, s.cans[i], _labels[i % _labels.length], s.phase == Phase.rebuilding);
    }

    final slipper = s.slipper;
    if (slipper != null) _drawSlipper(canvas, slipper.toOffset(), s.slipperAngle);

    _drawAim(canvas);

    if (s.phase == Phase.rebuilding || s.phase == Phase.caught) _drawChase(canvas, s, view);

    final banner = switch (s.phase) {
      Phase.caught => 'Tagged!',
      Phase.missed => 'Missed them all!',
      _ => null,
    };
    if (banner != null) _text(canvas, banner, const Offset(0, -120), 34, const Color(0xFFFFFFFF));
    if (s.phase == Phase.rebuilding && g.phaseTime < 1.2) {
      _text(canvas, 'Tap cans to rebuild!', const Offset(0, -60), 22, const Color(0xFFFFFFFF));
    }
  }

  void _drawScenery(Canvas canvas, Rect view) {
    // Sky gradient and sun.
    canvas.drawRect(
      view,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6EC6F0), Color(0xFFCDEFFF)],
        ).createShader(view),
    );
    canvas.drawCircle(const Offset(130, -250), 40, Paint()..color = const Color(0xFFFFF0A8));

    // A kampung house on stilts in the background.
    const base = Offset(-120, 40);
    final wall = Paint()..color = const Color(0xFFC98D52);
    final dark = Paint()..color = const Color(0xFF6B4423);
    canvas.drawRect(Rect.fromLTWH(base.dx - 70, base.dy - 60, 140, 70), wall);
    final roof = Path()
      ..moveTo(base.dx - 90, base.dy - 58)
      ..lineTo(base.dx, base.dy - 120)
      ..lineTo(base.dx + 90, base.dy - 58)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF8A3B2A));
    canvas.drawRect(Rect.fromLTWH(base.dx - 20, base.dy - 45, 26, 40), dark);
    canvas.drawRect(Rect.fromLTWH(base.dx + 22, base.dy - 45, 30, 22), dark);
    for (var x = -60.0; x <= 60; x += 30) {
      canvas.drawRect(Rect.fromLTWH(base.dx + x - 3, base.dy + 10, 6, Selipar.groundY - base.dy - 10), dark);
    }

    // Coconut trees swaying.
    for (final (x, h) in [(-185.0, 260.0), (185.0, 220.0)]) {
      final sway = sin(_time * 1.2 + x) * 6;
      final topPt = Offset(x + sway, Selipar.groundY - h);
      final trunk = Path()
        ..moveTo(x - 6, Selipar.groundY)
        ..quadraticBezierTo(x + 10, Selipar.groundY - h / 2, topPt.dx, topPt.dy)
        ..lineTo(topPt.dx + 6, topPt.dy)
        ..quadraticBezierTo(x + 18, Selipar.groundY - h / 2, x + 6, Selipar.groundY)
        ..close();
      canvas.drawPath(trunk, Paint()..color = const Color(0xFF9C6B3C));
      final leaf = Paint()
        ..color = const Color(0xFF3F8F3A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round;
      for (var k = 0; k < 6; k++) {
        final a = -pi / 2 + (k - 2.5) * 0.55 + sin(_time * 1.5 + k) * 0.05;
        final end = topPt + Offset(cos(a) * 60, sin(a) * 30 + 26);
        final ctrl = topPt + Offset(cos(a) * 34, sin(a) * 30 - 10);
        canvas.drawPath(Path()
          ..moveTo(topPt.dx, topPt.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy), leaf);
      }
      canvas.drawCircle(topPt.translate(-5, 8), 6, Paint()..color = const Color(0xFF6B4423));
      canvas.drawCircle(topPt.translate(6, 9), 6, Paint()..color = const Color(0xFF6B4423));
    }

    // Dirt yard with a grass edge.
    final ground = Rect.fromLTRB(view.left, Selipar.groundY, view.right, view.bottom);
    canvas.drawRect(ground, Paint()..color = const Color(0xFFC9A26B));
    canvas.drawRect(Rect.fromLTRB(view.left, Selipar.groundY - 4, view.right, Selipar.groundY + 6), Paint()..color = const Color(0xFF6DB34D));
    final pebble = Paint()..color = const Color(0x55856235);
    final rng = Random(9);
    for (var i = 0; i < 40; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(view.left + rng.nextDouble() * view.width, Selipar.groundY + 20 + rng.nextDouble() * (view.bottom - Selipar.groundY - 20)),
          width: 6 + rng.nextDouble() * 8,
          height: 3 + rng.nextDouble() * 3,
        ),
        pebble,
      );
    }
  }

  void _drawThrower(Canvas canvas, Selipar s) {
    final p = Selipar.hand.toOffset().translate(-14, 20);
    final skin = Paint()..color = const Color(0xFFC68B59);
    final shirt = Paint()..color = const Color(0xFF2E86DE);
    final shorts = Paint()..color = const Color(0xFF34495E);
    // Legs, body, head.
    canvas.drawRect(Rect.fromLTWH(p.dx - 8, p.dy + 22, 6, 28), skin);
    canvas.drawRect(Rect.fromLTWH(p.dx + 2, p.dy + 22, 6, 28), skin);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.dx - 10, p.dy + 12, 20, 16), const Radius.circular(4)), shorts);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.dx - 12, p.dy - 14, 24, 30), const Radius.circular(8)), shirt);
    canvas.drawCircle(p.translate(0, -26), 13, skin);
    canvas.drawArc(Rect.fromCircle(center: p.translate(0, -28), radius: 13), pi, pi, true, Paint()..color = const Color(0xFF2B1D14));
    canvas.drawCircle(p.translate(5, -26), 1.8, Paint()..color = const Color(0xFF2B1D14));
    // Throwing arm reaches back while aiming.
    final aim = game.pull;
    final armEnd = aim == null ? p.translate(18, -8) : (Selipar.hand + aim.normalized() * min(aim.length, 40) * 0.5).toOffset();
    canvas.drawLine(p.translate(6, -8), armEnd, Paint()
      ..color = skin.color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round);
    if (s.canThrow) _drawSlipper(canvas, armEnd, -0.3);
  }

  void _drawCan(Canvas canvas, Can c, Color label, bool rebuilding) {
    final p = c.position.toOffset();
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(c.angle);
    const w = Selipar.canW, h = Selipar.canH;
    final body = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    canvas.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(4)), Paint()..color = const Color(0xFFCFD8DC));
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: w, height: h * 0.55), Paint()..color = label);
    canvas.drawRect(Rect.fromLTWH(-w / 2 + 3, -h / 2 + 2, 4, h - 4), Paint()..color = const Color(0x55FFFFFF));
    canvas.drawLine(Offset(-w / 2, -h / 2 + 3), Offset(w / 2, -h / 2 + 3), Paint()
      ..color = const Color(0xFF90A4AE)
      ..strokeWidth = 1.5);
    canvas.restore();
    if (rebuilding && c.state == CanState.resting) {
      final pulse = 18 + sin(_time * 8) * 3;
      canvas.drawCircle(p, pulse, Paint()
        ..color = const Color(0xCCFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
    }
  }

  void _drawSlipper(Canvas canvas, Offset p, double angle) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(angle);
    final sole = RRect.fromRectAndRadius(const Rect.fromLTWH(-15, -6, 30, 12), const Radius.circular(6));
    canvas.drawRRect(sole, Paint()..color = const Color(0xFF1E88E5));
    canvas.drawRRect(sole.deflate(2.5), Paint()..color = const Color(0xFFFFFFFF));
    final strap = Paint()
      ..color = const Color(0xFF1565C0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawLine(const Offset(-4, -5), const Offset(6, 0), strap);
    canvas.drawLine(const Offset(-4, 5), const Offset(6, 0), strap);
    canvas.restore();
  }

  void _drawAim(Canvas canvas) {
    final p = game.pull;
    final s = game.selipar;
    if (p == null || !s.canThrow) return;
    final v = Selipar.throwFor(p);
    final power = v.length / Selipar.maxThrow;
    if (power < 0.02) return;
    // Show the first stretch of the arc so aiming still takes skill.
    final dot = Paint()..color = Color.lerp(const Color(0xFFFFFFFF), const Color(0xFFE5404F), power)!;
    final pos = Selipar.hand.clone();
    final vel = v.clone();
    for (var i = 0; i < 9; i++) {
      for (var k = 0; k < 4; k++) {
        vel.y += Selipar.gravity * 0.01;
        pos.addScaled(vel, 0.01);
      }
      canvas.drawCircle(pos.toOffset(), 3.5 - i * 0.25, dot);
    }
  }

  void _drawChase(Canvas canvas, Selipar s, Rect view) {
    final frac = s.rebuildTime == 0 ? 1.0 : 1 - s.rebuildLeft / s.rebuildTime;
    // Timer bar.
    final bar = Rect.fromLTWH(-150, -230, 300, 14);
    canvas.drawRRect(RRect.fromRectAndRadius(bar.inflate(3), const Radius.circular(10)), Paint()..color = const Color(0x66000000));
    final left = Rect.fromLTWH(bar.left, bar.top, bar.width * (1 - frac), bar.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(left, const Radius.circular(8)),
      Paint()..color = Color.lerp(const Color(0xFF7FE07F), const Color(0xFFE5404F), frac)!,
    );
    // The chaser runs from the right edge toward the thrower.
    final x = view.right - 20 - (view.right - 20 - Selipar.hand.x - 30) * frac;
    final y = Selipar.groundY - 30 + (sin(_time * 18).abs() * -6);
    final shirt = Paint()..color = const Color(0xFFE5404F);
    final skin = Paint()..color = const Color(0xFFB57A4A);
    final legSwing = sin(_time * 18) * 8;
    final limb = Paint()
      ..color = skin.color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, y + 14), Offset(x - 6 + legSwing, y + 30), limb);
    canvas.drawLine(Offset(x, y + 14), Offset(x + 6 - legSwing, y + 30), limb);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 10, y - 8, 20, 24), const Radius.circular(7)), shirt);
    canvas.drawCircle(Offset(x, y - 18), 11, skin);
    canvas.drawCircle(Offset(x - 4, y - 19), 1.8, Paint()..color = const Color(0xFF2B1D14));
    // Holding the ball up, ready to tag.
    canvas.drawCircle(Offset(x - 14, y - 14 + legSwing * 0.3), 6, Paint()..color = const Color(0xFFFFEB3B));
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Color(0xAA000000), blurRadius: 6, offset: Offset(0, 2))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
