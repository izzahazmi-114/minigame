import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'plane_logic.dart';

enum PlanePhase { aiming, flying, landed }

/// Paper Plane: throw a paper plane from a classroom window and ride the
/// wind across the school grounds. Three throws; the total distance counts.
class PaperPlaneGame extends FlameGame with DragCallbacks, MiniGame<World> {
  PaperPlaneGame({Random? rng}) : _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);

  /// Pixels per meter.
  static const double scale = 24;
  static const int throwsPerGame = 3;

  /// Where the camera sits vertically, in pixels (ground is at 0).
  static const double cameraY = -120;
  static const double maxPull = 150;

  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late PlaneFlight flight;
  PlanePhase phase = PlanePhase.aiming;
  int throwNumber = 1;
  final List<int> distances = [];
  int bestThrow = 0;
  int totalStars = 0;
  double phaseTime = 0;
  double time = 0;
  Vector2? dragStart;
  Vector2? dragNow;
  final List<Vector2> trail = [];
  double? _endTimer;

  @override
  String get scoreKey => 'paper_plane';

  @override
  Color backgroundColor() => const Color(0xFF8FD3F4);

  /// World meters to world pixels (y flipped so up is up).
  static Offset px(double x, double y) => Offset(x * scale, -y * scale);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(SchoolView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    throwNumber = 1;
    distances.clear();
    bestThrow = 0;
    totalStars = 0;
    _endTimer = null;
    _newThrow();
  }

  void _newThrow() {
    flight = PlaneFlight(wind: PlaneFlight.windFor(_rng), gustSeed: _rng.nextDouble() * 10, stars: PlaneFlight.starsFor(_rng));
    phase = PlanePhase.aiming;
    phaseTime = 0;
    trail.clear();
    dragStart = dragNow = null;
    camera.viewfinder.position = Vector2(80, cameraY);
    _updateStatus();
  }

  String get windText {
    final w = flight.wind;
    if (w.abs() < 0.4) return 'calm';
    return '${w > 0 ? 'tailwind' : 'headwind'} ${w.abs().toStringAsFixed(1)} m/s';
  }

  void _updateStatus() {
    status.value = switch (phase) {
      PlanePhase.aiming => 'Throw $throwNumber/$throwsPerGame · $windText',
      PlanePhase.flying => '${flight.distance.toStringAsFixed(0)} m${flight.holding ? ' · nose up' : ''}',
      PlanePhase.landed => 'Throw $throwNumber: ${flight.distance.toStringAsFixed(1)} m',
    };
  }

  /// The aim from the current drag: angle in radians and power 0–1.
  (double, double)? get aim {
    final a = dragStart, b = dragNow;
    if (a == null || b == null) return null;
    final pull = a - b;
    final power = (pull.length / maxPull).clamp(0.0, 1.0);
    final angle = atan2(-pull.y, pull.x).clamp(-0.5, 1.2);
    return (angle, power);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (phase != PlanePhase.aiming || paused || isGameOver.value) return;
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
    final a = aim;
    dragStart = dragNow = null;
    if (a == null || phase != PlanePhase.aiming) return;
    final (angle, power) = a;
    if (power < 0.08) return;
    flight.throwPlane(angle, power);
    phase = PlanePhase.flying;
    phaseTime = 0;
    buzz();
    sfx(Sfx.whoosh);
  }

  @override
  void onPress() {
    if (phase == PlanePhase.flying) {
      flight.holding = true;
      sfx(Sfx.swing, volume: 0.35);
    }
  }

  @override
  void onRelease() => flight.holding = false;

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    phaseTime += dt;

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 0.6) endGame();
      return;
    }

    switch (phase) {
      case PlanePhase.aiming:
        break;
      case PlanePhase.flying:
        final steps = (min(dt, 1 / 20) / (1 / 120)).ceil();
        for (var i = 0; i < steps; i++) {
          final ev = flight.step(min(dt, 1 / 20) / steps);
          if (ev.stars > 0) {
            totalStars += ev.stars;
            addScore(10 * ev.stars);
            buzz();
            sfx(Sfx.star);
            final p = px(flight.pos.x, flight.pos.y);
            world.add(Burst(at: Vector2(p.dx, p.dy), color: const Color(0xFFFFD447), count: 12, speed: 120));
            world.add(FloatingText('+10', at: Vector2(p.dx, p.dy - 26), color: const Color(0xFFFFD447), fontSize: 18));
          }
          if (ev.landed) {
            _landed();
            break;
          }
        }
        if (trail.isEmpty || (trail.last.x - flight.pos.x).abs() > 0.6) trail.add(flight.pos.clone());
        _updateStatus();
      case PlanePhase.landed:
        if (phaseTime > 1.8) {
          if (throwNumber >= throwsPerGame) {
            status.value = 'Total ${distances.fold(0, (a, b) => a + b)} m';
            _endTimer = 0;
          } else {
            throwNumber++;
            _newThrow();
          }
        }
    }
    _followCamera(dt);
  }

  void _landed() {
    final d = flight.distance.floor();
    distances.add(d);
    addScore(d);
    final record = d > bestThrow;
    bestThrow = max(bestThrow, d);
    phase = PlanePhase.landed;
    phaseTime = 0;
    buzz(heavy: true);
    sfx(record && throwNumber > 1 ? Sfx.cheer : Sfx.skid);
    final p = px(flight.pos.x, 0);
    world.add(Burst(at: Vector2(p.dx, p.dy), color: const Color(0xFFFFFFFF), count: 14, speed: 100));
    world.add(FloatingText('$d m${record && throwNumber > 1 ? '  best!' : ''}', at: Vector2(p.dx, p.dy - 60), color: const Color(0xFF263238), fontSize: 30, rise: 40, life: 1.6));
    _updateStatus();
  }

  void _followCamera(double dt) {
    final targetX = phase == PlanePhase.aiming ? 80.0 : max(80.0, flight.pos.x * scale + 70);
    final view = camera.viewfinder.position;
    view.x += (targetX - view.x) * min(1.0, dt * 4);
    view.y = cameraY;
    // The getter returns a copy, so the new position must be assigned back.
    camera.viewfinder.position = view;
  }
}

/// Draws the sky, the school grounds, the plane and the aim.
class SchoolView extends Component with HasGameReference<PaperPlaneGame> {
  static const double s = PaperPlaneGame.scale;

  @override
  void render(Canvas canvas) {
    final g = game;
    final view = g.camera.visibleWorldRect;
    final camX = view.center.dx;

    _sky(canvas, view);
    _clouds(canvas, view, camX);
    _hills(canvas, view, camX);
    _ground(canvas, view);
    _scenery(canvas, view);
    _updrafts(canvas, view, g.time);
    _school(canvas);
    _markers(canvas, view);
    _stars(canvas, g.time);
    _trail(canvas);
    _plane(canvas);
    _aim(canvas);
    _windSock(canvas, view);
    _throwCard(canvas, view);
  }

  void _sky(Canvas canvas, Rect view) {
    canvas.drawRect(
      view,
      Paint()..shader = ui.Gradient.linear(view.topCenter, Offset(view.center.dx, 0), [const Color(0xFF6EC6F5), const Color(0xFFD8F1FF)]),
    );
  }

  void _clouds(Canvas canvas, Rect view, double camX) {
    final paint = Paint()..color = const Color(0xDDFFFFFF);
    for (var i = -2; i < 8; i++) {
      final x = i * 260.0 + camX * 0.85 - (camX * 0.85 % 260) + (i * 97 % 120);
      final y = -330.0 - (i * 53 % 90);
      for (final (dx, dy, r) in const [(0.0, 0.0, 26.0), (28.0, -10.0, 32.0), (58.0, 0.0, 24.0), (30.0, 8.0, 22.0)]) {
        canvas.drawCircle(Offset(x + dx, y + dy), r, paint);
      }
    }
  }

  void _hills(Canvas canvas, Rect view, double camX) {
    final off = camX * 0.7;
    final path = Path()..moveTo(view.left, 0);
    for (var x = view.left; x <= view.right + 10; x += 10) {
      final wx = x - off;
      path.lineTo(x, -70 - sin(wx * 0.006) * 40 - sin(wx * 0.017) * 14);
    }
    path
      ..lineTo(view.right, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFA7D7A0));
  }

  void _ground(Canvas canvas, Rect view) {
    canvas.drawRect(Rect.fromLTRB(view.left, 0, view.right, view.bottom), Paint()..color = const Color(0xFF7CC26B));
    // Mowing stripes.
    final stripe = Paint()..color = const Color(0xFF72B862);
    for (var x = (view.left / 60).floor() * 60.0; x < view.right; x += 120) {
      canvas.drawRect(Rect.fromLTRB(x, 0, x + 60, view.bottom), stripe);
    }
    canvas.drawRect(Rect.fromLTRB(view.left, -3, view.right, 3), Paint()..color = const Color(0xFF5FA650));
  }

  /// Field features along the way, in meters.
  void _scenery(Canvas canvas, Rect view) {
    bool visible(double x0, double x1) => x1 * s > view.left - 50 && x0 * s < view.right + 50;

    // Flagpole with a school pennant.
    if (visible(11, 13)) {
      final base = PaperPlaneGame.px(12, 0);
      canvas.drawRect(Rect.fromLTWH(base.dx - 2, base.dy - 9 * s, 4, 9 * s), Paint()..color = const Color(0xFFB0BEC5));
      final top = base.translate(2, -9 * s);
      final wave = sin(game.time * 4) * 4;
      canvas.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(top.dx + 30, top.dy + 6 + wave, top.dx + 56, top.dy + 14)
          ..lineTo(top.dx, top.dy + 28)
          ..close(),
        Paint()..color = const Color(0xFF1E88E5),
      );
      canvas.drawCircle(top.translate(16, 13), 5, Paint()..color = const Color(0xFFFFD447));
    }

    // Basketball court with two hoops.
    if (visible(38, 52)) {
      final a = PaperPlaneGame.px(38, 0), b = PaperPlaneGame.px(52, 0);
      canvas.drawRect(Rect.fromLTRB(a.dx, -6, b.dx, 10), Paint()..color = const Color(0xFFC96F3C));
      canvas.drawLine(Offset((a.dx + b.dx) / 2, -6), Offset((a.dx + b.dx) / 2, 10), Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 2);
      for (final x in [39.0, 51.0]) {
        final p = PaperPlaneGame.px(x, 0);
        canvas.drawRect(Rect.fromLTWH(p.dx - 2, p.dy - 3.4 * s, 4, 3.4 * s), Paint()..color = const Color(0xFF546E7A));
        canvas.drawRect(Rect.fromCenter(center: p.translate(0, -3.4 * s), width: 30, height: 20), Paint()..color = const Color(0xFFFFFFFF));
        canvas.drawLine(p.translate(-10, -3.0 * s), p.translate(10, -3.0 * s), Paint()
          ..color = const Color(0xFFE53935)
          ..strokeWidth = 3);
      }
    }

    // Canteen.
    if (visible(78, 92)) {
      final a = PaperPlaneGame.px(78, 0);
      final w = 14 * s, h = 3.6 * s;
      canvas.drawRect(Rect.fromLTWH(a.dx, a.dy - h, w, h), Paint()..color = const Color(0xFFFFE0B2));
      canvas.drawPath(
        Path()
          ..moveTo(a.dx - 12, a.dy - h)
          ..lineTo(a.dx + w / 2, a.dy - h - 1.6 * s)
          ..lineTo(a.dx + w + 12, a.dy - h)
          ..close(),
        Paint()..color = const Color(0xFFD84315),
      );
      for (var k = 0; k < 4; k++) {
        canvas.drawRect(Rect.fromLTWH(a.dx + 20 + k * 80, a.dy - h + 22, 50, 34), Paint()..color = const Color(0xFF90CAF9));
      }
      drawCenteredText(canvas, 'KANTIN', Offset(a.dx + w / 2, a.dy - h - 14), size: 16, color: const Color(0xFFFFFFFF));
    }

    // Car park.
    if (visible(126, 144)) {
      const colours = [Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFFFFFFFF), Color(0xFF43A047)];
      for (var k = 0; k < 4; k++) {
        final p = PaperPlaneGame.px(128 + k * 4.2, 0);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.dx, p.dy - 34, 84, 26), const Radius.circular(8)), Paint()..color = colours[k]);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.dx + 16, p.dy - 50, 48, 20), const Radius.circular(8)), Paint()..color = colours[k]);
        canvas.drawRect(Rect.fromLTWH(p.dx + 22, p.dy - 46, 36, 12), Paint()..color = const Color(0xFFB3E5FC));
        for (final wx in [16.0, 66.0]) {
          canvas.drawCircle(Offset(p.dx + wx, p.dy - 8), 8, Paint()..color = const Color(0xFF263238));
        }
      }
    }

    // School gate.
    if (visible(154, 160)) {
      final p = PaperPlaneGame.px(155, 0);
      for (final dx in [0.0, 4.0 * s]) {
        canvas.drawRect(Rect.fromLTWH(p.dx + dx - 8, p.dy - 3.2 * s, 16, 3.2 * s), Paint()..color = const Color(0xFF8D6E63));
      }
      canvas.drawRect(Rect.fromLTWH(p.dx - 12, p.dy - 3.6 * s, 4 * s + 24, 22), Paint()..color = const Color(0xFF5D4037));
      drawCenteredText(canvas, 'SEKOLAH', Offset(p.dx + 2 * s, p.dy - 3.6 * s + 11), size: 13, color: const Color(0xFFFFFFFF));
    }

    // Road and kampung houses beyond the gate, repeating.
    if (view.right > 162 * s) {
      canvas.drawRect(Rect.fromLTRB(max(view.left, 162 * s), 2, view.right, 30), Paint()..color = const Color(0xFF616161));
      for (var x = (max(view.left, 162 * s) / 60).floor() * 60.0; x < view.right; x += 60) {
        canvas.drawRect(Rect.fromLTWH(x, 15, 30, 3), Paint()..color = const Color(0xFFFFFFFF));
      }
      for (var k = (view.left / (9 * s)).floor(); k * 9 * s < view.right; k++) {
        if (k * 9 < 166) continue;
        _house(canvas, PaperPlaneGame.px(k * 9.0, 0), k);
      }
    }

    for (final t in SchoolGrounds.trees) {
      if (!visible(t.x - 4, t.x + 4)) continue;
      _tree(canvas, t);
    }
    // More trees out past the last one, every 34 m.
    for (var k = 6; k < 40; k++) {
      final x = 140.0 + k * 34;
      if (visible(x - 4, x + 4)) _tree(canvas, Tree(x, 5.0 + (k % 3) * 0.4, 2.5));
    }
  }

  void _house(Canvas canvas, Offset base, int k) {
    final w = 4.4 * s, h = 2.6 * s;
    final colour = const [Color(0xFFFFCC80), Color(0xFFB2DFDB), Color(0xFFF8BBD0)][k % 3];
    canvas.drawRect(Rect.fromLTWH(base.dx, base.dy - 0.8 * s, 6, 0.8 * s), Paint()..color = const Color(0xFF6D4C41));
    canvas.drawRect(Rect.fromLTWH(base.dx + w - 6, base.dy - 0.8 * s, 6, 0.8 * s), Paint()..color = const Color(0xFF6D4C41));
    canvas.drawRect(Rect.fromLTWH(base.dx, base.dy - 0.8 * s - h, w, h), Paint()..color = colour);
    canvas.drawPath(
      Path()
        ..moveTo(base.dx - 10, base.dy - 0.8 * s - h)
        ..lineTo(base.dx + w / 2, base.dy - 0.8 * s - h - 1.6 * s)
        ..lineTo(base.dx + w + 10, base.dy - 0.8 * s - h)
        ..close(),
      Paint()..color = const Color(0xFF795548),
    );
    canvas.drawRect(Rect.fromLTWH(base.dx + w / 2 - 12, base.dy - 0.8 * s - 40, 24, 40), Paint()..color = const Color(0xFF8D6E63));
  }

  void _tree(Canvas canvas, Tree t) {
    final base = PaperPlaneGame.px(t.x, 0);
    final top = PaperPlaneGame.px(t.x, t.canopyY);
    canvas.drawRect(Rect.fromLTRB(base.dx - 7, top.dy, base.dx + 7, base.dy), Paint()..color = const Color(0xFF795548));
    final r = t.radius * s;
    canvas.drawCircle(top, r, Paint()..color = const Color(0xFF388E3C));
    canvas.drawCircle(top.translate(-r * 0.5, r * 0.2), r * 0.7, Paint()..color = const Color(0xFF43A047));
    canvas.drawCircle(top.translate(r * 0.45, -r * 0.25), r * 0.6, Paint()..color = const Color(0xFF4CAF50));
  }

  /// Warm air shimmers upward.
  void _updrafts(Canvas canvas, Rect view, double time) {
    for (final u in SchoolGrounds.updrafts) {
      final a = PaperPlaneGame.px(u.left, 0), b = PaperPlaneGame.px(u.right, u.top);
      if (b.dx < view.left || a.dx > view.right) continue;
      final rect = Rect.fromLTRB(a.dx, b.dy, b.dx, a.dy);
      canvas.drawRect(rect, Paint()
        ..shader = ui.Gradient.linear(rect.bottomCenter, rect.topCenter, [const Color(0x33FFB74D), const Color(0x00FFB74D)]));
      final wave = Paint()
        ..color = const Color(0x66FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (var k = 0; k < 5; k++) {
        final x = rect.left + rect.width * (k + 0.5) / 5;
        final y0 = rect.bottom - ((time * 50 + k * 40) % rect.height);
        final path = Path()..moveTo(x, y0);
        for (var d = 0.0; d < 60; d += 6) {
          path.lineTo(x + sin((y0 - d) * 0.15) * 4, y0 - d);
        }
        canvas.drawPath(path, wave);
      }
      drawCenteredText(canvas, 'warm air', Offset(rect.center.dx, rect.bottom - 18), size: 12, color: const Color(0xCCFFFFFF), weight: FontWeight.w700);
    }
  }

  void _school(Canvas canvas) {
    // Two-storey block; the launch window is on the right end, upstairs.
    final base = PaperPlaneGame.px(-16, 0);
    final w = 16 * s, h = 9.5 * s;
    canvas.drawRect(Rect.fromLTWH(base.dx, base.dy - h, w, h), Paint()..color = const Color(0xFFFFF3E0));
    canvas.drawRect(Rect.fromLTWH(base.dx, base.dy - h - 14, w + 10, 14), Paint()..color = const Color(0xFF1565C0));
    canvas.drawRect(Rect.fromLTWH(base.dx, base.dy - 4.8 * s, w, 8), Paint()..color = const Color(0xFF90A4AE));
    for (var floor = 0; floor < 2; floor++) {
      for (var k = 0; k < 5; k++) {
        final win = Rect.fromLTWH(base.dx + 14 + k * 74, base.dy - (floor == 0 ? 3.6 : 8.2) * s, 52, 2.4 * s);
        canvas.drawRect(win, Paint()..color = const Color(0xFF90CAF9));
        canvas.drawRect(win, Paint()
          ..color = const Color(0xFF546E7A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
        canvas.drawLine(win.topCenter, win.bottomCenter, Paint()
          ..color = const Color(0xFF546E7A)
          ..strokeWidth = 2);
      }
    }
    // The open launch window and its sill.
    final sill = PaperPlaneGame.px(0, SchoolGrounds.windowHeight);
    canvas.drawRect(Rect.fromLTWH(sill.dx - 44, sill.dy - 58, 44, 58), Paint()..color = const Color(0xFF37474F));
    canvas.drawRect(Rect.fromLTWH(sill.dx - 48, sill.dy, 56, 8), Paint()..color = const Color(0xFF8D6E63));
    drawCenteredText(canvas, '5 Bestari', PaperPlaneGame.px(-8, 9.5).translate(0, 22), size: 14, color: const Color(0xFF1565C0));
  }

  void _markers(Canvas canvas, Rect view) {
    final g = game;
    final first = max(10, (view.left / s / 10).floor() * 10);
    for (var m = first; m * s < view.right + 40; m += 10) {
      final p = PaperPlaneGame.px(m.toDouble(), 0);
      final big = m % 50 == 0;
      canvas.drawLine(p, p.translate(0, big ? 34 : 18), Paint()
        ..color = const Color(0xCCFFFFFF)
        ..strokeWidth = big ? 3 : 2);
      drawCenteredText(canvas, '${m}m', p.translate(0, big ? 50 : 30), size: big ? 16 : 12, color: const Color(0xEEFFFFFF));
    }
    // A flag where your best throw landed.
    if (g.bestThrow > 0) {
      final p = PaperPlaneGame.px(g.bestThrow.toDouble(), 0);
      canvas.drawLine(p, p.translate(0, -60), Paint()
        ..color = const Color(0xFF263238)
        ..strokeWidth = 2);
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy - 60)
          ..lineTo(p.dx + 30, p.dy - 52)
          ..lineTo(p.dx, p.dy - 44)
          ..close(),
        Paint()..color = const Color(0xFFFFD447),
      );
      drawCenteredText(canvas, 'best', p.translate(16, -72), size: 11, color: const Color(0xFF263238));
    }
  }

  void _stars(Canvas canvas, double time) {
    for (final st in game.flight.stars) {
      final c = PaperPlaneGame.px(st.x, st.y);
      final path = Path();
      final spin = time * 1.5;
      for (var i = 0; i < 10; i++) {
        final a = -pi / 2 + i * pi / 5 + spin;
        final r = i.isEven ? 13.0 : 6.0;
        final p = c + Offset(cos(a) * r, sin(a) * r);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFFFD447));
      canvas.drawPath(path, Paint()
        ..color = const Color(0xFFE0A100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }
  }

  void _trail(Canvas canvas) {
    final dot = Paint()..color = const Color(0x88FFFFFF);
    for (var i = 0; i < game.trail.length; i += 2) {
      final t = game.trail[i];
      canvas.drawCircle(PaperPlaneGame.px(t.x, t.y), 2, dot);
    }
  }

  void _plane(Canvas canvas) {
    final f = game.flight;
    final c = PaperPlaneGame.px(f.pos.x, f.pos.y);
    // Shadow on the ground, smaller the higher it flies.
    final shadowW = max(10.0, 34 - f.pos.y * 2);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, 2), width: shadowW, height: 6), Paint()..color = const Color(0x33000000));
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-f.pitch);
    final body = Path()
      ..moveTo(24, 0)
      ..lineTo(-18, -12)
      ..lineTo(-12, 0)
      ..lineTo(-18, 4)
      ..close();
    final wing = Path()
      ..moveTo(24, 0)
      ..lineTo(-12, 0)
      ..lineTo(-16, 10)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(wing, Paint()..color = const Color(0xFFE3F2FD));
    final edge = Paint()
      ..color = const Color(0xFF546E7A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(body, edge);
    canvas.drawPath(wing, edge);
    canvas.restore();
  }

  void _aim(Canvas canvas) {
    final g = game;
    final a = g.aim;
    if (a == null || g.phase != PlanePhase.aiming) {
      if (g.phase == PlanePhase.aiming && g.phaseTime > 0.6) {
        final p = PaperPlaneGame.px(g.flight.pos.x, g.flight.pos.y);
        drawCenteredText(canvas, 'Drag back to aim, let go to throw', p.translate(80, 70), size: 14, color: const Color(0xFF263238));
      }
      return;
    }
    final (angle, power) = a;
    final start = PaperPlaneGame.px(g.flight.pos.x, g.flight.pos.y);
    final dir = Offset(cos(angle), -sin(angle));
    final len = 40 + power * 140;
    final colour = Color.lerp(const Color(0xFF43A047), const Color(0xFFE53935), power)!;
    for (var d = 26.0; d < len; d += 12) {
      canvas.drawCircle(start + dir * d, 3, Paint()..color = colour);
    }
    final tip = start + dir * len;
    final side = Offset(-dir.dy, dir.dx);
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx + dir.dx * 12, tip.dy + dir.dy * 12)
        ..lineTo(tip.dx + side.dx * 8, tip.dy + side.dy * 8)
        ..lineTo(tip.dx - side.dx * 8, tip.dy - side.dy * 8)
        ..close(),
      Paint()..color = colour,
    );
    drawCenteredText(canvas, '${(angle * 180 / pi).round()}°  ${(power * 100).round()}%', start.translate(70, 54), size: 15, color: const Color(0xFF263238));
  }

  /// A windsock in the corner showing which way the wind blows.
  void _windSock(Canvas canvas, Rect view) {
    final w = game.flight.wind;
    final at = Offset(view.left + 60, view.bottom - 70);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(30, 6), width: 140, height: 56), const Radius.circular(14)), Paint()..color = const Color(0x55FFFFFF));
    canvas.drawLine(at.translate(-20, -18), at.translate(-20, 24), Paint()
      ..color = const Color(0xFF546E7A)
      ..strokeWidth = 3);
    final dir = w >= 0 ? 1.0 : -1.0;
    final strength = (w.abs() / 4).clamp(0.15, 1.0);
    final droop = (1 - strength) * 14;
    final flap = sin(game.time * 8) * 2 * strength;
    final sock = Path()
      ..moveTo(-20 + at.dx, at.dy - 16)
      ..lineTo(at.dx - 20 + dir * 40 * strength + 6 * dir, at.dy - 10 + droop + flap)
      ..lineTo(at.dx - 20 + dir * 40 * strength + 6 * dir, at.dy - 2 + droop + flap)
      ..lineTo(-20 + at.dx, at.dy - 4)
      ..close();
    canvas.drawPath(sock, Paint()..color = const Color(0xFFFF7043));
    drawCenteredText(canvas, game.windText, at.translate(44, 16), size: 11, color: const Color(0xFF263238));
  }

  void _throwCard(Canvas canvas, Rect view) {
    final g = game;
    final at = Offset(view.right - 76, view.bottom - 70);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 130, height: 56), const Radius.circular(14)), Paint()..color = const Color(0x55FFFFFF));
    for (var k = 0; k < PaperPlaneGame.throwsPerGame; k++) {
      final done = k < g.distances.length;
      final current = k == g.distances.length;
      final c = at.translate((k - 1) * 40.0, -6);
      canvas.drawCircle(c, 14, Paint()..color = done ? const Color(0xFFFFFFFF) : (current ? const Color(0xFFFFD447) : const Color(0x66FFFFFF)));
      drawCenteredText(canvas, done ? '${g.distances[k]}' : '${k + 1}', c, size: done ? 11 : 13, color: const Color(0xFF263238));
    }
    drawCenteredText(canvas, 'throws', at.translate(0, 18), size: 11, color: const Color(0xFF263238));
  }
}
