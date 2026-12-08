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
import 'maze_logic.dart';

/// Maze Runner: swipe to race through a fresh maze to the exit before time
/// runs out. Coins add time. Later mazes are bigger, and some are dark.
class MazeRunnerGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  MazeRunnerGame({Random? rng}) : rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const Offset areaCenter = Offset(0, 44);
  static const double areaW = 396, areaH = 540;
  static const double runSpeed = 16; // Cells per second.
  static const int coinSeconds = 3;

  final Random rng;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 1;
  late MazeLevel spec;
  late Maze maze;
  (int, int) cell = (0, 0);

  /// Where the runner is drawn, in cells (it glides between them).
  Offset drawn = Offset.zero;
  final List<(int, int)> _path = [];
  int? _queued;
  Set<(int, int)> coins = {};
  final Set<(int, int)> visited = {};
  double timeLeft = 0;
  double? _doneTimer;
  int mazesDone = 0;
  int coinsTaken = 0;
  double time = 0;
  Offset _drag = Offset.zero;
  int? _dragDir;

  @override
  String get scoreKey => 'maze_runner';

  @override
  Color backgroundColor() => const Color(0xFF14202E);

  (int, int) get exit => (maze.width - 1, maze.height - 1);
  double get cellSize => min(areaW / maze.width, areaH / maze.height);
  Offset get origin => areaCenter - Offset(maze.width * cellSize / 2, maze.height * cellSize / 2);
  Offset cellCenter(double x, double y) => origin + Offset((x + 0.5) * cellSize, (y + 0.5) * cellSize);

  bool get canMove => _doneTimer == null && !isGameOver.value;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(MazeView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    mazesDone = 0;
    coinsTaken = 0;
    _newMaze();
  }

  void _newMaze() {
    spec = MazeLevel.forLevel(level);
    maze = Maze(spec.width, spec.height, rng: rng);
    cell = (0, 0);
    drawn = Offset.zero;
    _path.clear();
    _queued = null;
    visited
      ..clear()
      ..add(cell);
    final ends = maze.deadEnds..shuffle(rng);
    coins = ends.take(spec.coins).toSet();
    timeLeft = spec.seconds.toDouble();
    _doneTimer = null;
    _status();
  }

  void _status() {
    status.value = 'Maze $level${spec.fog ? ' · Lights out!' : ''} · ${timeLeft.ceil()}s';
  }

  // ---- Input ----

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || !canMove) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final d = Offset(v.x, v.y) - cellCenter(drawn.dx, drawn.dy);
    if (d.distance < cellSize * 0.4) return;
    go(d.dx.abs() > d.dy.abs() ? (d.dx > 0 ? east : west) : (d.dy > 0 ? south : north));
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _drag = Offset.zero;
    _dragDir = null;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final a = camera.globalToLocal(event.canvasStartPosition);
    final b = camera.globalToLocal(event.canvasEndPosition);
    _drag += Offset(b.x - a.x, b.y - a.y);
    // A long enough swipe moves straight away; bend the swipe to chain a
    // turn. More of the same way is not another move, or a straight phone
    // swipe would run on past the next junction.
    if (_drag.distance > 26) {
      final dir = _drag.dx.abs() > _drag.dy.abs() ? (_drag.dx > 0 ? east : west) : (_drag.dy > 0 ? south : north);
      if (dir != _dragDir) go(dir);
      _dragDir = dir;
      _drag = Offset.zero;
    }
  }

  /// Runs in [dir]. While running, remembers it for the next junction.
  void go(int dir) {
    if (!canMove) return;
    if (_path.isNotEmpty) {
      _queued = dir;
      return;
    }
    final (x, y) = cell;
    final run = maze.run(x, y, dir, stops: {exit, ...coins});
    if (run.isEmpty) {
      buzz();
      return;
    }
    _path.addAll(run);
    sfx(Sfx.whoosh, volume: 0.25);
  }

  // ---- Clock ----

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;

    final d = _doneTimer;
    if (d != null) {
      _doneTimer = d + dt;
      if (_doneTimer! > 1.3) {
        level++;
        _newMaze();
      }
      return;
    }

    final before = timeLeft.ceil();
    timeLeft -= dt;
    if (timeLeft.ceil() != before) {
      _status();
      if (timeLeft <= 5 && timeLeft > 0) sfx(Sfx.tick, volume: 0.4);
    }
    if (timeLeft <= 0) {
      timeLeft = 0;
      status.value = 'Out of time!';
      sfx(Sfx.lose);
      endGame();
      return;
    }

    // Glide along the path.
    var move = runSpeed * dt;
    while (move > 0 && _path.isNotEmpty) {
      final (tx, ty) = _path.first;
      final target = Offset(tx.toDouble(), ty.toDouble());
      final gap = (target - drawn).distance;
      if (gap <= move) {
        drawn = target;
        move -= gap;
        _path.removeAt(0);
        _enter((tx, ty));
        if (_doneTimer != null) return;
      } else {
        drawn += (target - drawn) / gap * move;
        move = 0;
      }
    }
    if (_path.isEmpty && _queued != null) {
      final q = _queued!;
      _queued = null;
      go(q);
    }
  }

  void _enter((int, int) c) {
    cell = c;
    visited.add(c);
    if (coins.remove(c)) {
      coinsTaken++;
      timeLeft += coinSeconds;
      addScore(10);
      sfx(Sfx.coin);
      final p = cellCenter(c.$1.toDouble(), c.$2.toDouble());
      world.add(FloatingText('+${coinSeconds}s', at: Vector2(p.dx, p.dy - 10), color: const Color(0xFFFFD447), fontSize: 18, rise: 30));
    }
    if (c == exit) _finishMaze();
  }

  void _finishMaze() {
    _path.clear();
    _queued = null;
    mazesDone++;
    final pts = 50 + level * 10 + timeLeft.floor() * 3;
    addScore(pts);
    sfx(Sfx.levelup);
    buzz(heavy: true);
    final p = cellCenter(exit.$1.toDouble(), exit.$2.toDouble());
    world.add(Burst(at: Vector2(p.dx, p.dy), color: const Color(0xFF7CFFB2), count: 30, speed: 180));
    world.add(FloatingText('+$pts', at: Vector2(0, areaCenter.dy - 40), color: const Color(0xFFFFD447), fontSize: 30, rise: 50, life: 1.2));
    status.value = 'Maze $level cleared!';
    _doneTimer = 0;
  }
}

class MazeView extends Component with HasGameReference<MazeRunnerGame> {
  static const Color wall = Color(0xFF7FB3FF);
  static const Color floor = Color(0xFF1C2E44);

  @override
  void render(Canvas canvas) {
    final g = game;
    final m = g.maze;
    final s = g.cellSize;
    final o = g.origin;
    final rect = Rect.fromLTWH(o.dx, o.dy, m.width * s, m.height * s);

    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(8), const Radius.circular(10)), Paint()..color = const Color(0xFF0B131D));
    canvas.drawRect(rect, Paint()..color = floor);

    // Where you've been.
    final trail = Paint()..color = const Color(0x2266E0FF);
    for (final (x, y) in g.visited) {
      canvas.drawRect(Rect.fromLTWH(o.dx + x * s, o.dy + y * s, s, s), trail);
    }

    // Exit and coins.
    final ex = g.cellCenter(g.exit.$1.toDouble(), g.exit.$2.toDouble());
    final pulse = 0.5 + 0.5 * sin(g.time * 5);
    canvas.drawRect(Rect.fromCenter(center: ex, width: s * 0.8, height: s * 0.8), Paint()..color = Color.fromRGBO(124, 255, 178, 0.55 + 0.35 * pulse));
    drawCenteredText(canvas, '★', ex, size: s * 0.5, color: const Color(0xFF0B3D2A));
    for (final (x, y) in g.coins) {
      final c = g.cellCenter(x.toDouble(), y.toDouble());
      canvas.drawCircle(c, s * 0.24, Paint()..color = const Color(0xFFFFC93C));
      canvas.drawCircle(c, s * 0.14, Paint()..color = const Color(0xFFFFE082));
    }

    // Walls.
    final wp = Paint()
      ..color = wall
      ..strokeWidth = max(2.0, s * 0.1)
      ..strokeCap = StrokeCap.round;
    for (var y = 0; y < m.height; y++) {
      for (var x = 0; x < m.width; x++) {
        final l = o.dx + x * s, t = o.dy + y * s;
        if (!m.canGo(x, y, north)) canvas.drawLine(Offset(l, t), Offset(l + s, t), wp);
        if (!m.canGo(x, y, west)) canvas.drawLine(Offset(l, t), Offset(l, t + s), wp);
        if (x == m.width - 1 && !m.canGo(x, y, east)) canvas.drawLine(Offset(l + s, t), Offset(l + s, t + s), wp);
        if (y == m.height - 1 && !m.canGo(x, y, south)) canvas.drawLine(Offset(l, t + s), Offset(l + s, t + s), wp);
      }
    }

    // The runner.
    final r = g.cellCenter(g.drawn.dx, g.drawn.dy);
    canvas.drawCircle(r.translate(0, 2), s * 0.32, Paint()..color = const Color(0x66000000));
    canvas.drawCircle(r, s * 0.32, Paint()..color = const Color(0xFFFF6B6B));
    canvas.drawCircle(r.translate(-s * 0.09, -s * 0.09), s * 0.1, Paint()..color = const Color(0xAAFFFFFF));

    // Lights out: only a circle around the runner is visible.
    if (g.spec.fog) {
      final dark = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(rect.inflate(10))
        ..addOval(Rect.fromCircle(center: r, radius: s * 2.8));
      canvas.drawPath(dark, Paint()..color = const Color(0xF20B131D));
      canvas.drawCircle(r, s * 2.8, Paint()
        ..shader = RadialGradient(colors: const [Color(0x000B131D), Color(0xCC0B131D)], stops: const [0.6, 1.0]).createShader(Rect.fromCircle(center: r, radius: s * 2.8)));
    }

    // Timer bar.
    final frac = (g.timeLeft / g.spec.seconds).clamp(0.0, 1.0);
    final bar = Rect.fromLTWH(-190, rect.top - 30, 380, 12);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(6)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height), const Radius.circular(6)),
        Paint()..color = g.timeLeft <= 5 ? const Color(0xFFFF5252) : const Color(0xFF7CFFB2));
    drawCenteredText(canvas, 'Swipe to run · coins add ${MazeRunnerGame.coinSeconds}s', Offset(0, rect.bottom + 26), size: 12, color: const Color(0x99FFFFFF), weight: FontWeight.w700);
  }
}
