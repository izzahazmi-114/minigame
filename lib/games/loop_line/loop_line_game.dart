import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'loop_levels.dart';
import 'loop_logic.dart';

/// Loop Line: draw one closed loop so every number counts its sides.
class LoopLineGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  LoopLineGame({List<LoopPuzzle>? puzzles}) : puzzles = puzzles ?? loopPuzzles;

  static final Vector2 viewSize = Vector2(420, 760);
  static const double buttonY = 300;
  static const int maxHints = 3;
  static const double revealTime = 2.0;
  static const Color ink = Color(0xFF2E3A59);
  static const Color lineColor = Color(0xFF3D7BF7);

  final List<LoopPuzzle> puzzles;
  final ValueNotifier<String> status = ValueNotifier('');

  int puzzleIndex = 0;
  late LoopPuzzle puzzle;
  late LoopGrid grid;
  late List<int?> clues;
  late Set<int> answer;
  late List<EdgeMark> marks;

  int hintsLeft = maxHints;
  int solvedCount = 0;
  double elapsed = 0;
  bool usedHint = false;

  /// The edge a hint just showed, and how long ago.
  int? hintEdge;
  double hintAge = 0;

  /// Time since the current loop was closed, or null.
  double? revealing;

  // Dragging from dot to dot.
  (int, int)? _dragDot;
  EdgeMark? _dragPaint;
  bool _dragged = false;

  @override
  String get scoreKey => 'loop_line';

  @override
  Color backgroundColor() => const Color(0xFFF1F4FA);

  double get cell => min(62, 360 / max(puzzle.cols, puzzle.rows));

  Vector2 get origin => Vector2(-cell * puzzle.cols / 2, -40 - cell * puzzle.rows / 2);

  Vector2 dotPos(int r, int c) => origin + Vector2(c * cell, r * cell);

  Rect button(bool hint) => Rect.fromCenter(center: Offset(hint ? -62 : 62, buttonY), width: 112, height: 50);

  bool get _canPlay => !isGameOver.value && !paused && revealing == null;

  Set<int> get lines => {for (var e = 0; e < marks.length; e++) if (marks[e] == EdgeMark.line) e};

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(LoopView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    hintsLeft = maxHints;
    solvedCount = 0;
    _startPuzzle(0);
  }

  void _startPuzzle(int i) {
    puzzleIndex = i;
    puzzle = puzzles[i];
    grid = LoopGrid(puzzle.rows, puzzle.cols);
    clues = puzzle.clues;
    answer = puzzle.solution();
    marks = List.filled(grid.edgeCount, EdgeMark.empty);
    elapsed = 0;
    usedHint = false;
    hintEdge = null;
    revealing = null;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Loop ${puzzleIndex + 1}/${puzzles.length} · ${puzzle.cols}×${puzzle.rows}';
  }

  /// How many sides of cell [i] have a line now.
  int sidesDrawn(int i) => grid.sidesOn(i, (e) => marks[e] == EdgeMark.line);

  /// The edge nearest [p], if [p] is close enough to it.
  int? edgeAt(Vector2 p) {
    final local = (p - origin) / cell;
    int? best;
    var bestD = 0.36;
    for (var e = 0; e < grid.edgeCount; e++) {
      final (a, b) = grid.ends(e);
      final mid = Vector2((a.$2 + b.$2) / 2, (a.$1 + b.$1) / 2);
      final d = grid.isHorizontal(e) ? max((local.x - mid.x).abs() - 0.5, 0) + (local.y - mid.y).abs() : max((local.y - mid.y).abs() - 0.5, 0) + (local.x - mid.x).abs();
      if (d < bestD) {
        bestD = d.toDouble();
        best = e;
      }
    }
    return best;
  }

  /// The dot nearest [p], or null if [p] is off the grid.
  (int, int)? dotAt(Vector2 p, {double reach = 0.5}) {
    final local = (p - origin) / cell;
    final r = local.y.round(), c = local.x.round();
    if (r < 0 || c < 0 || r > puzzle.rows || c > puzzle.cols) return null;
    if ((local.y - r).abs() > reach || (local.x - c).abs() > reach) return null;
    return (r, c);
  }

  @override
  void onTapDown(TapDownEvent event) => _dragged = false;

  @override
  void onTapUp(TapUpEvent event) {
    if (!_canPlay || _dragged) return;
    final p = camera.globalToLocal(event.canvasPosition);
    if (button(true).contains(p.toOffset())) {
      hint();
      return;
    }
    if (button(false).contains(p.toOffset())) {
      clear();
      return;
    }
    final e = edgeAt(p);
    if (e != null) tapEdge(e);
  }

  /// A tap cycles an edge: empty → line → cross → empty.
  void tapEdge(int e) {
    if (!_canPlay) return;
    final next = switch (marks[e]) {
      EdgeMark.empty => EdgeMark.line,
      EdgeMark.line => EdgeMark.cross,
      EdgeMark.cross => EdgeMark.empty,
    };
    setEdge(e, next);
  }

  void setEdge(int e, EdgeMark mark) {
    if (!_canPlay || marks[e] == mark) return;
    marks[e] = mark;
    if (hintEdge == e) hintEdge = null;
    sfx(mark == EdgeMark.line ? Sfx.click : Sfx.tick, volume: 0.5);
    if (mark == EdgeMark.line) _checkSolved();
  }

  /// Clears every line and cross.
  void clear() {
    if (!_canPlay) return;
    if (marks.every((m) => m == EdgeMark.empty)) return;
    marks = List.filled(grid.edgeCount, EdgeMark.empty);
    hintEdge = null;
    sfx(Sfx.whoosh);
    buzz();
  }

  /// Fixes one edge that disagrees with the answer, preferring a missing line.
  void hint() {
    if (!_canPlay) return;
    if (hintsLeft <= 0) {
      sfx(Sfx.error);
      shake(4);
      return;
    }
    int? pick;
    // A wrong line first: it's the mistake that blocks the most.
    for (var e = 0; e < marks.length && pick == null; e++) {
      if (marks[e] == EdgeMark.line && !answer.contains(e)) pick = e;
    }
    for (var e = 0; e < marks.length && pick == null; e++) {
      if (answer.contains(e) && marks[e] != EdgeMark.line) pick = e;
    }
    if (pick == null) return;
    hintsLeft--;
    usedHint = true;
    marks[pick] = answer.contains(pick) ? EdgeMark.line : EdgeMark.cross;
    hintEdge = pick;
    hintAge = 0;
    sfx(Sfx.powerup);
    buzz();
    _checkSolved();
  }

  void _checkSolved() {
    if (!grid.solves(lines, clues)) return;
    solvedCount++;
    final cells = puzzle.rows * puzzle.cols;
    final timeBonus = max(0, cells * 3 - elapsed.round());
    final points = cells * 2 + timeBonus + (usedHint ? 0 : 20);
    addScore(points);
    sfx(Sfx.success);
    buzz(heavy: true);
    revealing = 0;
    _dragDot = null;
    final center = origin + Vector2(puzzle.cols * cell / 2, puzzle.rows * cell / 2);
    world.add(Burst(at: center, color: lineColor, count: 30, speed: 220, size: 5));
    world.add(FloatingText('+$points', at: center + Vector2(0, puzzle.rows * cell / 2 + 36), color: lineColor, fontSize: 24, rise: 30, life: 1.8));
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragDot = null;
    _dragPaint = null;
    if (!_canPlay) return;
    final at = dotAt(camera.globalToLocal(event.canvasPosition));
    if (at == null) return;
    _dragged = true;
    _dragDot = at;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    var from = _dragDot;
    if (from == null || !_canPlay) return;
    final to = dotAt(camera.globalToLocal(event.canvasEndPosition), reach: 0.35);
    if (to == null || to == from) return;
    // Walk one dot at a time so fast swipes don't skip edges.
    for (var guard = 0; guard < 40 && from != to; guard++) {
      final (r0, c0) = from!;
      final dr = to.$1 - r0, dc = to.$2 - c0;
      final step = dr.abs() >= dc.abs() ? (r0 + dr.sign, c0) : (r0, c0 + dc.sign);
      final e = grid.edgeBetween(from, step);
      if (e == null) break;
      // The first edge decides whether this drag draws or rubs out.
      _dragPaint ??= marks[e] == EdgeMark.line ? EdgeMark.empty : EdgeMark.line;
      setEdge(e, _dragPaint!);
      from = step;
      if (!_canPlay) break;
    }
    _dragDot = from;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragDot = null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    hintAge += dt;
    final r = revealing;
    if (r == null) {
      if (!paused) elapsed += dt;
      return;
    }
    revealing = r + dt;
    if (revealing! < revealTime) return;
    if (puzzleIndex + 1 < puzzles.length) {
      _startPuzzle(puzzleIndex + 1);
    } else {
      addScore(hintsLeft * 30);
      endGame();
    }
  }
}

/// Draws the dots, clues, lines and buttons.
class LoopView extends Component with HasGameReference<LoopLineGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    final p = g.puzzle;
    final cell = g.cell;
    final o = g.origin;
    final grid = Rect.fromLTWH(o.x, o.y, cell * p.cols, cell * p.rows);
    final reveal = g.revealing;

    // Paper card.
    final card = grid.inflate(22);
    canvas.drawRRect(RRect.fromRectAndRadius(card.shift(const Offset(0, 4)), const Radius.circular(16)), Paint()..color = const Color(0x1F000000));
    canvas.drawRRect(RRect.fromRectAndRadius(card, const Radius.circular(16)), Paint()..color = const Color(0xFFFFFFFF));

    // When solved, the inside of the loop fills in a wave.
    if (reveal != null) {
      for (var r = 0; r < p.rows; r++) {
        for (var c = 0; c < p.cols; c++) {
          if (!p.inside(r, c)) continue;
          final t = ((reveal - (r + c) * 0.04) / 0.3).clamp(0.0, 1.0);
          final rect = Rect.fromLTWH(o.x + c * cell, o.y + r * cell, cell, cell);
          canvas.drawRect(rect, Paint()..color = LoopLineGame.lineColor.withValues(alpha: 0.22 * t));
        }
      }
    }

    // Clues.
    for (var i = 0; i < g.clues.length; i++) {
      final n = g.clues[i];
      if (n == null) continue;
      final r = i ~/ p.cols, c = i % p.cols;
      final drawn = g.sidesDrawn(i);
      final color = drawn > n
          ? const Color(0xFFE5404F)
          : drawn == n
          ? const Color(0xFFB4BCCF)
          : LoopLineGame.ink;
      _text(canvas, '$n', Offset(o.x + (c + 0.5) * cell, o.y + (r + 0.5) * cell), cell * 0.5, color);
    }

    // Edges.
    final linePaint = Paint()
      ..color = reveal != null ? const Color(0xFF2456C9) : LoopLineGame.lineColor
      ..strokeWidth = max(4, cell * 0.12)
      ..strokeCap = StrokeCap.round;
    final crossPaint = Paint()
      ..color = const Color(0xFFE08A8A)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var e = 0; e < g.marks.length; e++) {
      final (a, b) = g.grid.ends(e);
      final pa = g.dotPos(a.$1, a.$2).toOffset(), pb = g.dotPos(b.$1, b.$2).toOffset();
      if (e == g.hintEdge && g.hintAge < 1.5) {
        final glow = (1 - g.hintAge / 1.5).clamp(0.0, 1.0);
        canvas.drawLine(
          pa,
          pb,
          Paint()
            ..color = const Color(0xFFFFC94A).withValues(alpha: glow)
            ..strokeWidth = cell * 0.35
            ..strokeCap = StrokeCap.round,
        );
      }
      switch (g.marks[e]) {
        case EdgeMark.line:
          canvas.drawLine(pa, pb, linePaint);
        case EdgeMark.cross:
          final m = (pa + pb) / 2;
          final s = cell * 0.09;
          canvas.drawLine(m.translate(-s, -s), m.translate(s, s), crossPaint);
          canvas.drawLine(m.translate(s, -s), m.translate(-s, s), crossPaint);
        case EdgeMark.empty:
          break;
      }
    }

    // Dots on top.
    final dotPaint = Paint()..color = LoopLineGame.ink;
    for (var r = 0; r <= p.rows; r++) {
      for (var c = 0; c <= p.cols; c++) {
        canvas.drawCircle(g.dotPos(r, c).toOffset(), max(2.5, cell * 0.06), dotPaint);
      }
    }

    _buttons(canvas);
  }

  void _buttons(Canvas canvas) {
    final g = game;
    for (final hint in [true, false]) {
      final rect = g.button(hint);
      final enabled = !hint || g.hintsLeft > 0;
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(14));
      canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x22000000));
      canvas.drawRRect(rr, Paint()..color = hint && enabled ? LoopLineGame.ink : const Color(0xFFFFFFFF));
      final fg = hint && enabled
          ? const Color(0xFFFFFFFF)
          : enabled
          ? LoopLineGame.ink
          : const Color(0xFFB4BCCF);
      _text(canvas, hint ? 'Hint ${g.hintsLeft}' : 'Clear', rect.center, 18, fg);
    }
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
