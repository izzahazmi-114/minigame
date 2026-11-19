import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'potion_logic.dart';

const List<Color> potionColors = [
  Color(0xFFE5404F),
  Color(0xFF3F8CFF),
  Color(0xFF4CC75A),
  Color(0xFFFFC43D),
  Color(0xFFB36BFF),
  Color(0xFFFF8A3D),
  Color(0xFF3DDBD9),
  Color(0xFFFF6BD6),
  Color(0xFF8D6E63),
];

/// Potion Sort: tap a bottle, then tap another to pour. Sort every potion so
/// each bottle holds a single color. Undo and restart are always available.
class PotionSortGame extends FlameGame with TapCallbacks, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const double bottleW = 52;
  static const double bottleH = 176;
  static const double layerH = 38;

  final Random _rng = Random();
  final ValueNotifier<String> status = ValueNotifier('');
  late PotionBoard board;
  int level = 1;
  int? selected;
  double _clearPause = 0;
  int _moves = 0;

  /// A short-lived stream drawn between two bottles while pouring.
  (int, int, Color, double)? pourFx;

  @override
  String get scoreKey => 'potion_sort';

  @override
  Color backgroundColor() => const Color(0xFF2B1E3A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(ShopView());
    world.add(TextButtonComponent('Undo', Vector2(-80, 320), () {
      if (_clearPause > 0) return;
      board.undo();
      selected = null;
    }));
    world.add(TextButtonComponent('Restart', Vector2(80, 320), () {
      if (_clearPause > 0) return;
      while (board.canUndo) {
        board.undo();
      }
      selected = null;
    }));
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    _startLevel();
  }

  void _startLevel() {
    board = PotionBoard.generate(level, _rng);
    selected = null;
    _clearPause = 0;
    _moves = 0;
    status.value = 'Level $level';
  }

  /// Bottles sit in one row, or two rows when there are more than six.
  Vector2 bottlePosition(int i) {
    final n = board.bottles.length;
    final perRow = n <= 6 ? n : (n / 2).ceil();
    final row = i ~/ perRow;
    final inRow = row == 0 ? min(perRow, n) : n - perRow;
    final col = i % perRow;
    const gap = 70.0;
    final x = (col - (inRow - 1) / 2) * gap;
    final y = n <= 6 ? 0.0 : (row == 0 ? -120.0 : 120.0);
    return Vector2(x, y - 20);
  }

  int? bottleAt(Vector2 p) {
    for (var i = 0; i < board.bottles.length; i++) {
      final c = bottlePosition(i);
      if ((p.x - c.x).abs() < bottleW / 2 + 8 && (p.y - c.y).abs() < bottleH / 2 + 10) return i;
    }
    return null;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver.value || paused || _clearPause > 0) return;
    final p = camera.globalToLocal(event.canvasPosition);
    final hit = bottleAt(p);
    if (hit == null) {
      selected = null;
      return;
    }
    final from = selected;
    if (from == null) {
      if (board.bottles[hit].isNotEmpty) {
        selected = hit;
        sfx(Sfx.tap);
      }
      return;
    }
    if (from == hit) {
      selected = null;
      return;
    }
    final color = board.bottles[from].isNotEmpty ? potionColors[board.bottles[from].last] : null;
    if (board.pour(from, hit) > 0) {
      _moves++;
      sfx(Sfx.pour);
      pourFx = (from, hit, color!, 0.35);
      selected = null;
      if (board.isSolved) _levelDone();
    } else {
      // Can't pour there; pick up the tapped bottle instead.
      selected = board.bottles[hit].isNotEmpty ? hit : null;
    }
  }

  void _levelDone() {
    addScore(10 * level + max(0, 30 - _moves));
    sfx(Sfx.success);
    status.value = 'Level $level done!';
    _clearPause = 1.4;
    for (var i = 0; i < board.bottles.length; i++) {
      final b = board.bottles[i];
      if (b.isNotEmpty) {
        world.add(Burst(at: bottlePosition(i) - Vector2(0, bottleH / 2), color: potionColors[b.first], count: 12, speed: 140));
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final fx = pourFx;
    if (fx != null) pourFx = fx.$4 - dt > 0 ? (fx.$1, fx.$2, fx.$3, fx.$4 - dt) : null;
    if (_clearPause > 0) {
      _clearPause -= dt;
      if (_clearPause <= 0) {
        level++;
        _startLevel();
      }
    }
  }
}

class ShopView extends Component with HasGameReference<PotionSortGame> {
  static const double w = PotionSortGame.bottleW;
  static const double h = PotionSortGame.bottleH;

  @override
  void render(Canvas canvas) {
    final g = game;

    // Shelf boards behind the bottles.
    final shelf = Paint()..color = const Color(0xFF5A3D2B);
    final rows = g.board.bottles.length <= 6 ? [0.0] : [-120.0, 120.0];
    for (final y in rows) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-200, y - 20 + h / 2 + 4, 400, 12), const Radius.circular(4)),
        shelf,
      );
    }

    for (var i = 0; i < g.board.bottles.length; i++) {
      final lift = g.selected == i ? -22.0 : 0.0;
      _drawBottle(canvas, g.bottlePosition(i) + Vector2(0, lift), g.board.bottles[i]);
    }

    final fx = g.pourFx;
    if (fx != null) {
      final a = g.bottlePosition(fx.$1) - Vector2(0, h / 2 + 10);
      final b = g.bottlePosition(fx.$2) - Vector2(0, h / 2 - 8);
      final mid = Offset((a.x + b.x) / 2, min(a.y, b.y) - 50);
      final path = Path()
        ..moveTo(a.x, a.y)
        ..quadraticBezierTo(mid.dx, mid.dy, b.x, b.y);
      canvas.drawPath(path, Paint()
        ..color = fx.$3.withValues(alpha: min(1.0, fx.$4 * 4))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round);
    }
  }

  void _drawBottle(Canvas canvas, Vector2 c, List<int> layers) {
    final body = RRect.fromRectAndCorners(
      Rect.fromCenter(center: c.toOffset(), width: w, height: h),
      bottomLeft: const Radius.circular(24),
      bottomRight: const Radius.circular(24),
      topLeft: const Radius.circular(6),
      topRight: const Radius.circular(6),
    );

    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRRect(body, Paint()..color = const Color(0x22FFFFFF));
    final bottom = c.y + h / 2;
    for (var i = 0; i < layers.length; i++) {
      final top = bottom - (i + 1) * PotionSortGame.layerH - 6;
      canvas.drawRect(Rect.fromLTRB(c.x - w / 2, top, c.x + w / 2, top + PotionSortGame.layerH + 0.5),
          Paint()..color = potionColors[layers[i]]);
    }
    // Glass shine.
    canvas.drawRect(Rect.fromLTWH(c.x - w / 2 + 7, c.y - h / 2 + 10, 6, h - 30), Paint()..color = const Color(0x40FFFFFF));
    canvas.restore();

    canvas.drawRRect(body, Paint()
      ..color = const Color(0xCCFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    // Cork rim.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(c.x, c.y - h / 2), width: w + 8, height: 8), const Radius.circular(4)),
      Paint()..color = const Color(0xFFD9B99B),
    );
  }
}

/// A simple rounded button drawn in the game world.
class TextButtonComponent extends PositionComponent with TapCallbacks {
  TextButtonComponent(this.label, Vector2 position, this.onPressed)
    : super(position: position, size: Vector2(130, 46), anchor: Anchor.center, priority: 20);

  final String label;
  final VoidCallback onPressed;

  late final TextPainter _text = TextPainter(
    text: TextSpan(text: label, style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 18, fontWeight: FontWeight.w600)),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void onTapDown(TapDownEvent event) {
    event.continuePropagation = false;
    onPressed();
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRRect(RRect.fromRectAndRadius(size.toRect(), const Radius.circular(23)), Paint()..color = const Color(0x55FFFFFF));
    _text.paint(canvas, Offset((size.x - _text.width) / 2, (size.y - _text.height) / 2));
  }
}
