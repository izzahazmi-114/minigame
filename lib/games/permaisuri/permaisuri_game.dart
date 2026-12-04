import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/high_scores.dart';
import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../potion_sort/potion_sort_game.dart' show TextButtonComponent;
import 'queens_level.dart';
import 'queens_logic.dart';
import 'queens_solver.dart';

/// Permaisuri: one queen in every row, column and colour region, and no two
/// touching. Pure logic: every board has one answer and needs no guessing.
class PermaisuriGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  PermaisuriGame({Future<QueensLevel> Function(int level)? makeLevel}) : _makeLevel = makeLevel ?? _computeLevel;

  static Future<QueensLevel> _computeLevel(int level) =>
      compute(generateQueensIsolate, (level, Random().nextInt(1 << 30), kIsWeb));

  static final Vector2 viewSize = Vector2(420, 760);
  static const double boardSpan = 360;
  static const double boardTop = -250;
  static const double clearTime = 1.6;

  /// Soft region colours, matching [regionNames].
  static const List<Color> regionColors = [
    Color(0xFFEF9A9A), // red
    Color(0xFFFFCC80), // orange
    Color(0xFFFFF59D), // yellow
    Color(0xFFA5D6A7), // green
    Color(0xFF80CBC4), // teal
    Color(0xFF90CAF9), // blue
    Color(0xFFB39DDB), // purple
    Color(0xFFF48FB1), // pink
    Color(0xFFBCAAA4), // brown
  ];

  final Future<QueensLevel> Function(int level) _makeLevel;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 1;
  QueensLevel? current;
  QueensBoard? board;
  int hintsUsed = 0;
  /// The hint on show; it stays until the next mark, undo or restart.
  QueensHint? hint;
  int lastStars = 0;

  bool _loading = false;
  double _clearLeft = 0;
  int _request = 0;
  (int, Future<QueensLevel>)? _next;

  // The drag in progress: its pointer, the square it started on, the last
  // square it was over, where it was, and whether it became a stroke.
  int? _dragPointer;
  int? _dragFirst;
  int? _dragLast;
  Vector2 _dragAt = Vector2.zero();
  bool _stroking = false;

  /// True while a level is loading or the level-clear pause is running.
  bool get busy => _loading || _clearLeft > 0;

  /// 0..1 during the level-clear pause.
  double get clearing => _clearLeft > 0 ? 1 - _clearLeft / clearTime : 0;

  @override
  String get scoreKey => 'permaisuri';

  @override
  Color backgroundColor() => const Color(0xFF1F1B2E);

  /// Size of one square for the current board.
  double get cell => boardSpan / (current?.puzzle.size ?? 5);

  /// Top-left corner of the board in world units.
  Vector2 get origin => Vector2(-boardSpan / 2, boardTop);

  Vector2 cellCenter(int c) {
    final size = current!.puzzle.size;
    return origin + Vector2((c % size + 0.5) * cell, (c ~/ size + 0.5) * cell);
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(QueensView());
    world.add(TextButtonComponent('Undo', Vector2(-140, 320), undo)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Restart', Vector2(0, 320), restartLevel)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Hint', Vector2(140, 320), showHint)..size = Vector2(110, 46));
    await loadBest();
    await _continueSavedRun();
  }

  static const String _levelKey = 'permaisuri_progress_level';
  static const String _scoreKey = 'permaisuri_progress_score';

  /// Picks up where the last run left off, or starts at level 1.
  Future<void> _continueSavedRun() async {
    var savedLevel = 1, savedScore = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      savedLevel = prefs.getInt(_levelKey) ?? 1;
      savedScore = prefs.getInt(_scoreKey) ?? 0;
    } catch (_) {
      // No saved progress available; start fresh.
    }
    level = max(1, savedLevel);
    score.value = max(0, savedScore);
    _clearLeft = 0;
    _next = null;
    loadLevel();
  }

  /// Remembers the level to come back to and the run's score.
  Future<void> _saveProgress(int nextLevel, int runScore) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_levelKey, nextLevel);
      await prefs.setInt(_scoreKey, runScore);
    } catch (_) {
      // Saving is best effort.
    }
  }

  Future<void> _forgetProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_levelKey);
      await prefs.remove(_scoreKey);
    } catch (_) {
      // Saving is best effort.
    }
  }

  /// A new run from level 1 (the pause menu's Restart). Forgets the saved
  /// progress.
  @override
  void resetGame() {
    level = 1;
    _clearLeft = 0;
    _next = null;
    _forgetProgress();
    loadLevel();
  }

  /// Fetches the level for [level] (made ahead of time when possible), then
  /// starts making the one after it.
  Future<void> loadLevel() async {
    final id = ++_request;
    _loading = true;
    current = null;
    board = null;
    _endDrag();
    _dragPointer = null;
    status.value = 'Laying out the board…';
    final ahead = _next;
    _next = null;
    final future = ahead != null && ahead.$1 == level ? ahead.$2 : _makeLevel(level);
    final QueensLevel result;
    try {
      result = await future;
    } catch (_) {
      if (id == _request) {
        _loading = false;
        status.value = 'Could not lay out the board. Tap Restart.';
      }
      return;
    }
    if (id != _request) return;
    current = result;
    board = result.board();
    hintsUsed = 0;
    _clearHint();
    _loading = false;
    _updateStatus();
    final nextLevel = level + 1;
    _next = (nextLevel, _makeLevel(nextLevel)..ignore());
  }

  void _updateStatus() {
    final c = current;
    if (c == null) return;
    final n = c.puzzle.size;
    status.value = 'Level $level · $n×$n · Hints $hintsUsed';
  }

  void _clearHint() => hint = null;

  /// A tap on [cell]: empty → ✕ → queen → empty.
  void tapCell(int cell) {
    final b = board;
    if (busy || b == null) return;
    final before = b.clashes;
    b.tap(cell);
    _afterMark(before);
  }

  void _afterMark(Set<int> clashesBefore) {
    final b = board!;
    _clearHint();
    if (b.solved) {
      _levelDone();
    } else if (b.clashes.difference(clashesBefore).isNotEmpty) {
      sfx(Sfx.error, volume: 0.5);
    } else {
      sfx(Sfx.tap, volume: 0.4);
    }
  }

  void undo() {
    final b = board;
    if (busy || b == null || !b.undo()) return;
    _clearHint();
    sfx(Sfx.click);
  }

  void restartLevel() {
    if (busy) return;
    final b = board;
    if (b == null) {
      // The level failed to load; try again.
      loadLevel();
      return;
    }
    b.restart();
    _clearHint();
    sfx(Sfx.click);
  }

  void showHint() {
    final c = current, b = board;
    if (busy || c == null || b == null || b.solved) return;
    hint = queensHint(c.puzzle, c.solution, b.marks);
    if (hint == null) {
      sfx(Sfx.error);
      return;
    }
    // Pointing out a wrong mark is free; a reasoning step counts.
    if (hint!.kind == QueensHintKind.step) {
      hintsUsed++;
      _updateStatus();
    }
    sfx(Sfx.ding);
  }

  void _levelDone() {
    final c = current!;
    lastStars = queensStars(hintsUsed);
    addScore(10 * level + 10 * lastStars);
    // Levels never end the run, so save the best as it grows.
    if (score.value > best.value) {
      best.value = score.value;
      HighScores.save(scoreKey, score.value);
    }
    _saveProgress(level + 1, score.value);
    sfx(Sfx.success);
    status.value = 'Level $level done! ${'★' * lastStars}${'☆' * (3 - lastStars)}';
    _clearLeft = clearTime;
    for (final q in c.solution) {
      world.add(Burst(at: cellCenter(q), color: const Color(0xFFFFD54F), count: 8, speed: 110));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_clearLeft > 0) {
      _clearLeft -= dt;
      if (_clearLeft <= 0) {
        _clearLeft = 0;
        level++;
        loadLevel();
      }
    }
  }

  // ---- Input ----------------------------------------------------------------

  int? _cellAt(Vector2 at) {
    final c = current;
    if (c == null) return null;
    final p = at - origin;
    final col = (p.x / cell).floor(), row = (p.y / cell).floor();
    if (row < 0 || col < 0 || row >= c.puzzle.size || col >= c.puzzle.size) return null;
    return row * c.puzzle.size + col;
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (busy || _dragPointer != null) return;
    final at = _cellAt(camera.globalToLocal(event.canvasPosition));
    if (at != null) tapCell(at);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (_dragPointer != null) return;
    _dragPointer = event.pointerId;
    _dragAt = camera.globalToLocal(event.canvasPosition);
    _dragFirst = busy ? null : _cellAt(_dragAt);
    _dragLast = _dragFirst;
    _stroking = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (event.pointerId != _dragPointer) return;
    final a = camera.globalToLocal(event.canvasStartPosition);
    final b = camera.globalToLocal(event.canvasEndPosition);
    final from = _dragAt.clone();
    _dragAt += b - a;
    final first = _dragFirst, board = this.board;
    if (first == null || board == null || busy) return;
    // Walk the finger's path in small steps so no square is skipped.
    final path = _dragAt - from;
    final steps = max(1, (path.length / (cell / 4)).ceil());
    for (var i = 1; i <= steps; i++) {
      final over = _cellAt(from + path * (i / steps));
      if (over == null || over == _dragLast) continue;
      if (!_stroking) {
        _stroking = true;
        board.strokeStart(first);
      }
      board.strokeOver(over);
      _dragLast = over;
    }
  }

  void _endDrag() {
    final b = board;
    if (_stroking && b != null) {
      final before = b.clashes;
      b.strokeEnd();
      _afterMark(before);
    }
    _stroking = false;
    _dragFirst = null;
    _dragLast = null;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (event.pointerId != _dragPointer) return;
    // A finger that wobbled but never left its square is a tap: once it
    // moves a little, Flame no longer reports the tap itself.
    final first = _dragFirst;
    final wobble = !_stroking && first != null && _cellAt(_dragAt) == first;
    _endDrag();
    if (wobble) tapCell(first);
    _dragPointer = null;
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    if (event.pointerId != _dragPointer) return;
    _endDrag();
    _dragPointer = null;
  }
}

/// Draws the regions, marks, clashes, hint and messages.
class QueensView extends Component with HasGameReference<PermaisuriGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    final c = g.current, b = g.board;
    if (c == null || b == null) {
      _label(canvas, g.status.value, const Offset(0, PermaisuriGame.boardTop + 180), 20);
      return;
    }
    final p = c.puzzle;
    final n = p.size;
    final s = g.cell;
    final o = g.origin;
    Rect square(int cell) => Rect.fromLTWH(o.x + (cell % n) * s, o.y + (cell ~/ n) * s, s, s);

    // Region colours, thin lines inside regions, thick borders between them.
    for (var i = 0; i < p.cellCount; i++) {
      canvas.drawRect(square(i), Paint()..color = PermaisuriGame.regionColors[p.regions[i] % 9]);
    }
    final thin = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 1;
    final thick = Paint()
      ..color = const Color(0xFF1F1B2E)
      ..strokeWidth = max(3, s * 0.07)
      ..strokeCap = StrokeCap.square;
    for (var i = 0; i < p.cellCount; i++) {
      final r = square(i);
      if (i % n < n - 1) {
        canvas.drawLine(r.topRight, r.bottomRight, p.regions[i] == p.regions[i + 1] ? thin : thick);
      }
      if (i ~/ n < n - 1) {
        canvas.drawLine(r.bottomLeft, r.bottomRight, p.regions[i] == p.regions[i + n] ? thin : thick);
      }
    }
    canvas.drawRect(
        Rect.fromLTWH(o.x, o.y, n * s, n * s),
        Paint()
          ..color = const Color(0xFF1F1B2E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(4, s * 0.09));

    // Marks.
    final clashes = b.clashes;
    final marks = b.marks;
    for (var i = 0; i < p.cellCount; i++) {
      final r = square(i);
      switch (marks[i]) {
        case Mark.empty:
          break;
        case Mark.cross:
          final cross = Paint()
            ..color = const Color(0x99000000)
            ..strokeWidth = max(2, s * 0.05)
            ..strokeCap = StrokeCap.round;
          final d = s * 0.14;
          canvas.drawLine(r.center - Offset(d, d), r.center + Offset(d, d), cross);
          canvas.drawLine(r.center - Offset(d, -d), r.center + Offset(d, -d), cross);
        case Mark.queen:
          final glow = g.clearing > 0 ? 0.4 + 0.6 * sin(g.clearing * pi) : 0.0;
          if (glow > 0) canvas.drawCircle(r.center, s * 0.42, Paint()..color = Color.fromRGBO(255, 235, 59, glow * 0.6));
          _crown(canvas, r.center, s * 0.32, clashes.contains(i) ? const Color(0xFFD32F2F) : const Color(0xFFFFB300));
      }
    }

    // Hint: outline the squares it is about.
    final h = g.hint;
    if (h != null) {
      final color = h.kind == QueensHintKind.step ? const Color(0xFFFFEB3B) : const Color(0xFFFF5252);
      for (final cell in h.cells) {
        canvas.drawRect(square(cell).deflate(2), Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
      }
    }

    final below = o.y + n * s + 50;
    if (g.clearing > 0) {
      _label(canvas, '${'★' * g.lastStars}${'☆' * (3 - g.lastStars)}', Offset(0, below + 10), 44,
          color: const Color(0xFFFFD54F));
    } else if (h != null) {
      _label(canvas, h.text, Offset(0, below + 10), 16, color: const Color(0xFFFFFFFF), width: 380);
    } else {
      _label(canvas, 'Tap: ✕ then queen · drag to ✕', Offset(0, below), 15, color: const Color(0x99FFFFFF));
    }
  }

  void _crown(Canvas canvas, Offset center, double r, Color color) {
    final base = center.dy + r * 0.55, top = center.dy - r * 0.6;
    final path = Path()
      ..moveTo(center.dx - r, base)
      ..lineTo(center.dx - r, top + r * 0.3)
      ..lineTo(center.dx - r * 0.5, center.dy - r * 0.05)
      ..lineTo(center.dx, top)
      ..lineTo(center.dx + r * 0.5, center.dy - r * 0.05)
      ..lineTo(center.dx + r, top + r * 0.3)
      ..lineTo(center.dx + r, base)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(path, Paint()
      ..color = const Color(0xAA3E2723)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.5, r * 0.08));
  }

  void _label(Canvas canvas, String text, Offset center, double size,
      {Color color = const Color(0xFFFFFFFF), double? width}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w600)),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width ?? double.infinity);
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
