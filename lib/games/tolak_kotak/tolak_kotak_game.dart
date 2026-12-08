import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/high_scores.dart';
import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/mini_game.dart';
import '../jalan_sesak/jam_logic.dart' show starsFor;
import '../potion_sort/potion_sort_game.dart' show TextButtonComponent;
import 'kotak_logic.dart';

/// Tolak Kotak: walk the porter around the storeroom and push every crate
/// onto a marked spot. You can push but never pull, so think ahead.
class TolakKotakGame extends FlameGame with TapCallbacks, DragCallbacks, KeyboardEvents, MiniGame<World> {
  TolakKotakGame({Future<KotakLevel> Function(int level)? makeLevel}) : _makeLevel = makeLevel ?? _computeLevel;

  static Future<KotakLevel> _computeLevel(int level) =>
      compute(generateKotakIsolate, (level, Random().nextInt(1 << 30), kIsWeb));

  static final Vector2 viewSize = Vector2(420, 760);
  static const double boardSpan = 380;
  static const double boardTop = -260;
  static const double clearTime = 1.6;
  static const double hintTime = 1.5;
  static const double swipeStep = 26;

  final Future<KotakLevel> Function(int level) _makeLevel;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 1;
  KotakLevel? current;
  bool hintUsed = false;
  KotakPush? hint;
  double _hintLeft = 0;
  int lastStars = 0;

  bool _loading = false;
  double _clearLeft = 0;
  int _request = 0;
  (int, Future<KotakLevel>)? _next;

  int? _dragPointer;
  Offset _swipe = Offset.zero;
  bool _swipeUsed = false;

  /// True while a level is loading or the level-clear pause is running.
  bool get busy => _loading || _clearLeft > 0;

  /// 0..1 during the level-clear pause.
  double get clearing => _clearLeft > 0 ? 1 - _clearLeft / clearTime : 0;

  bool get showStuck => current?.board.hasStuckCrate ?? false;

  @override
  String get scoreKey => 'tolak_kotak';

  @override
  Color backgroundColor() => const Color(0xFF3E2C23);

  /// Size of one square for the current room.
  double get cell {
    final room = current?.board.room;
    if (room == null) return 40;
    return min(boardSpan / room.width, boardSpan / room.height);
  }

  /// Top-left corner of the room in world units.
  Vector2 get origin {
    final room = current?.board.room;
    if (room == null) return Vector2(-boardSpan / 2, boardTop);
    return Vector2(-room.width * cell / 2, boardTop);
  }

  Vector2 cellCenter(int c) {
    final w = current!.board.room.width;
    return origin + Vector2((c % w + 0.5) * cell, (c ~/ w + 0.5) * cell);
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(StoreroomView());
    world.add(TextButtonComponent('Undo', Vector2(-140, 320), undo)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Restart', Vector2(0, 320), restartLevel)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Hint', Vector2(140, 320), showHint)..size = Vector2(110, 46));
    await loadBest();
    await _continueSavedRun();
  }

  static const String _levelKey = 'tolak_kotak_progress_level';
  static const String _scoreKey = 'tolak_kotak_progress_score';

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
    _dragPointer = null;
    status.value = 'Stacking crates…';
    final ahead = _next;
    _next = null;
    final future = ahead != null && ahead.$1 == level ? ahead.$2 : _makeLevel(level);
    final KotakLevel result;
    try {
      result = await future;
    } catch (_) {
      if (id == _request) {
        _loading = false;
        status.value = 'Could not stack the crates. Tap Restart.';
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
    final nextLevel = level + 1;
    _next = (nextLevel, _makeLevel(nextLevel)..ignore());
  }

  void _updateStatus() {
    final c = current;
    if (c == null) return;
    status.value = 'Level $level · Pushes ${c.board.pushes} · Target ${c.fewest}';
  }

  void _clearHint() {
    hint = null;
    _hintLeft = 0;
  }

  /// One step (or push) in direction [d].
  void move(Dir d) {
    final c = current;
    if (busy || c == null) return;
    final wasStuck = c.board.hasStuckCrate;
    switch (c.board.step(d)) {
      case StepResult.blocked:
        sfx(Sfx.thud, volume: 0.5);
        return;
      case StepResult.walked:
        sfx(Sfx.tap, volume: 0.4);
      case StepResult.pushed:
        sfx(Sfx.slide);
        _clearHint();
        _updateStatus();
        if (c.board.isSolved) {
          _levelDone();
        } else if (!wasStuck && c.board.hasStuckCrate) {
          sfx(Sfx.error);
          buzz();
        }
    }
  }

  /// Walks to [cell] by the shortest way. Never pushes.
  void tapCell(int cell) {
    final c = current;
    if (busy || c == null) return;
    if (c.board.walkTo(cell)) sfx(Sfx.tap, volume: 0.4);
  }

  void undo() {
    final c = current;
    if (busy || c == null || !c.board.canUndo) return;
    c.board.undo();
    _clearHint();
    sfx(Sfx.click);
    _updateStatus();
  }

  void restartLevel() {
    if (busy) return;
    final c = current;
    if (c == null) {
      // The level failed to load; try again.
      loadLevel();
      return;
    }
    c.board.restart();
    _clearHint();
    sfx(Sfx.click);
    _updateStatus();
  }

  void showHint() {
    final c = current;
    if (busy || c == null) return;
    hint = hintFor(c.board, c.distances);
    // Only a hint that actually helps costs stars.
    if (hint != null) hintUsed = true;
    _hintLeft = hint == null ? 0 : hintTime;
    sfx(hint == null ? Sfx.error : Sfx.ding);
  }

  void _levelDone() {
    final c = current!;
    lastStars = starsFor(c.board.pushes, c.fewest, hintUsed: hintUsed);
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
    for (final crate in c.board.crates) {
      world.add(Burst(at: cellCenter(crate), color: const Color(0xFFFFD54F), count: 10, speed: 120));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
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

  // ---- Input ----------------------------------------------------------------

  /// Walks on lift-off, not touch-down: a finger that moves becomes a swipe
  /// and the tap is cancelled, so a swipe never walks the porter first.
  @override
  void onTapUp(TapUpEvent event) {
    final c = current;
    if (busy || c == null || _dragPointer != null) return;
    final p = camera.globalToLocal(event.canvasPosition) - origin;
    final room = c.board.room;
    final col = (p.x / cell).floor(), row = (p.y / cell).floor();
    if (row < 0 || col < 0 || row >= room.height || col >= room.width) return;
    tapCell(row * room.width + col);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (_dragPointer != null) return;
    _dragPointer = event.pointerId;
    _swipe = Offset.zero;
    _swipeUsed = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (event.pointerId != _dragPointer || _swipeUsed) return;
    final a = camera.globalToLocal(event.canvasStartPosition);
    final b = camera.globalToLocal(event.canvasEndPosition);
    _swipe += Offset(b.x - a.x, b.y - a.y);
    if (_swipe.distance <= swipeStep) return;
    // One step per swipe: a phone reports a swipe as many small movements,
    // and counting each stretch walked several squares at once.
    _swipeUsed = true;
    move(_swipe.dx.abs() > _swipe.dy.abs()
        ? (_swipe.dx > 0 ? Dir.right : Dir.left)
        : (_swipe.dy > 0 ? Dir.down : Dir.up));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (event.pointerId == _dragPointer) _dragPointer = null;
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    if (event.pointerId == _dragPointer) _dragPointer = null;
  }

  static final Map<LogicalKeyboardKey, Dir> _keys = {
    LogicalKeyboardKey.arrowUp: Dir.up,
    LogicalKeyboardKey.arrowDown: Dir.down,
    LogicalKeyboardKey.arrowLeft: Dir.left,
    LogicalKeyboardKey.arrowRight: Dir.right,
    LogicalKeyboardKey.keyW: Dir.up,
    LogicalKeyboardKey.keyS: Dir.down,
    LogicalKeyboardKey.keyA: Dir.left,
    LogicalKeyboardKey.keyD: Dir.right,
  };

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final d = _keys[event.logicalKey];
    if (d == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent || event is KeyRepeatEvent) move(d);
    return KeyEventResult.handled;
  }
}

/// Draws the storeroom, crates, porter, hint and messages.
class StoreroomView extends Component with HasGameReference<TolakKotakGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    final c = g.current;
    if (c == null) {
      _label(canvas, g.status.value, const Offset(0, TolakKotakGame.boardTop + 190), 20);
      return;
    }
    final room = c.board.room;
    final s = g.cell;
    final o = g.origin;
    Rect square(int cell) =>
        Rect.fromLTWH(o.x + (cell % room.width) * s, o.y + (cell ~/ room.width) * s, s, s);

    // Floor planks and brick walls.
    for (var i = 0; i < room.cellCount; i++) {
      final r = square(i);
      if (room.isWall(i)) {
        canvas.drawRect(r, Paint()..color = const Color(0xFF8C3B2E));
        final mortar = Paint()
          ..color = const Color(0xFF6B2C22)
          ..strokeWidth = 1.5;
        canvas.drawLine(Offset(r.left, r.center.dy), Offset(r.right, r.center.dy), mortar);
        canvas.drawLine(Offset(r.center.dx, r.top), Offset(r.center.dx, r.center.dy), mortar);
        canvas.drawLine(Offset(r.left + s / 4, r.center.dy), Offset(r.left + s / 4, r.bottom), mortar);
      } else {
        canvas.drawRect(r, Paint()..color = (i ~/ room.width).isEven ? const Color(0xFFD9B48A) : const Color(0xFFCFA97E));
        canvas.drawLine(Offset(r.left, r.bottom), Offset(r.right, r.bottom), Paint()..color = const Color(0x22000000));
      }
    }

    // Goal spots.
    for (final goal in room.goals) {
      final r = square(goal);
      canvas.drawCircle(r.center, s * 0.28, Paint()
        ..color = const Color(0xFF2E7D32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
      canvas.drawCircle(r.center, s * 0.1, Paint()..color = const Color(0xFF2E7D32));
    }

    // Crates.
    for (final crate in c.board.crates) {
      final onGoal = room.goals.contains(crate);
      final r = square(crate).deflate(s * 0.08);
      if (onGoal) {
        canvas.drawRRect(RRect.fromRectAndRadius(r.inflate(3), Radius.circular(s * 0.14)),
            Paint()..color = const Color(0x88FFEB3B));
      }
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(s * 0.1)),
          Paint()..color = onGoal ? const Color(0xFFE0A030) : const Color(0xFFA86A32));
      final edge = Paint()
        ..color = const Color(0xFF6D4220)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawRRect(RRect.fromRectAndRadius(r.deflate(s * 0.08), Radius.circular(s * 0.06)), edge);
      canvas.drawLine(r.deflate(s * 0.08).topLeft, r.deflate(s * 0.08).bottomRight, edge);
      canvas.drawLine(r.deflate(s * 0.08).topRight, r.deflate(s * 0.08).bottomLeft, edge);
    }

    // Porter: a round head over a blue shirt.
    final p = square(c.board.player);
    canvas.drawCircle(p.center + Offset(0, s * 0.14), s * 0.3, Paint()..color = const Color(0xFF1E88E5));
    canvas.drawCircle(p.center - Offset(0, s * 0.12), s * 0.2, Paint()..color = const Color(0xFFFFCC99));
    canvas.drawArc(Rect.fromCircle(center: p.center - Offset(0, s * 0.16), radius: s * 0.21), pi, pi, true,
        Paint()..color = const Color(0xFF4E342E));

    // Hint: outline the crate and point the way.
    final h = g.hint;
    if (h != null) {
      final r = square(h.crate);
      canvas.drawRRect(RRect.fromRectAndRadius(r.inflate(2), Radius.circular(s * 0.14)), Paint()
        ..color = const Color(0xFFFFEB3B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
      final d = Offset(h.dir.dc.toDouble(), h.dir.dr.toDouble());
      final tip = r.center + d * (s * 0.95);
      final side = Offset(-d.dy, d.dx);
      final back = tip - d * (s * 0.35);
      canvas.drawPath(
          Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo((back + side * s * 0.22).dx, (back + side * s * 0.22).dy)
            ..lineTo((back - side * s * 0.22).dx, (back - side * s * 0.22).dy)
            ..close(),
          Paint()..color = const Color(0xFFFFEB3B));
    }

    final below = o.y + room.height * s + 50;
    if (g.clearing > 0) {
      _label(canvas, '${'★' * g.lastStars}${'☆' * (3 - g.lastStars)}', Offset(0, below + 10), 44,
          color: const Color(0xFFFFD54F));
    } else if (g.showStuck) {
      _label(canvas, 'Stuck! Undo?', Offset(0, below), 22, color: const Color(0xFFFF8A80));
    } else {
      _label(canvas, 'Swipe to walk · tap a square to go there', Offset(0, below), 15, color: const Color(0x99FFFFFF));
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
