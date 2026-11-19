import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'flood_logic.dart';

/// Color Flood: pick colours to spread from the corner until you own the
/// whole board.
class ColorFloodGame extends FlameGame with TapCallbacks, MiniGame<World> {
  ColorFloodGame({Random? rng}) : flood = ColorFlood(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const List<Color> palette = [
    Color(0xFFFF6B6B),
    Color(0xFFFFC94A),
    Color(0xFF4CD9A0),
    Color(0xFF4FA3FF),
    Color(0xFF9B6BFF),
    Color(0xFFFF8AD8),
  ];
  static const double boardWidth = 364;
  static const double boardCenterY = -30;
  static const double buttonY = 300;

  final ColorFlood flood;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Colours before the latest pick, so tiles can change in a wave.
  List<int> previous = [];
  double sincePick = 99;
  double? levelEnd;

  @override
  String get scoreKey => 'color_flood';

  @override
  Color backgroundColor() => const Color(0xFF1B1E33);

  double get cell => boardWidth / flood.size;
  Vector2 get boardOrigin => Vector2(-boardWidth / 2, boardCenterY - boardWidth / 2);

  Offset buttonCenter(int color) {
    const gap = 62.0;
    return Offset((color - (flood.colors - 1) / 2) * gap, buttonY);
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(FloodView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    flood.startLevel(1);
    _afterLevelStart();
  }

  void _afterLevelStart() {
    previous = List.of(flood.cells);
    sincePick = 99;
    levelEnd = null;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Level ${flood.level} · Moves left ${flood.movesLeft}';
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (isGameOver.value || paused || levelEnd != null) return;
    final p = camera.globalToLocal(event.canvasPosition);
    for (var c = 0; c < flood.colors; c++) {
      if ((buttonCenter(c) - p.toOffset()).distance < 30) {
        choose(c);
        return;
      }
    }
    final local = p - boardOrigin;
    final r = (local.y / cell).floor(), c = (local.x / cell).floor();
    if (r >= 0 && r < flood.size && c >= 0 && c < flood.size) choose(flood.cells[r * flood.size + c]);
  }

  void choose(int color) {
    final before = List.of(flood.cells);
    final joined = flood.pick(color);
    if (joined < 0) return;
    previous = before;
    sincePick = 0;
    buzz();
    sfx(joined >= 8 ? Sfx.coin : Sfx.pour, volume: 0.6);
    if (joined >= 8) {
      world.add(FloatingText('+$joined tiles', at: Vector2(0, boardCenterY - boardWidth / 2 - 24), color: palette[color], fontSize: 20));
    }
    _updateStatus();
    if (flood.won) {
      final bonus = 10 * flood.level + 15 * flood.movesLeft;
      addScore(bonus);
      buzz(heavy: true);
      sfx(Sfx.success);
      world.add(FloatingText('Flooded! +$bonus', at: Vector2(0, boardCenterY), color: const Color(0xFFFFFFFF), fontSize: 30, rise: 70, life: 1.5));
      for (var i = 0; i < 5; i++) {
        world.add(Burst(at: Vector2((i - 2) * 70.0, boardCenterY), color: palette[color], count: 14, speed: 180, seed: i));
      }
      levelEnd = 0;
    } else if (flood.lost) {
      world.add(FloatingText('Out of moves', at: Vector2(0, boardCenterY), color: const Color(0xFFFFFFFF), fontSize: 30, rise: 40, life: 1.5));
      levelEnd = 0;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    sincePick += dt;
    if (isGameOver.value) return;
    final end = levelEnd;
    if (end == null) return;
    levelEnd = end + dt;
    if (levelEnd! < 1.6) return;
    if (flood.won) {
      flood.startLevel(flood.level + 1);
      _afterLevelStart();
    } else {
      endGame();
    }
  }
}

/// Draws the board with a ripple when it changes, and the colour buttons.
class FloodView extends Component with HasGameReference<ColorFloodGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final f = g.flood;
    final cell = g.cell;
    final o = g.boardOrigin;
    final board = Rect.fromLTWH(o.x, o.y, ColorFloodGame.boardWidth, ColorFloodGame.boardWidth);

    canvas.drawRRect(RRect.fromRectAndRadius(board.inflate(10), const Radius.circular(18)), Paint()..color = const Color(0xFF262A45));
    final owned = f.region().toSet();

    for (var r = 0; r < f.size; r++) {
      for (var c = 0; c < f.size; c++) {
        final i = r * f.size + c;
        // The wave sweeps out from the top-left corner.
        final delay = (r + c) * 0.022;
        final t = g.sincePick - delay;
        final changed = g.previous.isNotEmpty && g.previous[i] != f.cells[i];
        final colorIndex = changed && t < 0 ? g.previous[i] : f.cells[i];
        var scale = 1.0;
        if (changed && t >= 0 && t < 0.25) scale = 1 + sin(t / 0.25 * pi) * 0.18;
        final rect = Rect.fromCenter(
          center: Offset(o.x + c * cell + cell / 2, o.y + r * cell + cell / 2),
          width: (cell - 2) * scale,
          height: (cell - 2) * scale,
        );
        final color = ColorFloodGame.palette[colorIndex];
        final rr = RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.22));
        canvas.drawRRect(rr, Paint()..color = color);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(rect.left + 2, rect.top + 2, rect.width - 4, rect.height * 0.35), Radius.circular(cell * 0.18)),
          Paint()..color = const Color(0x22FFFFFF),
        );
        if (owned.contains(i)) _ownedEdges(canvas, r, c, owned, rect);
      }
    }

    // A pulsing marker on the corner you start from.
    final start = Offset(o.x + cell / 2, o.y + cell / 2);
    canvas.drawCircle(start, cell * 0.18 + sin(_time * 4) * 1.5, Paint()..color = const Color(0xCCFFFFFF));

    _drawMovesMeter(canvas, f, board);

    for (var c = 0; c < f.colors; c++) {
      _button(canvas, c, f);
    }
  }

  /// White edges around the area you own, so its shape is easy to read.
  void _ownedEdges(Canvas canvas, int r, int c, Set<int> owned, Rect rect) {
    final f = game.flood;
    final edge = Paint()
      ..color = const Color(0xDDFFFFFF)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    bool mine(int rr, int cc) => rr >= 0 && rr < f.size && cc >= 0 && cc < f.size && owned.contains(rr * f.size + cc);
    final full = rect.inflate(1);
    if (!mine(r - 1, c)) canvas.drawLine(full.topLeft, full.topRight, edge);
    if (!mine(r + 1, c)) canvas.drawLine(full.bottomLeft, full.bottomRight, edge);
    if (!mine(r, c - 1)) canvas.drawLine(full.topLeft, full.bottomLeft, edge);
    if (!mine(r, c + 1)) canvas.drawLine(full.topRight, full.bottomRight, edge);
  }

  void _drawMovesMeter(Canvas canvas, ColorFlood f, Rect board) {
    // One pip per move; used moves fade out.
    final y = board.bottom + 34;
    final n = f.moveLimit;
    final gap = min(16.0, 300 / max(1, n));
    for (var i = 0; i < n; i++) {
      final x = (i - (n - 1) / 2) * gap;
      final used = i < f.moves;
      canvas.drawCircle(
        Offset(x, y),
        min(5.0, gap * 0.35),
        Paint()..color = used ? const Color(0x33FFFFFF) : (f.movesLeft <= 2 ? const Color(0xFFFF6B6B) : const Color(0xFFFFFFFF)),
      );
    }
    final tp = TextPainter(
      text: TextSpan(
        text: '${f.movesLeft} moves left',
        style: TextStyle(color: f.movesLeft <= 2 ? const Color(0xFFFF8A8A) : const Color(0xBBFFFFFF), fontSize: 14, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, y + 12));
  }

  void _button(Canvas canvas, int c, ColorFlood f) {
    final p = game.buttonCenter(c);
    final isCurrent = c == f.current;
    final color = ColorFloodGame.palette[c];
    final lift = isCurrent ? 0.0 : 3.0;
    canvas.drawCircle(p.translate(0, 4), 26, Paint()..color = const Color(0x55000000));
    canvas.drawCircle(p.translate(0, -lift + 3), 26, Paint()..color = Color.lerp(color, const Color(0xFF000000), 0.25)!);
    canvas.drawCircle(p.translate(0, -lift), 26, Paint()..color = isCurrent ? color.withValues(alpha: 0.35) : color);
    // A small shape on each colour helps tell them apart.
    final mark = Paint()..color = const Color(0xAAFFFFFF);
    final m = p.translate(0, -lift);
    switch (c) {
      case 0:
        canvas.drawCircle(m, 6, mark);
      case 1:
        canvas.drawPath(Path()
          ..moveTo(m.dx, m.dy - 7)
          ..lineTo(m.dx + 7, m.dy + 5)
          ..lineTo(m.dx - 7, m.dy + 5)
          ..close(), mark);
      case 2:
        canvas.drawRect(Rect.fromCenter(center: m, width: 11, height: 11), mark);
      case 3:
        canvas.drawPath(Path()
          ..moveTo(m.dx, m.dy - 8)
          ..lineTo(m.dx + 7, m.dy)
          ..lineTo(m.dx, m.dy + 8)
          ..lineTo(m.dx - 7, m.dy)
          ..close(), mark);
      case 4:
        canvas.drawLine(m.translate(-6, -6), m.translate(6, 6), mark..strokeWidth = 3.5);
        canvas.drawLine(m.translate(6, -6), m.translate(-6, 6), mark);
      default:
        canvas.drawCircle(m, 7, mark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    }
    if (isCurrent) {
      canvas.drawCircle(p, 31, Paint()
        ..color = const Color(0x88FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }
}
