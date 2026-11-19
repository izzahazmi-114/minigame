import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'highway_logic.dart';

/// Highway Dash: weave through evening traffic on a four-lane road.
class HighwayDashGame extends FlameGame with TapCallbacks, DragCallbacks, KeyboardEvents, MiniGame<World> {
  HighwayDashGame({Random? rng}) : road = Highway(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const List<Color> paints = [Color(0xFF42A5F5), Color(0xFFFFCA28), Color(0xFFAB47BC), Color(0xFF26A69A), Color(0xFFEF5350)];

  final Highway road;
  final ValueNotifier<String> status = ValueNotifier('');

  int _scored = 0;
  double _dragX = 0;
  double? _crashTimer;
  double time = 0;

  @override
  String get scoreKey => 'highway_dash';

  @override
  Color backgroundColor() => const Color(0xFF2E5E3A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(HighwayView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    road.reset();
    _scored = 0;
    _crashTimer = null;
    _updateStatus();
  }

  int get kmh => (road.speed * 0.3).round();

  void _updateStatus() => status.value = '$kmh km/h · ${road.meters} m';

  void steer(int dir) {
    if (isGameOver.value || paused || _crashTimer != null) return;
    final before = road.lane;
    road.steer(dir);
    if (road.lane != before) {
      buzz();
      sfx(Sfx.swing, volume: 0.45);
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    final p = camera.globalToLocal(event.canvasPosition);
    steer(p.x < road.x ? -1 : 1);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragX = 0;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    _dragX += event.canvasDelta.x;
    if (_dragX.abs() > 36) {
      steer(_dragX > 0 ? 1 : -1);
      _dragX = 0;
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final left = {LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA}.contains(event.logicalKey);
    final right = {LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.keyD}.contains(event.logicalKey);
    if (!left && !right) return KeyEventResult.ignored;
    if (event is KeyDownEvent) steer(left ? -1 : 1);
    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    time += dt;

    final crash = _crashTimer;
    if (crash != null) {
      _crashTimer = crash + dt;
      if (_crashTimer! > 1.1) endGame();
      return;
    }

    final coins = road.step(min(dt, 1 / 30));
    if (coins > 0) {
      addScore(5 * coins);
      buzz();
      sfx(Sfx.coin);
      world.add(FloatingText('+5', at: Vector2(road.x, Highway.playerY - 60), color: const Color(0xFFFFD447), fontSize: 20));
    }
    final m = road.meters;
    if (m > _scored) {
      addScore(m - _scored);
      _scored = m;
    }
    _updateStatus();

    if (road.crashed) {
      _crashTimer = 0;
      shake(12);
      buzz(heavy: true);
      sfx(Sfx.crash);
      world.add(Burst(at: Vector2(road.x, Highway.playerY - 30), color: const Color(0xFFFF7043), count: 30, speed: 240, size: 5));
      world.add(Burst(at: Vector2(road.x, Highway.playerY - 30), color: const Color(0xFFFFFFFF), count: 14, speed: 160));
      status.value = 'Crash! ${road.meters} m';
    }
  }
}

class HighwayView extends Component with HasGameReference<HighwayDashGame> {
  static const double roadHalf = Highway.laneWidth * Highway.lanes / 2;

  @override
  void render(Canvas canvas) {
    final g = game;
    final r = g.road;
    final view = g.camera.visibleWorldRect;

    // Grass with scrolling verges, bushes and lamp posts.
    canvas.drawRect(view, Paint()..color = const Color(0xFF2E5E3A));
    final scroll = r.distance;
    final rng = Random(11);
    for (var i = 0; i < 26; i++) {
      final side = i.isEven ? -1 : 1;
      final x = side * (roadHalf + 18 + rng.nextDouble() * 20);
      final y = (rng.nextDouble() * 900 + scroll * 1.0) % 900 - 450;
      canvas.drawCircle(Offset(x, y), 9 + rng.nextDouble() * 6, Paint()..color = const Color(0xFF3F7D4C));
    }

    final roadRect = Rect.fromLTRB(-roadHalf, view.top, roadHalf, view.bottom);
    canvas.drawRect(roadRect.inflate(6), Paint()..color = const Color(0xFF9E9E9E));
    canvas.drawRect(roadRect, Paint()..color = const Color(0xFF3A3B47));
    final edge = Paint()
      ..color = const Color(0xFFF5F5F5)
      ..strokeWidth = 4;
    canvas.drawLine(Offset(-roadHalf + 4, view.top), Offset(-roadHalf + 4, view.bottom), edge);
    canvas.drawLine(Offset(roadHalf - 4, view.top), Offset(roadHalf - 4, view.bottom), edge);
    final dash = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 4;
    final off = scroll % 80;
    for (var l = 1; l < Highway.lanes; l++) {
      final x = -roadHalf + l * Highway.laneWidth;
      for (var y = view.top - 80 + off; y < view.bottom; y += 80) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 40), dash);
      }
    }

    // Streetlights pass by.
    for (var i = 0; i < 4; i++) {
      final y = (i * 220 + scroll) % 880 - 440;
      for (final side in [-1.0, 1.0]) {
        final x = side * (roadHalf + 12);
        canvas.drawCircle(Offset(x - side * 14, y), 30, Paint()..color = const Color(0x18FFF59D));
        canvas.drawCircle(Offset(x, y), 5, Paint()..color = const Color(0xFF616161));
        canvas.drawCircle(Offset(x - side * 10, y), 4, Paint()..color = const Color(0xFFFFF59D));
      }
    }

    for (final c in r.coins) {
      final x = Highway.laneX(c.lane);
      final squeeze = cos(g.time * 5 + c.y * 0.02).abs();
      canvas.drawOval(Rect.fromCenter(center: Offset(x, c.y), width: 22 * max(0.15, squeeze), height: 22), Paint()..color = const Color(0xFFFFC107));
      canvas.drawOval(Rect.fromCenter(center: Offset(x, c.y), width: 12 * max(0.15, squeeze), height: 12), Paint()..color = const Color(0xFFFFE082));
    }

    for (final c in r.cars) {
      _car(canvas, Highway.laneX(c.lane), c.y, HighwayDashGame.paints[c.paint], player: false);
    }

    if (!r.crashed || g.time % 0.2 < 0.1) {
      final tilt = (Highway.laneX(r.lane) - r.x) * -0.004;
      canvas.save();
      canvas.translate(r.x, Highway.playerY);
      canvas.rotate(tilt);
      _car(canvas, 0, 0, const Color(0xFFE53935), player: true);
      canvas.restore();
    }
  }

  /// A top-down car facing up. Traffic shows tail lights; yours shows
  /// headlight beams.
  void _car(Canvas canvas, double x, double y, Color body, {required bool player}) {
    const w = Highway.carWidth, h = Highway.carLength;
    final rect = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
    if (player) {
      final beam = Path()
        ..moveTo(x - 14, y - h / 2)
        ..lineTo(x - 34, y - h / 2 - 130)
        ..lineTo(x + 34, y - h / 2 - 130)
        ..lineTo(x + 14, y - h / 2)
        ..close();
      canvas.drawPath(beam, Paint()..color = const Color(0x22FFF9C4));
    }
    canvas.drawRRect(RRect.fromRectAndRadius(rect.shift(const Offset(3, 5)), const Radius.circular(12)), Paint()..color = const Color(0x55000000));
    final wheel = Paint()..color = const Color(0xFF1B1B1B);
    for (final dy in [-h * 0.3, h * 0.3]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x - w / 2, y + dy), width: 8, height: 16), const Radius.circular(3)), wheel);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x + w / 2, y + dy), width: 8, height: 16), const Radius.circular(3)), wheel);
    }
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)), Paint()..color = body);
    final glass = Paint()..color = const Color(0xFF263238);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rect.left + 6, rect.top + 16, w - 12, 16), const Radius.circular(5)), glass);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rect.left + 7, rect.bottom - 24, w - 14, 11), const Radius.circular(4)), glass);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(rect.left + 8, rect.top + 34, w - 16, 22), const Radius.circular(4)),
      Paint()..color = const Color(0x22FFFFFF),
    );
    final front = Paint()..color = const Color(0xFFFFF9C4);
    final back = Paint()..color = const Color(0xFFFF1744);
    canvas.drawCircle(Offset(rect.left + 8, rect.top + 5), 3.5, front);
    canvas.drawCircle(Offset(rect.right - 8, rect.top + 5), 3.5, front);
    canvas.drawCircle(Offset(rect.left + 8, rect.bottom - 4), 3.5, back);
    canvas.drawCircle(Offset(rect.right - 8, rect.bottom - 4), 3.5, back);
    if (player) {
      canvas.drawRect(Rect.fromLTWH(x - 4, rect.top + 2, 8, h - 4), Paint()..color = const Color(0x55FFFFFF));
    }
  }
}
