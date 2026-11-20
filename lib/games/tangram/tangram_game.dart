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
import 'tangram_logic.dart';

/// Tangram: drag the seven pieces into the dark silhouette. Tap a piece to
/// turn it. Solve every puzzle; quicker solves score more.
class TangramGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  TangramGame({Random? rng}) : rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);

  /// Pixels per grid unit.
  static const double unit = 48;
  static const Offset boardCenter = Offset(0, -175);
  static const Offset hintButton = Offset(0, 330);

  static const List<Color> colors = [
    Color(0xFFFF6B6B), // large
    Color(0xFF4FC3F7), // large
    Color(0xFFFFC93C), // medium
    Color(0xFF81C784), // small
    Color(0xFFBA68C8), // small
    Color(0xFFFF9F43), // square
    Color(0xFF4DD0E1), // parallelogram
  ];

  /// Where each piece waits in the tray, in world pixels.
  static const List<Offset> trayAt = [
    Offset(-130, 95), Offset(0, 95), Offset(130, 85), //
    Offset(-150, 225), Offset(-60, 225), Offset(40, 225), Offset(140, 225),
  ];

  final Random rng;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 0;
  late TanBoard board;

  /// Pieces in drawing order; the last is on top.
  final List<TanPiece> order = [];
  TanPiece? dragging;
  double puzzleTime = 0;
  int hints = 0;
  int solvedCount = 0;
  double? _hintTimer;
  TanSlot? hintSlot;
  double? _solvedTimer;
  String banner = '';
  double time = 0;

  @override
  String get scoreKey => 'tangram';

  @override
  Color backgroundColor() => const Color(0xFF2B2140);

  TanPuzzle get puzzle => board.puzzle;

  /// Top-left of the puzzle's grid in world pixels, so it sits centred.
  Offset get gridOrigin {
    final (lo, hi) = puzzle.bounds;
    return boardCenter - (lo + hi) / 2 * unit;
  }

  Offset toWorld(Offset g) => gridOrigin + g * unit;
  Offset toGrid(Offset w) => (w - gridOrigin) / unit;

  bool get canPlay => _solvedTimer == null && !isGameOver.value;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(TangramView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 0;
    solvedCount = 0;
    _load();
  }

  void _load() {
    board = TanBoard(tanPuzzles[level]);
    order
      ..clear()
      ..addAll(board.pieces);
    for (var i = 0; i < board.pieces.length; i++) {
      final p = board.pieces[i];
      p.turn = rng.nextInt(4);
      p.pos = toGrid(trayAt[i]);
    }
    dragging = null;
    puzzleTime = 0;
    hints = 0;
    hintSlot = null;
    _hintTimer = null;
    _solvedTimer = null;
    banner = '';
    _status();
  }

  void _status() {
    status.value = 'Puzzle ${level + 1}/${tanPuzzles.length} · ${puzzle.name} · ${board.placed}/7';
  }

  TanPiece? pieceAt(Offset world) {
    final g = toGrid(world);
    for (final p in order.reversed) {
      if (p.contains(g)) return p;
    }
    return null;
  }

  Offset _local(Vector2 canvasPos) {
    final v = camera.globalToLocal(canvasPos);
    return Offset(v.x, v.y);
  }

  void _toTop(TanPiece p) {
    order
      ..remove(p)
      ..add(p);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || !canPlay) return;
    final w = _local(event.canvasPosition);
    if ((w - hintButton).dx.abs() < 70 && (w - hintButton).dy.abs() < 24) {
      hint();
      return;
    }
    final p = pieceAt(w);
    if (p != null) rotate(p);
  }

  /// Turns [p] a quarter turn and snaps it if it now fits.
  void rotate(TanPiece p) {
    if (!canPlay) return;
    _toTop(p);
    p.turn = (p.turn + 1) % 4;
    buzz();
    sfx(Sfx.click, volume: 0.5);
    release(p);
  }

  void hint() {
    final s = board.openSlot;
    if (s == null) return;
    hints++;
    hintSlot = s;
    _hintTimer = 0;
    sfx(Sfx.powerup, volume: 0.5);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (paused || !canPlay) return;
    final p = pieceAt(_local(event.canvasPosition));
    if (p == null) return;
    dragging = p;
    board.lift(p);
    _toTop(p);
    sfx(Sfx.tap, volume: 0.4);
    _status();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final p = dragging;
    if (p == null) return;
    final w = _local(event.canvasEndPosition);
    final prev = _local(event.canvasStartPosition);
    final next = toWorld(p.pos) + (w - prev);
    p.pos = toGrid(Offset(next.dx.clamp(-195.0, 195.0), next.dy.clamp(-360.0, 360.0)));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    final p = dragging;
    dragging = null;
    if (p != null) release(p);
  }

  /// Lets go of [p]: snaps it into a slot if it lines up.
  void release(TanPiece p) {
    if (board.drop(p)) {
      sfx(Sfx.place);
      buzz();
      if (hintSlot == p.slot) hintSlot = null;
      final c = toWorld(p.pos);
      world.add(Burst(at: Vector2(c.dx, c.dy), color: colors[board.pieces.indexOf(p)], count: 6, speed: 70));
    }
    _status();
    if (board.solved) _solved();
  }

  void _solved() {
    final secs = puzzleTime.floor();
    final pts = max<int>(20, 100 + max<int>(0, 120 - secs) - hints * 25);
    addScore(pts);
    solvedCount++;
    sfx(Sfx.win);
    buzz(heavy: true);
    world.add(FloatingText('+$pts', at: Vector2(0, boardCenter.dy - 130), color: const Color(0xFFFFC93C), fontSize: 30, rise: 50, life: 1.4));
    for (final p in board.pieces) {
      final w = toWorld(p.pos);
      world.add(Burst(at: Vector2(w.dx, w.dy), color: colors[board.pieces.indexOf(p)], count: 10, speed: 120));
    }
    banner = level == tanPuzzles.length - 1 ? 'All solved!' : 'Solved!';
    status.value = '${puzzle.name} solved in ${secs}s';
    _solvedTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;

    final h = _hintTimer;
    if (h != null) {
      _hintTimer = h + dt;
      if (_hintTimer! > 3) {
        _hintTimer = null;
        hintSlot = null;
      }
    }

    final s = _solvedTimer;
    if (s != null) {
      _solvedTimer = s + dt;
      if (_solvedTimer! > 1.8) {
        if (level == tanPuzzles.length - 1) {
          _solvedTimer = null;
          endGame();
        } else {
          level++;
          _load();
        }
      }
      return;
    }
    puzzleTime += dt;
  }
}

class TangramView extends Component with HasGameReference<TangramGame> {
  static const Color shadow = Color(0xFF141022);

  Path _path(List<Offset> grid) {
    final g = game;
    final pts = [for (final p in grid) g.toWorld(p)];
    return Path()..addPolygon(pts, true);
  }

  @override
  void render(Canvas canvas) {
    final g = game;

    // The silhouette: every slot in one dark colour, edges filled in so no
    // seams show.
    final fill = Paint()..color = shadow;
    final seam = Paint()
      ..color = shadow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    for (final s in g.puzzle.slots) {
      final path = _path(s.corners);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, seam);
    }
    drawCenteredText(canvas, g.puzzle.name, Offset(0, TangramGame.boardCenter.dy - 145), size: 26);

    // Hint outline.
    final hs = g.hintSlot;
    if (hs != null) {
      final a = 0.5 + 0.5 * sin(g.time * 8);
      canvas.drawPath(_path(hs.corners), Paint()
        ..color = Color.fromRGBO(255, 255, 255, a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round);
    }

    // Tray.
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-200, 30, 200, 290), const Radius.circular(20)), Paint()..color = const Color(0x22FFFFFF));
    drawCenteredText(canvas, 'Drag to move · Tap to turn', const Offset(0, 50), size: 13, color: const Color(0x99FFFFFF), weight: FontWeight.w700);

    // Pieces.
    for (final p in g.order) {
      final i = g.board.pieces.indexOf(p);
      final path = _path(p.corners);
      final lifted = g.dragging == p;
      if (lifted) canvas.drawPath(path.shift(const Offset(4, 6)), Paint()..color = const Color(0x55000000));
      canvas.drawPath(path, Paint()..color = TangramGame.colors[i]);
      canvas.drawPath(path, Paint()
        ..color = p.slot != null ? const Color(0xCCFFFFFF) : Color.lerp(TangramGame.colors[i], const Color(0xFF000000), 0.3)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round);
    }

    // Hint button.
    if (g.canPlay) {
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: TangramGame.hintButton, width: 140, height: 46), const Radius.circular(23));
      canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x44000000));
      canvas.drawRRect(r, Paint()..color = const Color(0xFF4A3B70));
      drawCenteredText(canvas, 'Hint  −25', TangramGame.hintButton, size: 16);
    }

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, TangramGame.boardCenter, fill: const Color(0xEE141022));
  }
}
