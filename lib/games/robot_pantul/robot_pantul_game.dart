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
import '../potion_sort/potion_sort_game.dart' show TextButtonComponent;
import 'pantul_logic.dart';

/// Robot Pantul: robots slide until something stops them. Get the star robot
/// onto the star, using the other robots as stoppers.
class RobotPantulGame extends FlameGame with TapCallbacks, DragCallbacks, KeyboardEvents, MiniGame<World> {
  RobotPantulGame({Future<PantulLevel> Function(int level)? makeLevel}) : _makeLevel = makeLevel ?? _computeLevel;

  static Future<PantulLevel> _computeLevel(int level) =>
      compute(generatePantulIsolate, (level, Random().nextInt(1 << 30), kIsWeb));

  static final Vector2 viewSize = Vector2(420, 760);
  static const double boardSpan = 360;
  static const double boardTop = -250;
  static const double clearTime = 1.6;
  static const double hintTime = 1.5;
  static const double swipeMin = 26;
  static const double tileTime = 0.15;
  static const double maxSlideTime = 0.6;
  static const double bumpTime = 0.18;

  /// Cap on the hint's search. It runs on the screen's thread, so it stays
  /// small enough never to freeze the game for long.
  static const int hintStates = 60000;

  /// Robot colours: the star robot first, then the helpers.
  static const List<Color> robotColors = [Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFF43A047), Color(0xFFFDD835)];

  final Future<PantulLevel> Function(int level) _makeLevel;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 1;
  PantulLevel? current;
  PantulBoard? board;
  int selected = 0;
  bool hintUsed = false;
  PantulMove? hint;
  double _hintLeft = 0;
  int lastStars = 0;

  bool _loading = false;
  double _clearLeft = 0;
  int _request = 0;
  (int, Future<PantulLevel>)? _next;

  // The robot sliding now: which one, from where, and time left.
  int _slideRobot = -1;
  int _slideFrom = 0;
  double _slideTime = 0;
  double _slideLeft = 0;

  // A robot that bumped against something without moving.
  int _bumpRobot = -1;
  Dir _bumpDir = Dir.up;
  double _bumpLeft = 0;

  int? _dragPointer;
  int? _dragRobot;
  bool _swipeUsed = false;
  Offset _swipe = Offset.zero;

  /// True while a level is loading, a robot is sliding, or the level-clear
  /// pause is running.
  bool get busy => _loading || _clearLeft > 0 || _slideLeft > 0;

  /// 0..1 during the level-clear pause.
  double get clearing => _clearLeft > 0 ? 1 - _clearLeft / clearTime : 0;

  @override
  String get scoreKey => 'robot_pantul';

  @override
  Color backgroundColor() => const Color(0xFF2E3440);

  /// Size of one tile for the current board.
  double get cell => boardSpan / (current?.grid.size ?? 6);

  /// Top-left corner of the board in world units.
  Vector2 get origin => Vector2(-boardSpan / 2, boardTop);

  Vector2 cellCenter(int c) {
    final size = current!.grid.size;
    return origin + Vector2((c % size + 0.5) * cell, (c ~/ size + 0.5) * cell);
  }

  /// Where robot [i] is drawn now, following its slide or bump.
  Vector2 robotCenter(int i) {
    final b = board!;
    final end = cellCenter(b.robots[i]);
    if (i == _slideRobot && _slideLeft > 0) {
      final t = 1 - _slideLeft / _slideTime;
      final eased = 1 - (1 - t) * (1 - t);
      final from = cellCenter(_slideFrom);
      return from + (end - from) * eased;
    }
    if (i == _bumpRobot && _bumpLeft > 0) {
      final push = sin(pi * (1 - _bumpLeft / bumpTime)) * cell * 0.12;
      return end + Vector2(_bumpDir.dc * push, _bumpDir.dr * push);
    }
    return end;
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(WorkshopView());
    world.add(TextButtonComponent('Undo', Vector2(-140, 320), undo)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Restart', Vector2(0, 320), restartLevel)..size = Vector2(110, 46));
    world.add(TextButtonComponent('Hint', Vector2(140, 320), showHint)..size = Vector2(110, 46));
    await loadBest();
    await _continueSavedRun();
  }

  static const String _levelKey = 'robot_pantul_progress_level';
  static const String _scoreKey = 'robot_pantul_progress_score';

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
    _dragPointer = null;
    _stopAnimations();
    status.value = 'Building the board…';
    final ahead = _next;
    _next = null;
    final future = ahead != null && ahead.$1 == level ? ahead.$2 : _makeLevel(level);
    final PantulLevel result;
    try {
      result = await future;
    } catch (_) {
      if (id == _request) {
        _loading = false;
        status.value = 'Could not build the board. Tap Restart.';
      }
      return;
    }
    if (id != _request) return;
    current = result;
    board = result.board();
    selected = 0;
    hintUsed = false;
    _clearHint();
    _loading = false;
    _updateStatus();
    final nextLevel = level + 1;
    _next = (nextLevel, _makeLevel(nextLevel)..ignore());
  }

  void _stopAnimations() {
    _slideLeft = 0;
    _slideRobot = -1;
    _bumpLeft = 0;
    _bumpRobot = -1;
  }

  void _updateStatus() {
    final c = current, b = board;
    if (c == null || b == null) return;
    status.value = 'Level $level · Moves ${b.moves} · Target ${c.fewest}';
  }

  void _clearHint() {
    hint = null;
    _hintLeft = 0;
  }

  /// Picks robot [robot] for the next swipe or arrow key.
  void select(int robot) {
    final b = board;
    if (busy || b == null || robot < 0 || robot >= b.robots.length || robot == selected) return;
    selected = robot;
    sfx(Sfx.tap, volume: 0.4);
  }

  /// Slides the selected robot in direction [d].
  void move(Dir d) => moveRobot(selected, d);

  /// Slides [robot] in direction [d]. A slide that goes nowhere only bumps.
  void moveRobot(int robot, Dir d) {
    final b = board;
    if (busy || b == null || robot < 0 || robot >= b.robots.length) return;
    final from = b.robots[robot];
    if (!b.move(robot, d)) {
      _bumpRobot = robot;
      _bumpDir = d;
      _bumpLeft = bumpTime;
      sfx(Sfx.thud, volume: 0.5);
      return;
    }
    selected = robot;
    _clearHint();
    final to = b.robots[robot];
    final size = b.grid.size;
    final tiles = (to % size - from % size).abs() + (to ~/ size - from ~/ size).abs();
    _slideRobot = robot;
    _slideFrom = from;
    _slideTime = min(tiles * tileTime, maxSlideTime);
    _slideLeft = _slideTime;
    sfx(Sfx.slide);
    _updateStatus();
    if (b.solved) _levelDone();
  }

  /// A tap on [cell]: selects the robot there, if any.
  void tapCell(int cell) {
    final b = board;
    if (busy || b == null) return;
    final robot = b.robots.indexOf(cell);
    if (robot >= 0) select(robot);
  }

  void undo() {
    final b = board;
    if (busy || b == null || !b.undo()) return;
    _clearHint();
    sfx(Sfx.click);
    _updateStatus();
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
    selected = 0;
    _clearHint();
    sfx(Sfx.click);
    _updateStatus();
  }

  void showHint() {
    final b = board;
    if (busy || b == null) return;
    hint = _storedHint(b) ?? solvePantul(b.grid, b.robots, maxStates: hintStates)?.firstOrNull;
    // Only a hint that actually helps costs stars.
    if (hint != null) {
      hintUsed = true;
      selected = hint!.robot;
    }
    _hintLeft = hint == null ? 0 : hintTime;
    sfx(hint == null ? Sfx.error : Sfx.ding);
    if (hint == null) status.value = 'No quick hint here. Try Restart.';
  }

  /// The next step of the level's own solution, while every move so far has
  /// followed it (always true right after Restart). Free: no search.
  PantulMove? _storedHint(PantulBoard b) {
    final solution = current?.solution ?? const <PantulMove>[];
    final done = b.history;
    if (done.length >= solution.length) return null;
    for (var i = 0; i < done.length; i++) {
      if (done[i] != solution[i]) return null;
    }
    return solution[done.length];
  }

  void _levelDone() {
    final c = current!, b = board!;
    lastStars = pantulStars(b.moves, c.fewest, hintUsed: hintUsed);
    addScore(10 * level + 10 * lastStars);
    // Levels never end the run, so save the best as it grows.
    if (score.value > best.value) {
      best.value = score.value;
      HighScores.save(scoreKey, score.value);
    }
    _saveProgress(level + 1, score.value);
    status.value = 'Level $level done! ${'★' * lastStars}${'☆' * (3 - lastStars)}';
    // The pause starts once the robot has stopped on the star.
    _clearLeft = clearTime + _slideTime;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_hintLeft > 0) {
      _hintLeft -= dt;
      if (_hintLeft <= 0) hint = null;
    }
    if (_bumpLeft > 0) _bumpLeft = max(0, _bumpLeft - dt);
    if (_slideLeft > 0) {
      _slideLeft -= dt;
      if (_slideLeft <= 0) {
        _slideLeft = 0;
        _slideRobot = -1;
        sfx(Sfx.thud, volume: 0.4);
        if (_clearLeft > 0 && board != null) {
          sfx(Sfx.success);
          world.add(Burst(at: cellCenter(board!.robots[0]), color: const Color(0xFFFFD54F), count: 14, speed: 140));
        }
      }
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

  int? _cellAt(Vector2 world) {
    final c = current;
    if (c == null) return null;
    final p = world - origin;
    final col = (p.x / cell).floor(), row = (p.y / cell).floor();
    if (row < 0 || col < 0 || row >= c.grid.size || col >= c.grid.size) return null;
    return row * c.grid.size + col;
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
    _swipe = Offset.zero;
    _swipeUsed = false;
    final at = _cellAt(camera.globalToLocal(event.canvasPosition));
    final robot = at == null ? -1 : (board?.robots.indexOf(at) ?? -1);
    _dragRobot = robot >= 0 ? robot : null;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (event.pointerId != _dragPointer || _swipeUsed) return;
    final a = camera.globalToLocal(event.canvasStartPosition);
    final b = camera.globalToLocal(event.canvasEndPosition);
    _swipe += Offset(b.x - a.x, b.y - a.y);
    if (_swipe.distance <= swipeMin) return;
    // One move per swipe.
    _swipeUsed = true;
    final d = _swipe.dx.abs() > _swipe.dy.abs()
        ? (_swipe.dx > 0 ? Dir.right : Dir.left)
        : (_swipe.dy > 0 ? Dir.down : Dir.up);
    moveRobot(_dragRobot ?? selected, d);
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

  static final List<LogicalKeyboardKey> _robotKeys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
  ];

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final key = event.logicalKey;
    final d = _keys[key];
    final pick = _robotKeys.indexOf(key);
    if (d == null && pick < 0 && key != LogicalKeyboardKey.tab) return KeyEventResult.ignored;
    if (event is KeyDownEvent) {
      if (d != null) {
        move(d);
      } else if (pick >= 0) {
        select(pick);
      } else if (board != null) {
        select((selected + 1) % board!.robots.length);
      }
    }
    return KeyEventResult.handled;
  }
}

/// Draws the workshop floor, walls, goal, robots, hint and messages.
class WorkshopView extends Component with HasGameReference<RobotPantulGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    final c = g.current, b = g.board;
    if (c == null || b == null) {
      _label(canvas, g.status.value, const Offset(0, RobotPantulGame.boardTop + 180), 20);
      return;
    }
    final grid = c.grid;
    final s = g.cell;
    final o = g.origin;
    Rect square(int cell) => Rect.fromLTWH(o.x + (cell % grid.size) * s, o.y + (cell ~/ grid.size) * s, s, s);

    // Floor tiles and blocks.
    for (var i = 0; i < grid.size * grid.size; i++) {
      final r = square(i);
      if (grid.blocks.contains(i)) {
        canvas.drawRect(r, Paint()..color = const Color(0xFF4C566A));
        canvas.drawRect(r.deflate(s * 0.12), Paint()..color = const Color(0xFF3B4252));
      } else {
        final light = (i % grid.size + i ~/ grid.size).isEven;
        canvas.drawRect(r, Paint()..color = light ? const Color(0xFFE5E9F0) : const Color(0xFFD8DEE9));
      }
    }

    // Goal: a star square in the star robot's colour.
    final goal = square(grid.goal);
    canvas.drawRect(goal.deflate(2), Paint()..color = RobotPantulGame.robotColors[0].withValues(alpha: 0.25));
    _star(canvas, goal.center, s * 0.3, Paint()..color = RobotPantulGame.robotColors[0].withValues(alpha: 0.7));

    // Edge walls as thick bars, plus the board's frame.
    final wall = Paint()
      ..color = const Color(0xFF2E3440)
      ..strokeWidth = max(4, s * 0.1)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < grid.size * grid.size; i++) {
      final r = square(i);
      for (final d in grid.wallsAt(i)) {
        switch (d) {
          case Dir.up:
            canvas.drawLine(r.topLeft, r.topRight, wall);
          case Dir.down:
            canvas.drawLine(r.bottomLeft, r.bottomRight, wall);
          case Dir.left:
            canvas.drawLine(r.topLeft, r.bottomLeft, wall);
          case Dir.right:
            canvas.drawLine(r.topRight, r.bottomRight, wall);
        }
      }
    }
    canvas.drawRect(
        Rect.fromLTWH(o.x, o.y, grid.size * s, grid.size * s),
        Paint()
          ..color = const Color(0xFF81A1C1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);

    // Robots: round toys with their number; the star robot wears a star.
    for (var i = 0; i < b.robots.length; i++) {
      final at = g.robotCenter(i).toOffset();
      final color = RobotPantulGame.robotColors[i % RobotPantulGame.robotColors.length];
      if (i == g.selected && g.clearing == 0) {
        canvas.drawCircle(at, s * 0.44, Paint()..color = const Color(0x66FFFFFF));
        canvas.drawCircle(at, s * 0.44, Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
      }
      canvas.drawCircle(at + Offset(0, s * 0.04), s * 0.36, Paint()..color = const Color(0x44000000));
      canvas.drawCircle(at, s * 0.34, Paint()..color = color);
      canvas.drawCircle(at - Offset(s * 0.1, s * 0.1), s * 0.1, Paint()..color = const Color(0x55FFFFFF));
      if (i == 0) {
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(g.clearing * 2 * pi * 2);
        _star(canvas, Offset.zero, s * 0.2, Paint()..color = const Color(0xFFFFFFFF));
        canvas.restore();
      } else {
        _label(canvas, '${i + 1}', at, s * 0.32, color: i == 3 ? const Color(0xFF2E3440) : const Color(0xFFFFFFFF));
      }
    }

    // Hint: ring the robot and point the way.
    final h = g.hint;
    if (h != null) {
      final at = g.robotCenter(h.robot).toOffset();
      canvas.drawCircle(at, s * 0.46, Paint()
        ..color = const Color(0xFFFFEB3B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
      final d = Offset(h.dir.dc.toDouble(), h.dir.dr.toDouble());
      final tip = at + d * (s * 0.95);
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

    final below = o.y + grid.size * s + 50;
    if (g.clearing > 0) {
      _label(canvas, '${'★' * g.lastStars}${'☆' * (3 - g.lastStars)}', Offset(0, below + 10), 44,
          color: const Color(0xFFFFD54F));
    } else {
      _label(canvas, 'Swipe a robot · tap to pick one', Offset(0, below), 15, color: const Color(0x99FFFFFF));
    }
  }

  void _star(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.45;
      final a = -pi / 2 + i * pi / 5;
      final p = center + Offset(cos(a), sin(a)) * radius;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  void _label(Canvas canvas, String text, Offset center, double size, {Color color = const Color(0xFFFFFFFF)}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
