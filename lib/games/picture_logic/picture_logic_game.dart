import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'nonogram_logic.dart';

/// Picture Logic: use the number clues to fill in the hidden picture.
class PictureLogicGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  static final Vector2 viewSize = Vector2(420, 760);
  static const int maxLives = 3;
  static const double revealTime = 2.0;
  static const double modeY = 300;

  final ValueNotifier<String> status = ValueNotifier('');

  int puzzleIndex = 0;
  late Nonogram board;
  int lives = maxLives;
  bool markMode = false;

  /// Pictures finished this run.
  int solvedCount = 0;

  /// Time since the current picture was finished, or null.
  double? revealing;

  // Drag painting.
  (int, int)? _dragStart;
  bool? _dragAxisRow;
  bool _dragCrossOn = true;
  bool _dragged = false;
  final Set<(int, int)> _dragTouched = {};

  @override
  String get scoreKey => 'picture_logic';

  @override
  Color backgroundColor() => const Color(0xFFF4F1EA);

  PicturePuzzle get puzzle => board.puzzle;

  /// Space for the clues, in world units.
  double get leftClueWidth => 8 + 15.0 * List.generate(puzzle.rows, puzzle.rowClue).map((c) => c.length).reduce(max);
  double get topClueHeight => 8 + 17.0 * List.generate(puzzle.cols, puzzle.colClue).map((c) => c.length).reduce(max);

  double get cell => min(46, min((396 - leftClueWidth) / puzzle.cols, (430 - topClueHeight) / puzzle.rows));

  /// Top-left corner of the grid itself (clues sit left of and above it).
  Vector2 get gridOrigin {
    final totalW = leftClueWidth + cell * puzzle.cols;
    final totalH = topClueHeight + cell * puzzle.rows;
    return Vector2(-totalW / 2 + leftClueWidth, -30 - totalH / 2 + topClueHeight);
  }

  Rect modeButton(bool mark) => Rect.fromCenter(center: Offset(mark ? 55 : -55, modeY), width: 104, height: 50);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(PictureView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    lives = maxLives;
    solvedCount = 0;
    _startPuzzle(0);
  }

  void _startPuzzle(int i) {
    puzzleIndex = i;
    board = Nonogram(puzzles[i]);
    revealing = null;
    markMode = false;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Picture ${puzzleIndex + 1}/${puzzles.length} · ${puzzle.cols}×${puzzle.rows}';
  }

  (int, int)? cellAt(Vector2 world) {
    final local = world - gridOrigin;
    final r = (local.y / cell).floor(), c = (local.x / cell).floor();
    if (r < 0 || c < 0 || r >= puzzle.rows || c >= puzzle.cols) return null;
    return (r, c);
  }

  bool get _canPlay => !isGameOver.value && !paused && revealing == null;

  @override
  void onTapDown(TapDownEvent event) => _dragged = false;

  @override
  void onTapUp(TapUpEvent event) {
    if (!_canPlay || _dragged) return;
    final p = camera.globalToLocal(event.canvasPosition);
    for (final mark in [false, true]) {
      if (modeButton(mark).contains(p.toOffset())) {
        markMode = mark;
        buzz();
        sfx(Sfx.select);
        return;
      }
    }
    final at = cellAt(p);
    if (at != null) tapCell(at.$1, at.$2);
  }

  /// Does what a tap on square ([r], [c]) does in the current mode.
  void tapCell(int r, int c) {
    if (!_canPlay) return;
    _dragCrossOn = board.marks[r][c] != CellMark.crossed;
    _apply((r, c));
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragStart = null;
    if (!_canPlay) return;
    final at = cellAt(camera.globalToLocal(event.canvasPosition));
    if (at == null) return;
    _dragged = true;
    _dragStart = at;
    _dragAxisRow = null;
    _dragTouched.clear();
    _dragCrossOn = board.marks[at.$1][at.$2] != CellMark.crossed;
    _apply(at);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final start = _dragStart;
    if (start == null || !_canPlay) return;
    var at = cellAt(camera.globalToLocal(event.canvasEndPosition));
    if (at == null) return;
    // Lock to the row or column the drag first moves along.
    _dragAxisRow ??= at.$1 == start.$1 && at.$2 != start.$2 ? true : (at.$2 == start.$2 && at.$1 != start.$1 ? false : null);
    if (_dragAxisRow == true) at = (start.$1, at.$2);
    if (_dragAxisRow == false) at = (at.$1, start.$2);
    if (_dragAxisRow == null) return;
    // Fill every square between the start and here, so fast drags don't skip.
    final (r0, c0) = start;
    final (r1, c1) = at;
    final steps = max((r1 - r0).abs(), (c1 - c0).abs());
    for (var k = 0; k <= steps; k++) {
      final r = r0 + (steps == 0 ? 0 : ((r1 - r0) * k / steps).round());
      final c = c0 + (steps == 0 ? 0 : ((c1 - c0) * k / steps).round());
      _apply((r, c));
      if (!_canPlay) return;
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragStart = null;
  }

  void _apply((int, int) at) {
    if (!_dragTouched.add(at) && _dragStart != null) return;
    final (r, c) = at;
    if (markMode) {
      board.setCross(r, c, _dragCrossOn);
      sfx(Sfx.tick, volume: 0.5);
      return;
    }
    final result = board.fill(r, c);
    if (result == FillResult.filled) {
      sfx(Sfx.place, volume: 0.5);
      if (board.rowDone(r) || board.colDone(c)) {
        buzz();
        sfx(Sfx.ding, volume: 0.6);
      }
      if (board.solved) _finishPuzzle();
    } else if (result == FillResult.mistake) {
      lives--;
      shake(6);
      buzz(heavy: true);
      sfx(Sfx.error);
      final p = gridOrigin + Vector2(c * cell + cell / 2, r * cell + cell / 2);
      world.add(FloatingText('✕', at: p, color: const Color(0xFFE5404F), fontSize: 26, rise: 30, life: 0.6));
      _dragStart = null;
      if (lives <= 0) endGame();
    }
  }

  void _finishPuzzle() {
    solvedCount++;
    final clean = board.mistakes == 0;
    final points = puzzle.rows * puzzle.cols + (clean ? 25 : 0);
    addScore(points);
    buzz(heavy: true);
    sfx(Sfx.success);
    revealing = 0;
    _dragStart = null;
    final center = gridOrigin + Vector2(puzzle.cols * cell / 2, puzzle.rows * cell / 2);
    world.add(Burst(at: center, color: Color(puzzle.color), count: 30, speed: 220, size: 5));
    world.add(FloatingText(clean ? '+$points  No mistakes!' : '+$points', at: center + Vector2(0, puzzle.rows * cell / 2 + 40), color: Color(puzzle.color), fontSize: 22, rise: 30, life: 1.8));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    final r = revealing;
    if (r == null) return;
    revealing = r + dt;
    if (revealing! < revealTime) return;
    if (puzzleIndex + 1 < puzzles.length) {
      _startPuzzle(puzzleIndex + 1);
    } else {
      // Every picture done: a bonus for each life left, then the end.
      addScore(lives * 50);
      endGame();
    }
  }
}

/// Draws the clues, the grid and the reveal.
class PictureView extends Component with HasGameReference<PictureLogicGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final b = g.board;
    final p = g.puzzle;
    final cell = g.cell;
    final o = g.gridOrigin;
    final grid = Rect.fromLTWH(o.x, o.y, cell * p.cols, cell * p.rows);
    final reveal = g.revealing;
    final pictureColor = Color(p.color);

    // Paper card behind everything.
    final card = Rect.fromLTRB(o.x - g.leftClueWidth - 8, o.y - g.topClueHeight - 8, grid.right + 10, grid.bottom + 10);
    canvas.drawRRect(RRect.fromRectAndRadius(card.shift(const Offset(0, 4)), const Radius.circular(14)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(RRect.fromRectAndRadius(card, const Radius.circular(14)), Paint()..color = const Color(0xFFFFFFFF));

    // Clue backgrounds: shaded bands help keep your place.
    for (var r = 0; r < p.rows; r++) {
      if (r.isOdd) {
        canvas.drawRect(Rect.fromLTWH(o.x - g.leftClueWidth, o.y + r * cell, g.leftClueWidth, cell), Paint()..color = const Color(0xFFF3F0F8));
      }
      _rowClue(canvas, r, p.rowClue(r), b.rowDone(r));
    }
    for (var c = 0; c < p.cols; c++) {
      if (c.isOdd) {
        canvas.drawRect(Rect.fromLTWH(o.x + c * cell, o.y - g.topClueHeight, cell, g.topClueHeight), Paint()..color = const Color(0xFFF3F0F8));
      }
      _colClue(canvas, c, p.colClue(c), b.colDone(c));
    }

    // Squares.
    for (var r = 0; r < p.rows; r++) {
      for (var c = 0; c < p.cols; c++) {
        final rect = Rect.fromLTWH(o.x + c * cell, o.y + r * cell, cell, cell);
        final mark = b.marks[r][c];
        if (reveal != null) {
          // The finished picture appears in a diagonal wave.
          if (p.filledAt(r, c)) {
            final t = ((reveal - (r + c) * 0.04) / 0.3).clamp(0.0, 1.0);
            final color = Color.lerp(const Color(0xFF3A3A50), pictureColor, t)!;
            canvas.drawRect(rect.deflate(0.5), Paint()..color = color);
          }
          continue;
        }
        if (mark == CellMark.filled) {
          canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(1.5), Radius.circular(cell * 0.12)), Paint()..color = const Color(0xFF3A3A50));
        } else if (mark == CellMark.crossed) {
          final wrong = b.wrong.contains((r, c));
          final x = Paint()
            ..color = wrong ? const Color(0xFFE5404F) : const Color(0xFF9A9AB0)
            ..strokeWidth = wrong ? 3 : 2
            ..strokeCap = StrokeCap.round;
          final d = rect.deflate(cell * 0.28);
          canvas.drawLine(d.topLeft, d.bottomRight, x);
          canvas.drawLine(d.topRight, d.bottomLeft, x);
        }
      }
    }

    // Grid lines, with a heavier line every 5 squares.
    if (reveal == null) {
      final thin = Paint()
        ..color = const Color(0xFFD6D3E0)
        ..strokeWidth = 1;
      final thick = Paint()
        ..color = const Color(0xFF8E8AA6)
        ..strokeWidth = 2;
      for (var r = 0; r <= p.rows; r++) {
        canvas.drawLine(Offset(grid.left, o.y + r * cell), Offset(grid.right, o.y + r * cell), r % 5 == 0 || r == p.rows ? thick : thin);
      }
      for (var c = 0; c <= p.cols; c++) {
        canvas.drawLine(Offset(o.x + c * cell, grid.top), Offset(o.x + c * cell, grid.bottom), c % 5 == 0 || c == p.cols ? thick : thin);
      }
    } else {
      final pop = Curves.easeOutBack.transform(((reveal - 0.6) / 0.4).clamp(0.0, 1.0));
      if (pop > 0) {
        canvas.save();
        canvas.translate(grid.center.dx, grid.bottom + 28);
        canvas.scale(pop);
        _text(canvas, p.name, Offset.zero, 26, pictureColor);
        canvas.restore();
      }
    }

    _drawControls(canvas);
  }

  void _rowClue(Canvas canvas, int r, List<int> clue, bool done) {
    final g = game;
    final y = g.gridOrigin.y + r * g.cell + g.cell / 2;
    var x = g.gridOrigin.x - 10;
    for (final n in clue.reversed) {
      final tp = _painter('$n', done);
      tp.paint(canvas, Offset(x - tp.width, y - tp.height / 2));
      x -= 15;
    }
  }

  void _colClue(Canvas canvas, int c, List<int> clue, bool done) {
    final g = game;
    final x = g.gridOrigin.x + c * g.cell + g.cell / 2;
    var y = g.gridOrigin.y - 8;
    for (final n in clue.reversed) {
      final tp = _painter('$n', done);
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height));
      y -= 17;
    }
  }

  TextPainter _painter(String text, bool done) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: done ? const Color(0xFFBDBACB) : const Color(0xFF3A3A50),
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  void _drawControls(Canvas canvas) {
    final g = game;
    for (final mark in [false, true]) {
      final rect = g.modeButton(mark);
      final active = g.markMode == mark;
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(14));
      canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x22000000));
      canvas.drawRRect(rr, Paint()..color = active ? const Color(0xFF3A3A50) : const Color(0xFFFFFFFF));
      final fg = active ? const Color(0xFFFFFFFF) : const Color(0xFF3A3A50);
      final icon = rect.centerLeft.translate(26, 0);
      if (mark) {
        final x = Paint()
          ..color = fg
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(icon.translate(-7, -7), icon.translate(7, 7), x);
        canvas.drawLine(icon.translate(7, -7), icon.translate(-7, 7), x);
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: icon, width: 16, height: 16), const Radius.circular(3)), Paint()..color = fg);
      }
      _text(canvas, mark ? 'Mark' : 'Fill', rect.center.translate(12, 0), 17, fg);
    }
    // Lives as hearts.
    for (var i = 0; i < PictureLogicGame.maxLives; i++) {
      final c = Offset((i - 1) * 30.0, PictureLogicGame.modeY + 52);
      final alive = i < g.lives;
      final beat = alive && g.lives == 1 ? 1 + sin(_time * 8).abs() * 0.12 : 1.0;
      _heart(canvas, c, 10 * beat, alive ? const Color(0xFFE5404F) : const Color(0xFFD6D3E0));
    }
  }

  void _heart(Canvas canvas, Offset c, double s, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy + s)
      ..cubicTo(c.dx - s * 1.6, c.dy - s * 0.2, c.dx - s * 0.7, c.dy - s * 1.3, c.dx, c.dy - s * 0.45)
      ..cubicTo(c.dx + s * 0.7, c.dy - s * 1.3, c.dx + s * 1.6, c.dy - s * 0.2, c.dx, c.dy + s);
    canvas.drawPath(path, Paint()..color = color);
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
