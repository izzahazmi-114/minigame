import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../services/high_scores.dart';
import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../potion_sort/potion_sort_game.dart' show TextButtonComponent;
import 'jam_logic.dart';

const Color yourCarColor = Color(0xFFE5404F);

const List<Color> vehicleColors = [
  Color(0xFF3F8CFF),
  Color(0xFF4CC75A),
  Color(0xFFFFC43D),
  Color(0xFFB36BFF),
  Color(0xFFFF8A3D),
  Color(0xFF3DDBD9),
  Color(0xFFFF6BD6),
  Color(0xFF8D6E63),
  Color(0xFFB0BEC5),
];

/// Jalan Sesak: the car park is jammed. Drag cars and lorries along their
/// lanes to clear a way for your red car to drive out of the exit.
class JalanSesakGame extends FlameGame with DragCallbacks, MiniGame<World> {
  JalanSesakGame({Future<JamLevel> Function(int level)? makeLevel}) : _makeLevel = makeLevel ?? _computeLevel;

  static Future<JamLevel> _computeLevel(int level) =>
      compute(generateLevelIsolate, (level, Random().nextInt(1 << 30), kIsWeb));

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 60;
  static final Vector2 boardOrigin = Vector2(-180, -250);
  static const double clearTime = 1.6;
  static const double hintTime = 1.5;

  /// Seconds a new level is on screen before the next one is made. On the
  /// web the level maker runs on the screen's thread, so starting it at once
  /// froze the last picture (your car at the exit) while it worked.
  static const double prefetchDelay = 0.5;

  final Future<JamLevel> Function(int level) _makeLevel;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 1;
  JamLevel? current;
  bool hintUsed = false;
  JamMove? hint;
  double _hintLeft = 0;

  bool _loading = false;
  double _clearLeft = 0;
  int _request = 0;
  (int, Future<JamLevel>)? _next;

  /// Seconds until the next level is made ahead; 0 when nothing is waiting.
  double _prefetchIn = 0;

  /// The vehicle being dragged and how far along its lane, in world units.
  int? dragging;
  double dragOffset = 0;
  int? _dragPointer;
  Vector2? _dragStart;

  /// True while a level is loading or the level-clear pause is running.
  bool get busy => _loading || _clearLeft > 0;

  /// 0..1 while your car drives out at the end of a level.
  double get driveOut => _clearLeft > 0 ? (1 - _clearLeft / clearTime) : 0;

  int lastStars = 0;

  @override
  String get scoreKey => 'jalan_sesak';

  @override
  Color backgroundColor() => const Color(0xFF2E3440);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(CarParkView());
    world.add(TextButtonComponent('Undo', Vector2(-140, 320), undo)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Restart', Vector2(0, 320), restartLevel)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Hint', Vector2(140, 320), showHint)..size = Vector2(110, 46));
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    _clearLeft = 0;
    _next = null;
    loadLevel();
  }

  /// Fetches the level for [level] (made ahead of time when possible). Once
  /// it has been on screen for [prefetchDelay], the one after it is made.
  Future<void> loadLevel() async {
    final id = ++_request;
    _loading = true;
    _prefetchIn = 0;
    current = null;
    dragging = null;
    status.value = 'Parking cars…';
    final ahead = _next;
    _next = null;
    final future = ahead != null && ahead.$1 == level ? ahead.$2 : _makeLevel(level);
    final JamLevel result;
    try {
      result = await future;
    } catch (_) {
      if (id == _request) {
        _loading = false;
        status.value = 'Could not park the cars. Tap Restart.';
      }
      return;
    }
    if (id != _request) return;
    current = result;
    hintUsed = false;
    hint = null;
    _hintLeft = 0;
    _loading = false;
    _updateStatus();
    _prefetchIn = prefetchDelay;
  }

  /// Starts making the level after this one, unless it is already coming.
  void _makeNextAhead() {
    final nextLevel = level + 1;
    if (current == null || _next?.$1 == nextLevel) return;
    _next = (nextLevel, _makeLevel(nextLevel)..ignore());
  }

  void _updateStatus() {
    final c = current;
    if (c == null) return;
    status.value = 'Level $level · Moves ${c.board.moves} · Target ${c.fewest}';
  }

  /// Slides vehicle [i] by up to [delta] cells, stopping at whatever is in
  /// the way. Called when a drag ends.
  void dragVehicle(int i, int delta) {
    final c = current;
    if (busy || c == null) return;
    final (lo, hi) = c.board.slideRange(i);
    final d = delta.clamp(lo, hi);
    if (d == 0) {
      if (delta != 0) sfx(Sfx.thud, volume: 0.5);
      return;
    }
    c.board.move(i, d);
    sfx(Sfx.slide);
    hint = null;
    _hintLeft = 0;
    _updateStatus();
    if (c.board.isSolved) _levelDone();
  }

  void undo() {
    final c = current;
    if (busy || c == null || !c.board.canUndo) return;
    c.board.undo();
    sfx(Sfx.click);
    _updateStatus();
  }

  void restartLevel() {
    final c = current;
    if (busy) return;
    if (c == null) {
      // The level failed to load; try again.
      loadLevel();
      return;
    }
    c.board.restart();
    hint = null;
    sfx(Sfx.click);
    _updateStatus();
  }

  void showHint() {
    final c = current;
    if (busy || c == null) return;
    hintUsed = true;
    final path = solve(c.board.copy());
    hint = path == null || path.isEmpty ? null : path.first;
    _hintLeft = hint == null ? 0 : hintTime;
    sfx(hint == null ? Sfx.error : Sfx.ding);
  }

  void _levelDone() {
    final c = current!;
    lastStars = starsFor(c.board.moves, c.fewest, hintUsed: hintUsed);
    addScore(10 * level + 10 * lastStars);
    // Levels never end the run, so save the best as it grows.
    if (score.value > best.value) {
      best.value = score.value;
      HighScores.save(scoreKey, score.value);
    }
    sfx(Sfx.success);
    status.value = 'Level $level done! ${'★' * lastStars}${'☆' * (3 - lastStars)}';
    _clearLeft = clearTime;
    world.add(Burst(at: exitPoint, color: yourCarColor, count: 16, speed: 160));
  }

  Vector2 get exitPoint =>
      boardOrigin + Vector2(JamBoard.size * cell, (JamBoard.exitRow + 0.5) * cell);

  @override
  void update(double dt) {
    super.update(dt);
    if (_prefetchIn > 0) {
      _prefetchIn -= dt;
      if (_prefetchIn <= 0) {
        _prefetchIn = 0;
        _makeNextAhead();
      }
    }
    if (_hintLeft > 0) {
      _hintLeft -= dt;
      if (_hintLeft <= 0) hint = null;
    }
    if (_clearLeft > 0) {
      _clearLeft -= dt;
      if (_clearLeft <= 0) {
        _clearLeft = 0;
        level++;
        loadLevel();
      }
    }
  }

  // ---- Dragging -----------------------------------------------------------

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    final c = current;
    if (busy || c == null) return;
    final p = camera.globalToLocal(event.canvasPosition) - boardOrigin;
    final row = (p.y / cell).floor(), col = (p.x / cell).floor();
    if (row < 0 || col < 0 || row >= JamBoard.size || col >= JamBoard.size) return;
    final i = c.board.vehicleAt(row, col);
    if (i == null || _dragPointer != null) return;
    _dragPointer = event.pointerId;
    dragging = i;
    dragOffset = 0;
    _dragStart = camera.globalToLocal(event.canvasPosition);
    sfx(Sfx.tap, volume: 0.4);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (event.pointerId != _dragPointer) return;
    final i = dragging, start = _dragStart, c = current;
    if (i == null || start == null || c == null) return;
    final p = camera.globalToLocal(event.canvasEndPosition);
    final along = c.board.vehicles[i].horizontal ? p.x - start.x : p.y - start.y;
    final (lo, hi) = c.board.slideRange(i);
    dragOffset = along.clamp(lo * cell, hi * cell).toDouble();
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (event.pointerId != _dragPointer) return;
    _finishDrag();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    if (event.pointerId != _dragPointer) return;
    _dragPointer = null;
    dragging = null;
    dragOffset = 0;
  }

  void _finishDrag() {
    final i = dragging;
    dragging = null;
    _dragPointer = null;
    final cells = (dragOffset / cell).round();
    dragOffset = 0;
    if (i != null && cells != 0) dragVehicle(i, cells);
  }
}

/// Draws the car park, the vehicles, the hint and the end-of-level stars.
class CarParkView extends Component with HasGameReference<JalanSesakGame> {
  static const double cell = JalanSesakGame.cell;

  @override
  void render(Canvas canvas) {
    final g = game;
    final o = JalanSesakGame.boardOrigin;
    const n = JamBoard.size;
    final boardRect = Rect.fromLTWH(o.x, o.y, n * cell, n * cell);

    // Kerb and asphalt.
    canvas.drawRRect(RRect.fromRectAndRadius(boardRect.inflate(12), const Radius.circular(16)),
        Paint()..color = const Color(0xFF9AA0A6));
    canvas.drawRect(boardRect, Paint()..color = const Color(0xFF3B4048));

    // Painted bay lines.
    final line = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 2;
    for (var k = 1; k < n; k++) {
      for (var d = 0.0; d < n * cell; d += 14) {
        canvas.drawLine(Offset(o.x + k * cell, o.y + d), Offset(o.x + k * cell, o.y + d + 7), line);
        canvas.drawLine(Offset(o.x + d, o.y + k * cell), Offset(o.x + d + 7, o.y + k * cell), line);
      }
    }

    // Exit gap and boom gate.
    final exitTop = o.y + JamBoard.exitRow * cell;
    canvas.drawRect(Rect.fromLTWH(boardRect.right, exitTop, 14, cell), Paint()..color = const Color(0xFF3B4048));
    final gateOpen = g.driveOut > 0;
    canvas.save();
    canvas.translate(boardRect.right + 18, exitTop - 4);
    canvas.rotate(gateOpen ? -pi / 2.4 : 0);
    for (var s = 0; s < 6; s++) {
      canvas.drawRect(Rect.fromLTWH(-4, s * 12.0, 8, 12),
          Paint()..color = s.isEven ? const Color(0xFFE53935) : const Color(0xFFFFFFFF));
    }
    canvas.restore();
    canvas.drawCircle(Offset(boardRect.right + 18, exitTop - 6), 6, Paint()..color = const Color(0xFF263238));

    final c = g.current;
    if (c == null) {
      _label(canvas, 'Parking cars…', Offset(0, o.y + n * cell / 2), 22);
      return;
    }

    final vehicles = c.board.vehicles;
    for (var i = 0; i < vehicles.length; i++) {
      final v = vehicles[i];
      var shift = Offset.zero;
      if (g.dragging == i) {
        shift = v.horizontal ? Offset(g.dragOffset, 0) : Offset(0, g.dragOffset);
      }
      if (i == 0 && g.driveOut > 0) shift = Offset(g.driveOut * g.driveOut * 320, 0);
      final rect = Rect.fromLTWH(
        o.x + v.col * cell + 4,
        o.y + v.row * cell + 4,
        (v.horizontal ? v.length : 1) * cell - 8,
        (v.horizontal ? 1 : v.length) * cell - 8,
      ).shift(shift);
      final color = i == 0 ? yourCarColor : vehicleColors[(i - 1) % vehicleColors.length];
      _drawVehicle(canvas, rect, v, color, lifted: g.dragging == i);
    }

    final h = g.hint;
    if (h != null) {
      final v = vehicles[h.vehicle];
      final rect = Rect.fromLTWH(o.x + v.col * cell + 2, o.y + v.row * cell + 2,
          (v.horizontal ? v.length : 1) * cell - 4, (v.horizontal ? 1 : v.length) * cell - 4);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)), Paint()
        ..color = const Color(0xFFFFEB3B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
      final dir = h.delta.sign.toDouble();
      final d = v.horizontal ? Offset(dir, 0) : Offset(0, dir);
      final tip = rect.center + d * (v.length * cell / 2 + 26);
      final side = Offset(-d.dy, d.dx);
      final arrow = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo((tip - d * 18 + side * 12).dx, (tip - d * 18 + side * 12).dy)
        ..lineTo((tip - d * 18 - side * 12).dx, (tip - d * 18 - side * 12).dy)
        ..close();
      canvas.drawPath(arrow, Paint()..color = const Color(0xFFFFEB3B));
    }

    if (g.driveOut > 0) {
      _label(canvas, '${'★' * g.lastStars}${'☆' * (3 - g.lastStars)}', Offset(0, boardRect.bottom + 70), 44,
          color: const Color(0xFFFFD54F));
    } else {
      _label(canvas, 'Drag a car or lorry along its lane', Offset(0, boardRect.bottom + 60), 16,
          color: const Color(0x99FFFFFF));
    }
  }

  void _drawVehicle(Canvas canvas, Rect rect, Vehicle v, Color color, {required bool lifted}) {
    if (lifted) {
      canvas.drawRRect(RRect.fromRectAndRadius(rect.shift(const Offset(0, 5)), const Radius.circular(12)),
          Paint()..color = const Color(0x55000000));
    }
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)), Paint()..color = color);
    final dark = Paint()..color = const Color(0x66000000);
    final light = Paint()..color = const Color(0x55FFFFFF);
    // Windscreen at the front: the right end for sideways vehicles, the top
    // for upright ones. Lorries get a lighter cargo box behind the cab.
    if (v.horizontal) {
      final cabW = cell * 0.55;
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(rect.right - cabW, rect.top + 8, 12, rect.height - 16), const Radius.circular(4)),
          dark);
      if (v.length == 3) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTRB(rect.left + 6, rect.top + 6, rect.right - cabW - 8, rect.bottom - 6), const Radius.circular(6)),
            light);
      }
    } else {
      final cabH = cell * 0.55;
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(rect.left + 8, rect.top + cabH - 12, rect.width - 16, 12), const Radius.circular(4)),
          dark);
      if (v.length == 3) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTRB(rect.left + 6, rect.top + cabH + 8, rect.right - 6, rect.bottom - 6), const Radius.circular(6)),
            light);
      }
    }
  }

  void _label(Canvas canvas, String text, Offset center, double size, {Color color = const Color(0xFFFFFFFF)}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
