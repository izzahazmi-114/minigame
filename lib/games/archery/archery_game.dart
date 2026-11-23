import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'archery_logic.dart';

/// Archery: hold to draw the bow, drag to aim, let go to shoot. Allow for
/// the wind and the sway.
class ArcheryGame extends FlameGame with DragCallbacks, MiniGame<World> {
  ArcheryGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const Offset targetCenter = Offset(0, -110);
  static const double flightTime = 0.45;

  /// Centimetres of aim per pixel of finger movement.
  static const double aimPerPx = 0.5;

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late Archery archery;
  late Random _rng;
  double time = 0;

  /// The arrow in the air: where it lands and how long it has flown.
  ArrowHit? flying;
  double _flight = 0;
  double? _endTimer;
  Offset? _lastFinger;

  @override
  String get scoreKey => 'archery';

  @override
  Color backgroundColor() => const Color(0xFF7EC8E3);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(ArcheryView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    _rng = rng ?? Random();
    archery = Archery(rng: _rng);
    flying = null;
    _endTimer = null;
  }

  /// Pixels per centimetre on the target face: smaller when farther away.
  double get pxPerCm => 2.3 * 20 / archery.distance;

  Offset toScreen(Offset cm) => targetCenter + cm * pxPerCm;

  bool get canShoot => flying == null && _endTimer == null && !archery.over && !isGameOver.value;

  /// Starts drawing the bow. The sight starts a little off the centre, so
  /// you always have to aim.
  void draw() {
    if (!canShoot) return;
    final a = _rng.nextDouble() * pi * 2;
    final r = 20 + _rng.nextDouble() * 20;
    archery.startDraw(Offset(cos(a) * r, sin(a) * r));
    sfx(Sfx.swing, volume: 0.4);
  }

  void aimBy(Offset fingerDelta) => archery.moveAim(fingerDelta * aimPerPx);

  void loose() {
    if (archery.holding == null || !canShoot) return;
    flying = archery.release();
    _flight = 0;
    sfx(Sfx.whoosh, volume: 0.7);
  }

  Offset _local(Vector2 canvasPos) => camera.globalToLocal(canvasPos).toOffset();

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (paused) return;
    _lastFinger = _local(event.canvasPosition);
    draw();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final p = _local(event.canvasEndPosition);
    final last = _lastFinger;
    if (last != null) aimBy(p - last);
    _lastFinger = p;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _lastFinger = null;
    loose();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    _lastFinger = null;
    loose();
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.6) endGame();
      return;
    }
    archery.update(dt);
    final f = flying;
    if (f != null) {
      _flight += dt;
      if (_flight >= flightTime) {
        flying = null;
        _land(f);
      }
    }
    final a = archery;
    status.value = a.over ? 'Final: ${a.total} points' : 'Arrow ${a.shot + 1}/${Archery.arrows} · ${a.distance} m · ${a.total} pts';
  }

  void _land(ArrowHit h) {
    final pts = h.points * 10 + (h.x ? 5 : 0);
    addScore(pts);
    final at = toScreen(h.at);
    if (h.points == 0) {
      sfx(Sfx.thud, volume: 0.6);
      world.add(FloatingText('Miss', at: Vector2(at.dx, at.dy - 20), color: const Color(0xFFFFFFFF), fontSize: 24, rise: 30, life: 1.0));
    } else {
      sfx(h.points >= 9 ? Sfx.star : Sfx.hit, volume: 0.7);
      final label = h.x ? 'X! 10' : '${h.points}';
      world.add(FloatingText(label, at: Vector2(at.dx, at.dy - 24), color: const Color(0xFFFFE066), fontSize: h.points >= 9 ? 34 : 26, rise: 40, life: 1.0));
      if (h.points >= 9) world.add(Burst(at: Vector2(at.dx, at.dy), color: const Color(0xFFFFE066), count: 22, speed: 180, size: 4));
    }
    final a = archery;
    if (a.over) {
      sfx(Sfx.win);
      _endTimer = 0;
    } else if (a.distance != Archery.distances[a.shot - 1]) {
      sfx(Sfx.levelup, volume: 0.6);
      world.add(FloatingText('Target moves back to ${a.distance} m', at: Vector2(0, 60), color: const Color(0xFFFFFFFF), fontSize: 20, rise: 20, life: 1.6));
    }
  }
}

class ArcheryView extends Component with HasGameReference<ArcheryGame> {
  static const Color ink = Color(0xFFFFFFFF);

  static const List<Color> ringColors = [
    Color(0xFFFFFFFF), Color(0xFFFFFFFF), // 1-2
    Color(0xFF212121), Color(0xFF212121), // 3-4
    Color(0xFF1E88E5), Color(0xFF1E88E5), // 5-6
    Color(0xFFE53935), Color(0xFFE53935), // 7-8
    Color(0xFFFFD600), Color(0xFFFFD600), // 9-10
  ];

  @override
  void render(Canvas canvas) {
    final g = game;
    final a = g.archery;
    final view = g.camera.visibleWorldRect;

    // Sky, distant hills and the grass range.
    canvas.drawRect(Rect.fromLTRB(view.left, view.top, view.right, 20), Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7EC8E3), Color(0xFFCDEFFF)])
          .createShader(Rect.fromLTRB(view.left, view.top, view.right, 20)));
    canvas.drawOval(Rect.fromCenter(center: const Offset(-120, 30), width: 360, height: 120), Paint()..color = const Color(0xFF81C784));
    canvas.drawOval(Rect.fromCenter(center: const Offset(150, 40), width: 380, height: 120), Paint()..color = const Color(0xFF66BB6A));
    canvas.drawRect(Rect.fromLTRB(view.left, 30, view.right, view.bottom), Paint()..color = const Color(0xFF4CAF50));
    // Lane lines running toward the target.
    final lane = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 2;
    canvas.drawLine(const Offset(-40, 40), Offset(-200, view.bottom), lane);
    canvas.drawLine(const Offset(40, 40), Offset(200, view.bottom), lane);

    _target(canvas);
    _windFlag(canvas, view);

    // The arrow in flight, shrinking as it flies away.
    final f = g.flying;
    if (f != null) {
      final t = (g._flight / ArcheryGame.flightTime).clamp(0.0, 1.0);
      final from = const Offset(0, 300);
      final to = g.toScreen(f.at);
      final p = Offset.lerp(from, to, Curves.easeOut.transform(t))! - Offset(0, sin(t * pi) * 30);
      final len = 60 * (1 - t) + 6;
      canvas.drawLine(p, p + Offset(0, len), Paint()
        ..color = const Color(0xFF5D4037)
        ..strokeWidth = 4 * (1 - t) + 1.5);
    }

    // The sight while aiming.
    if (a.holding != null) {
      final s = g.toScreen(a.sightPoint);
      final ring = Paint()
        ..color = const Color(0xFF00E676)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawCircle(s, 12, ring);
      canvas.drawLine(s.translate(-20, 0), s.translate(-6, 0), ring);
      canvas.drawLine(s.translate(6, 0), s.translate(20, 0), ring);
      canvas.drawLine(s.translate(0, -20), s.translate(0, -6), ring);
      canvas.drawLine(s.translate(0, 6), s.translate(0, 20), ring);
      if ((a.holding ?? 0) > 4) drawCenteredText(canvas, 'Arm getting tired!', const Offset(0, 90), size: 16, color: const Color(0xFFFFEB3B));
    }

    _bow(canvas, a.holding != null);
    _scorecard(canvas, view);

    if (a.shot == 0 && a.holding == null && g.flying == null) {
      drawCenteredText(canvas, 'Press and hold to draw the bow', const Offset(0, 120), size: 17, color: ink);
      drawCenteredText(canvas, 'Drag to aim · let go to shoot', const Offset(0, 145), size: 15, color: ink.withValues(alpha: 0.85), weight: FontWeight.w600);
    }
  }

  void _target(Canvas canvas) {
    final g = game;
    final scale = g.pxPerCm;
    const c = ArcheryGame.targetCenter;
    // Stand legs.
    final legs = Paint()
      ..color = const Color(0xFF795548)
      ..strokeWidth = max(3, 8 * scale / 2.3);
    final r = Archery.faceR * scale;
    canvas.drawLine(c.translate(-r * 0.6, 0), c.translate(-r * 0.9, r * 1.5), legs);
    canvas.drawLine(c.translate(r * 0.6, 0), c.translate(r * 0.9, r * 1.5), legs);
    canvas.drawCircle(c, r * 1.08, Paint()..color = const Color(0xFFD7CCC8));
    for (var i = 0; i < 10; i++) {
      final rr = (10 - i) * Archery.ringW * scale;
      canvas.drawCircle(c, rr, Paint()..color = ringColors[i]);
      canvas.drawCircle(c, rr, Paint()
        ..color = i == 2 || i == 3 ? const Color(0x55FFFFFF) : const Color(0x55000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1);
    }
    canvas.drawCircle(c, Archery.ringW / 2 * scale, Paint()
      ..color = const Color(0x88000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
    canvas.drawLine(c.translate(-2, 0), c.translate(2, 0), Paint()..color = const Color(0xFF000000));
    // Arrows already in the target at this distance.
    for (final h in g.archery.hitsHere) {
      if (h.points == 0) continue;
      final p = g.toScreen(h.at);
      canvas.drawCircle(p, 3, Paint()..color = const Color(0xFF3E2723));
      canvas.drawLine(p, p.translate(5, 12), Paint()
        ..color = const Color(0xFF5D4037)
        ..strokeWidth = 2);
      canvas.drawCircle(p.translate(6, 14), 3, Paint()..color = const Color(0xFFFF7043));
    }
  }

  void _windFlag(Canvas canvas, Rect view) {
    final a = game.archery;
    final at = Offset(view.left + 70, -300);
    final pole = Paint()
      ..color = const Color(0xFF616161)
      ..strokeWidth = 3;
    canvas.drawLine(at, at.translate(0, 50), pole);
    final dir = a.wind.sign == 0 ? 1.0 : a.wind.sign;
    final len = 10 + a.wind.abs() * 9;
    final wave = sin(game.time * (4 + a.wind.abs() * 2)) * 3;
    final flag = Path()
      ..moveTo(at.dx, at.dy)
      ..lineTo(at.dx + dir * len, at.dy + 6 + wave)
      ..lineTo(at.dx, at.dy + 14)
      ..close();
    canvas.drawPath(flag, Paint()..color = const Color(0xFFFF7043));
    final arrow = a.wind.abs() < 0.1 ? 'calm' : '${a.wind > 0 ? '→' : '←'} ${a.wind.abs().toStringAsFixed(1)} m/s';
    drawCenteredText(canvas, 'Wind $arrow', at.translate(0, 66), size: 14, color: const Color(0xFF263238));
    drawCenteredText(canvas, '${a.distance} m', Offset(view.right - 60, -290), size: 22, color: const Color(0xFF263238));
  }

  void _bow(Canvas canvas, bool drawn) {
    const grip = Offset(0, 290);
    final pull = drawn ? 34.0 : 0.0;
    final limb = Paint()
      ..color = const Color(0xFF6D4C41)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final bow = Path()
      ..moveTo(-110, grip.dy + 30)
      ..quadraticBezierTo(0, grip.dy - 50 - pull * 0.3, 110, grip.dy + 30);
    canvas.drawPath(bow, limb);
    final string = Paint()
      ..color = const Color(0xFFEEEEEE)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(-110, grip.dy + 30), Offset(0, grip.dy + 30 + pull), string);
    canvas.drawLine(Offset(110, grip.dy + 30), Offset(0, grip.dy + 30 + pull), string);
    if (drawn) {
      canvas.drawLine(Offset(0, grip.dy + 30 + pull), Offset(0, grip.dy - 50), Paint()
        ..color = const Color(0xFF5D4037)
        ..strokeWidth = 4);
      canvas.drawCircle(Offset(0, grip.dy - 52), 4, Paint()..color = const Color(0xFF9E9E9E));
    }
  }

  void _scorecard(Canvas canvas, Rect view) {
    final a = game.archery;
    for (var i = 0; i < Archery.arrows; i++) {
      final at = Offset((i - 4.5) * 36, 200);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 32, height: 32), const Radius.circular(8));
      final current = i == a.shot;
      canvas.drawRRect(r, Paint()..color = i < a.shot ? const Color(0xFF2E7D32) : const Color(0x33000000));
      if (current) {
        canvas.drawRRect(r, Paint()
          ..color = const Color(0xFFFFEB3B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
      }
      if (i < a.hits.length) {
        final h = a.hits[i];
        drawCenteredText(canvas, h.x ? 'X' : (h.points == 0 ? 'M' : '${h.points}'), at, size: 15, color: ink);
      }
    }
  }
}
