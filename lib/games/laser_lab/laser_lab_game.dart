import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'laser_logic.dart';

/// Laser Lab: tap mirrors to flip them and bounce the laser through every
/// crystal before the timer runs out.
class LaserLabGame extends FlameGame with TapCallbacks, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const double boardSize = 380;

  final Random _rng = Random();
  final ValueNotifier<String> status = ValueNotifier('');
  late LaserBoard board;
  Set<Cell> lit = {};
  int level = 1;
  double timeLeft = 0;
  double _clearPause = 0;
  final Map<Cell, double> flipAnim = {};

  @override
  String get scoreKey => 'laser_lab';

  @override
  Color backgroundColor() => const Color(0xFF0E1A1F);

  double get cell => boardSize / board.size;
  Vector2 get origin => Vector2(-boardSize / 2, -boardSize / 2 + 20);
  Vector2 cellCenter(Cell c) => origin + Vector2((c.x + 0.5) * cell, (c.y + 0.5) * cell);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(LabView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    _startLevel();
  }

  void _startLevel() {
    board = LaserBoard.generate(level, _rng);
    lit = board.litTargets();
    timeLeft = 40.0 + board.mirrors.length * 3;
    _clearPause = 0;
    flipAnim.clear();
    _updateStatus();
  }

  void _updateStatus() => status.value = 'Level $level  ·  ${timeLeft.ceil()}s';

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver.value || paused || _clearPause > 0) return;
    final p = camera.globalToLocal(event.canvasPosition) - origin;
    final c = (x: (p.x / cell).floor(), y: (p.y / cell).floor());
    if (!board.mirrors.containsKey(c)) return;

    board.flip(c);
    flipAnim[c] = 0.15;
    sfx(Sfx.click);
    final before = lit;
    lit = board.litTargets();
    if (lit.difference(before).isNotEmpty) sfx(Sfx.ding, volume: 0.5);
    for (final t in lit.difference(before)) {
      world.add(Burst(at: cellCenter(t), color: const Color(0xFF7CFFCB), count: 10, speed: 110, size: 3));
    }
    if (board.isSolved) {
      addScore(10 * level + timeLeft.ceil());
      sfx(Sfx.success);
      _clearPause = 1.3;
      status.value = 'Level $level done!';
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    flipAnim.updateAll((_, t) => t - dt);
    flipAnim.removeWhere((_, t) => t <= 0);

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

class LabView extends Component with HasGameReference<LaserLabGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final b = g.board;
    final c = g.cell;
    final o = g.origin;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(o.x - 8, o.y - 8, LaserLabGame.boardSize + 16, LaserLabGame.boardSize + 16),
          const Radius.circular(14)),
      Paint()..color = const Color(0xFF1C2E36),
    );
    final grid = Paint()
      ..color = const Color(0xFF2C4652)
      ..strokeWidth = 1;
    for (var i = 0; i <= b.size; i++) {
      canvas.drawLine(Offset(o.x + i * c, o.y), Offset(o.x + i * c, o.y + LaserLabGame.boardSize), grid);
      canvas.drawLine(Offset(o.x, o.y + i * c), Offset(o.x + LaserLabGame.boardSize, o.y + i * c), grid);
    }

    for (final t in b.targets) {
      _drawCrystal(canvas, g.cellCenter(t), c, g.lit.contains(t));
    }

    _drawBeam(canvas);

    for (final entry in b.mirrors.entries) {
      _drawMirror(canvas, g.cellCenter(entry.key), c, entry.value, g.flipAnim[entry.key] ?? 0);
    }

    _drawEmitter(canvas, g.cellCenter(b.emitter), c);
  }

  void _drawBeam(Canvas canvas) {
    final g = game;
    final path = g.board.trace();
    if (path.isEmpty) return;

    // Extend the last segment to the edge of the board so the beam leaves.
    final points = [for (final p in path) g.cellCenter(p).toOffset()];
    final last = path.last;
    var h = g.board.heading;
    for (final p in path) {
      final m = g.board.mirrors[p];
      if (m != null) h = reflect(h, m);
    }
    points.add(g.cellCenter((x: last.x + h.dx, y: last.y + h.dy)).toOffset() - Offset(h.dx * g.cell / 2, h.dy * g.cell / 2));

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final pulse = 0.75 + 0.25 * sin(_time * 8);
    canvas.drawPath(line, Paint()
      ..color = const Color(0xFFFF3B5C).withValues(alpha: 0.45 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawPath(line, Paint()
      ..color = const Color(0xFFFFB3C0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
  }

  void _drawMirror(Canvas canvas, Vector2 p, double c, Mirror m, double anim) {
    final len = c * 0.36;
    final squash = anim > 0 ? (1 - sin(anim / 0.15 * pi)).clamp(0.2, 1.0) : 1.0;
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.scale(squash, 1);
    canvas.drawCircle(Offset.zero, c * 0.42, Paint()..color = const Color(0xFF243A44));
    final dir = m == Mirror.slash ? const Offset(1, -1) : const Offset(1, 1);
    final a = -dir * len, b = dir * len;
    canvas.drawLine(a, b, Paint()
      ..color = const Color(0xFF9FE7FF)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round);
    canvas.drawLine(a, b, Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round);
    canvas.restore();
  }

  void _drawCrystal(Canvas canvas, Vector2 p, double c, bool lit) {
    final r = c * 0.28;
    final path = Path()
      ..moveTo(p.x, p.y - r)
      ..lineTo(p.x + r * 0.7, p.y)
      ..lineTo(p.x, p.y + r)
      ..lineTo(p.x - r * 0.7, p.y)
      ..close();
    if (lit) {
      canvas.drawPath(path, Paint()
        ..color = const Color(0xFF7CFFCB).withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    }
    canvas.drawPath(path, Paint()..color = lit ? const Color(0xFF7CFFCB) : const Color(0xFF3E6B66));
    canvas.drawPath(path, Paint()
      ..color = const Color(0xAAFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
  }

  void _drawEmitter(Canvas canvas, Vector2 p, double c) {
    final r = Rect.fromCenter(center: p.toOffset(), width: c * 0.7, height: c * 0.5);
    canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..color = const Color(0xFF8A9BA8));
    canvas.drawCircle(Offset(r.right, p.y), c * 0.1, Paint()..color = const Color(0xFFFF3B5C));
  }
}
