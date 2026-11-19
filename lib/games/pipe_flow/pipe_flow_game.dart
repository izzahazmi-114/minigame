import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'pipe_logic.dart';

/// Pipe Flow: rotate pipe tiles so water from the well reaches every flower
/// before time runs out. Each level is bigger than the last.
class PipeFlowGame extends FlameGame with TapCallbacks, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const double boardSize = 380;

  final Random _rng = Random();
  final ValueNotifier<String> status = ValueNotifier('');
  late PipeBoard board;
  Set<int> watered = {};
  int level = 1;
  double timeLeft = 0;
  double _clearPause = 0;
  final Map<int, double> spin = {};

  @override
  String get scoreKey => 'pipe_flow';

  @override
  Color backgroundColor() => const Color(0xFF8BC48A);

  double get cell => boardSize / board.size;
  Vector2 get origin => Vector2(-boardSize / 2, -boardSize / 2 + 20);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(PipeView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    _startLevel();
  }

  void _startLevel() {
    final size = min(4 + (level + 1) ~/ 2, 8);
    board = PipeBoard.generate(size, _rng);
    watered = board.watered();
    timeLeft = 30.0 + size * size * 1.2;
    _clearPause = 0;
    spin.clear();
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Level $level  ·  ${timeLeft.ceil()}s';
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver.value || paused || _clearPause > 0) return;
    final p = camera.globalToLocal(event.canvasPosition) - origin;
    final x = (p.x / cell).floor(), y = (p.y / cell).floor();
    if (x < 0 || y < 0 || x >= board.size || y >= board.size) return;
    final index = y * board.size + x;
    if (index == board.source) return;

    board.rotate(index);
    sfx(Sfx.click);
    spin[index] = (spin[index] ?? 0) - pi / 2;
    final before = watered;
    watered = board.watered();

    for (final f in board.flowers) {
      if (watered.contains(f) && !before.contains(f)) {
        sfx(Sfx.pour, volume: 0.6);
        world.add(Burst(at: cellCenter(f), color: const Color(0xFFFF7BAC), count: 10, speed: 100, size: 3));
      }
    }

    if (board.isSolved) {
      addScore(10 * level + timeLeft.ceil());
      sfx(Sfx.success);
      _clearPause = 1.3;
      status.value = 'Level $level done!';
    }
  }

  Vector2 cellCenter(int index) =>
      origin + Vector2((index % board.size + 0.5) * cell, (index ~/ board.size + 0.5) * cell);

  @override
  void update(double dt) {
    super.update(dt);
    // Ease each spun tile back to its true angle.
    spin.updateAll((_, a) => a * pow(0.0005, dt));
    spin.removeWhere((_, a) => a.abs() < 0.01);

    if (isGameOver.value) return;
    if (_clearPause > 0) {
      _clearPause -= dt;
      if (_clearPause <= 0) {
        level++;
        _startLevel();
      }
      return;
    }
    final before = timeLeft.ceil();
    timeLeft = max(0, timeLeft - dt);
    if (timeLeft.ceil() != before) _updateStatus();
    if (timeLeft <= 0) endGame();
  }
}

class PipeView extends Component with HasGameReference<PipeFlowGame> {
  final Paint _soil = Paint()..color = const Color(0xFF8A5C3B);
  final Paint _soilDark = Paint()..color = const Color(0xFF7A4F31);
  final Paint _dry = Paint()
    ..color = const Color(0xFFB9A48C)
    ..strokeCap = StrokeCap.round;
  final Paint _wet = Paint()
    ..color = const Color(0xFF3FA9F5)
    ..strokeCap = StrokeCap.round;
  final Paint _rim = Paint()
    ..color = const Color(0xFF5B4636)
    ..strokeCap = StrokeCap.round;

  @override
  void render(Canvas canvas) {
    final g = game;
    final b = g.board;
    final c = g.cell;
    final o = g.origin;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(o.x - 8, o.y - 8, PipeFlowGame.boardSize + 16, PipeFlowGame.boardSize + 16),
          const Radius.circular(14)),
      Paint()..color = const Color(0xFF5E3F28),
    );

    for (var i = 0; i < b.pipes.length; i++) {
      final center = g.cellCenter(i);
      final x = i % b.size, y = i ~/ b.size;
      canvas.drawRect(Rect.fromCenter(center: center.toOffset(), width: c, height: c), (x + y).isEven ? _soil : _soilDark);

      canvas.save();
      canvas.translate(center.x, center.y);
      canvas.rotate(g.spin[i] ?? 0);
      _drawPipe(canvas, b.pipes[i], c, g.watered.contains(i));
      canvas.restore();

      if (i == b.source) _drawWell(canvas, center, c);
      if (b.isFlower(i)) _drawFlower(canvas, center, c, g.watered.contains(i));
    }
  }

  void _drawPipe(Canvas canvas, int mask, double c, bool wet) {
    final ends = <Offset>[
      if (mask & north != 0) Offset(0, -c / 2),
      if (mask & east != 0) Offset(c / 2, 0),
      if (mask & south != 0) Offset(0, c / 2),
      if (mask & west != 0) Offset(-c / 2, 0),
    ];
    _rim.strokeWidth = c * 0.34;
    final inner = (wet ? _wet : _dry)..strokeWidth = c * 0.22;
    for (final e in ends) {
      canvas.drawLine(Offset.zero, e, _rim);
    }
    canvas.drawCircle(Offset.zero, c * 0.17, Paint()..color = _rim.color);
    for (final e in ends) {
      canvas.drawLine(Offset.zero, e, inner);
    }
    canvas.drawCircle(Offset.zero, c * 0.11, Paint()..color = inner.color);
  }

  void _drawWell(Canvas canvas, Vector2 p, double c) {
    canvas.drawCircle(p.toOffset(), c * 0.32, Paint()..color = const Color(0xFF9E9E9E));
    canvas.drawCircle(p.toOffset(), c * 0.22, Paint()..color = const Color(0xFF1E88E5));
    canvas.drawCircle(p.toOffset() - Offset(c * 0.06, c * 0.06), c * 0.06, Paint()..color = const Color(0xAAFFFFFF));
  }

  void _drawFlower(Canvas canvas, Vector2 p, double c, bool wet) {
    final center = p.toOffset();
    final petal = Paint()..color = wet ? const Color(0xFFFF7BAC) : const Color(0xFF9C8C7A);
    final r = c * (wet ? 0.13 : 0.1);
    for (var k = 0; k < 5; k++) {
      final a = k * 2 * pi / 5 - pi / 2;
      canvas.drawCircle(center + Offset(cos(a), sin(a)) * r * 1.3, r, petal);
    }
    canvas.drawCircle(center, r * 0.9, Paint()..color = wet ? const Color(0xFFFFD447) : const Color(0xFF6E6152));
  }
}
