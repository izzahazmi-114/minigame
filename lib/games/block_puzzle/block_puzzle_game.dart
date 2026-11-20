import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'block_logic.dart';

/// Block Puzzle 10×10: drag shapes onto the board and fill whole rows or
/// columns to clear them. The game ends when none of your shapes fit.
class BlockPuzzleGame extends FlameGame with DragCallbacks, MiniGame<World> {
  BlockPuzzleGame({Random? rng}) : board = BlockBoard(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 37;
  static const Offset origin = Offset(-cell * 5, -282);
  static const double trayY = 200;
  static const double trayCell = 20;

  /// How far above the finger a dragged shape floats, so it stays visible.
  static const double lift = 90;

  static const List<Color> colors = [
    Color(0xFFFFC93C),
    Color(0xFF4FC3F7),
    Color(0xFF81C784),
    Color(0xFFFF8A65),
    Color(0xFFE57373),
    Color(0xFFBA68C8),
    Color(0xFF4DB6AC),
    Color(0xFFFFB74D),
    Color(0xFF7986CB),
    Color(0xFFF06292),
    Color(0xFFAED581),
    Color(0xFF9575CD),
  ];

  final BlockBoard board;
  final ValueNotifier<String> status = ValueNotifier('');

  /// The slot being dragged and where its top-left is drawn.
  int? dragging;
  Offset dragAt = Offset.zero;
  (int, int)? snap;
  double? _overTimer;
  double time = 0;

  /// Cells clearing, with the time they started, for the flash.
  final Map<(int, int), (double, int)> clearing = {};

  @override
  String get scoreKey => 'block_puzzle';

  @override
  Color backgroundColor() => const Color(0xFF1E2A44);

  static Offset trayCenter(int slot) => Offset((slot - 1) * 130.0, trayY);
  static Offset cellTopLeft(int x, int y) => origin + Offset(x * cell, y * cell);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(BlockView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    board.reset();
    dragging = null;
    snap = null;
    _overTimer = null;
    clearing.clear();
    _status();
  }

  void _status() {
    status.value = board.streak > 1 ? 'Streak ×${board.streak}!' : 'Lines ${board.linesCleared}';
  }

  Offset _local(Vector2 canvasPos) {
    final v = camera.globalToLocal(canvasPos);
    return Offset(v.x, v.y);
  }

  /// Top-left of a dragged shape for a finger at [finger].
  Offset _shapeTopLeft(BlockShape s, Offset finger) => finger - Offset(s.width * cell / 2, s.height * cell / 2 + lift);

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (paused || _overTimer != null || isGameOver.value) return;
    final p = _local(event.canvasPosition);
    for (var i = 0; i < 3; i++) {
      final s = board.tray[i];
      if (s == null) continue;
      if ((p - trayCenter(i)).dx.abs() < 62 && (p - trayCenter(i)).dy.abs() < 70) {
        dragging = i;
        dragAt = _shapeTopLeft(s, p);
        _updateSnap();
        sfx(Sfx.tap, volume: 0.4);
        return;
      }
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final i = dragging;
    if (i == null) return;
    dragAt = _shapeTopLeft(board.tray[i]!, _local(event.canvasEndPosition));
    _updateSnap();
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    final i = dragging;
    dragging = null;
    final s = snap;
    snap = null;
    if (i == null) return;
    if (s == null) {
      sfx(Sfx.error, volume: 0.3);
      return;
    }
    drop(i, s.$1, s.$2);
  }

  void _updateSnap() {
    final i = dragging!;
    final s = board.tray[i]!;
    final x = ((dragAt.dx - origin.dx) / cell).round();
    final y = ((dragAt.dy - origin.dy) / cell).round();
    snap = board.canPlace(s, x, y) ? (x, y) : null;
  }

  /// Drops tray shape [slot] with its top-left on (x, y).
  bool drop(int slot, int x, int y) {
    final r = board.place(slot, x, y);
    if (r == null) return false;
    addScore(r.points);
    buzz();
    if (r.lines > 0) {
      sfx(r.lines > 1 ? Sfx.success : Sfx.pop);
      if (r.lines > 1 || board.streak > 1) shake(3.0 + r.lines);
      for (final c in r.cleared) {
        final old = clearing[c];
        clearing[c] = (time, old?.$2 ?? 0);
      }
      for (final (cx, cy) in r.cleared) {
        if ((cx + cy) % 3 != 0) continue;
        final p = cellTopLeft(cx, cy) + const Offset(cell / 2, cell / 2);
        world.add(Burst(at: Vector2(p.dx, p.dy), color: const Color(0xFFFFFFFF), count: 4, speed: 90));
      }
      final label = r.lines >= 3 ? 'Amazing!' : (r.lines == 2 ? 'Double!' : (board.streak > 1 ? 'Streak ×${board.streak}' : 'Clear!'));
      world.add(FloatingText('$label +${r.points}', at: Vector2(0, origin.dy + 5 * cell), color: const Color(0xFFFFE082), fontSize: 26, rise: 50, life: 1.2));
    } else {
      sfx(Sfx.place, volume: 0.6);
    }
    _status();
    if (board.stuck) {
      _overTimer = 0;
      status.value = 'No space left!';
      sfx(Sfx.lose);
    }
    return true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    clearing.removeWhere((_, v) => time - v.$1 > 0.5);
    if (isGameOver.value) return;
    final o = _overTimer;
    if (o != null) {
      _overTimer = o + dt;
      if (_overTimer! > 1.6) endGame();
    }
  }
}

class BlockView extends Component with HasGameReference<BlockPuzzleGame> {
  static const double c = BlockPuzzleGame.cell;

  @override
  void render(Canvas canvas) {
    final g = game;
    final b = g.board;
    const o = BlockPuzzleGame.origin;
    final boardRect = Rect.fromLTWH(o.dx, o.dy, c * 10, c * 10);
    canvas.drawRRect(RRect.fromRectAndRadius(boardRect.inflate(8), const Radius.circular(14)), Paint()..color = const Color(0xFF131C30));

    // Ghost of where the dragged shape would land, and the lines it would clear.
    final snap = g.snap;
    final ghost = <(int, int)>{};
    final willClear = <(int, int)>{};
    final d = g.dragging;
    if (snap != null && d != null) {
      final s = b.tray[d]!;
      for (final (dx, dy) in s.cells) {
        ghost.add((snap.$1 + dx, snap.$2 + dy));
      }
      bool full(int x, int y) => b.at(x, y) != 0 || ghost.contains((x, y));
      for (var r = 0; r < 10; r++) {
        if (List.generate(10, (x) => full(x, r)).every((v) => v)) {
          for (var x = 0; x < 10; x++) {
            willClear.add((x, r));
          }
        }
      }
      for (var col = 0; col < 10; col++) {
        if (List.generate(10, (y) => full(col, y)).every((v) => v)) {
          for (var y = 0; y < 10; y++) {
            willClear.add((col, y));
          }
        }
      }
    }

    for (var y = 0; y < 10; y++) {
      for (var x = 0; x < 10; x++) {
        final r = Rect.fromLTWH(o.dx + x * c, o.dy + y * c, c, c).deflate(1.5);
        final v = b.at(x, y);
        if (v != 0) {
          _block(canvas, r, BlockPuzzleGame.colors[v - 1], glow: willClear.contains((x, y)));
        } else if (ghost.contains((x, y))) {
          final col = BlockPuzzleGame.colors[b.tray[d!]!.color];
          canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(5)), Paint()..color = col.withValues(alpha: 0.45));
        } else {
          canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(5)), Paint()..color = const Color(0xFF243250));
        }
        final cl = g.clearing[(x, y)];
        if (cl != null) {
          final t = ((g.time - cl.$1) / 0.5).clamp(0.0, 1.0);
          canvas.drawRRect(RRect.fromRectAndRadius(r.deflate(t * c * 0.4), const Radius.circular(5)), Paint()..color = Color.fromRGBO(255, 255, 255, 1 - t));
        }
      }
    }

    // Tray.
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-200, BlockPuzzleGame.trayY - 80, 200, BlockPuzzleGame.trayY + 80), const Radius.circular(18)), Paint()..color = const Color(0x22FFFFFF));
    for (var i = 0; i < 3; i++) {
      final s = b.tray[i];
      if (s == null || i == d) continue;
      final fits = b.fitsAnywhere(s);
      const tc = BlockPuzzleGame.trayCell;
      final tl = BlockPuzzleGame.trayCenter(i) - Offset(s.width * tc / 2, s.height * tc / 2);
      for (final (dx, dy) in s.cells) {
        _block(canvas, Rect.fromLTWH(tl.dx + dx * tc, tl.dy + dy * tc, tc, tc).deflate(1), BlockPuzzleGame.colors[s.color], alpha: fits ? 1 : 0.3);
      }
    }

    // The shape being dragged, full size.
    if (d != null) {
      final s = b.tray[d]!;
      for (final (dx, dy) in s.cells) {
        _block(canvas, Rect.fromLTWH(g.dragAt.dx + dx * c, g.dragAt.dy + dy * c, c, c).deflate(1.5), BlockPuzzleGame.colors[s.color], alpha: 0.92);
      }
    }

    drawCenteredText(canvas, '${g.score.value}', const Offset(0, BlockPuzzleGame.trayY + 112), size: 30);
    drawCenteredText(canvas, 'Drag a shape onto the board', const Offset(0, BlockPuzzleGame.trayY + 144), size: 12, color: const Color(0x88FFFFFF), weight: FontWeight.w700);
  }

  void _block(Canvas canvas, Rect r, Color color, {double alpha = 1, bool glow = false}) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.16));
    canvas.drawRRect(rr, Paint()..color = Color.lerp(color, const Color(0xFF000000), 0.25)!.withValues(alpha: alpha));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left, r.top, r.right, r.bottom - r.height * 0.12), Radius.circular(r.width * 0.16)), Paint()..color = color.withValues(alpha: alpha));
    canvas.drawRect(Rect.fromLTWH(r.left + r.width * 0.18, r.top + r.height * 0.14, r.width * 0.3, r.height * 0.1), Paint()..color = Color.fromRGBO(255, 255, 255, 0.35 * alpha));
    if (glow) {
      canvas.drawRRect(rr, Paint()
        ..color = const Color(0xCCFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
    }
  }
}
