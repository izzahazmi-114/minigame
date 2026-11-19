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
import 'word_search_logic.dart';

/// Word Search: find the hidden words before time runs out. Themes switch
/// between English and Malay.
class WordSearchGame extends FlameGame with TapCallbacks, DragCallbacks, MiniGame<World> {
  WordSearchGame({Random? rng}) : puzzle = WordSearch(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 36;
  static final Vector2 origin = Vector2(-cell * 5, -240);

  static const List<Color> marks = [
    Color(0xFFFF8A80), Color(0xFF80D8FF), Color(0xFFB9F6CA), Color(0xFFFFE57F), Color(0xFFEA80FC), //
    Color(0xFFFFAB91), Color(0xFF84FFFF), Color(0xFFCCFF90), Color(0xFFB388FF),
  ];

  final WordSearch puzzle;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 1;
  int wordsFound = 0;
  double timeLeft = 0;

  /// The line being chosen: where it started and the cells it covers.
  int? selStart;
  List<int> selection = [];

  /// Found words, in the order found, for colouring.
  final List<PlacedWord> foundOrder = [];
  double? _levelDoneTimer;
  double? _endTimer;
  String banner = '';
  double _lastSecond = 0;

  @override
  String get scoreKey => 'word_search';

  @override
  Color backgroundColor() => const Color(0xFFFFF8EC);

  static Vector2 cellCenter(int i) => origin + Vector2((i % 10 + 0.5) * cell, (i ~/ 10 + 0.5) * cell);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(WordSearchView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    wordsFound = 0;
    _endTimer = null;
    _newPuzzle();
  }

  void _newPuzzle() {
    puzzle.generate(level);
    timeLeft = WordSearch.timeFor(level).toDouble();
    foundOrder.clear();
    selStart = null;
    selection = [];
    _levelDoneTimer = null;
    banner = '';
    _updateStatus();
  }

  void _updateStatus() => status.value = 'Level $level · ${puzzle.theme.name} · ${puzzle.found.length}/${puzzle.words.length}';

  bool get canPlay => _levelDoneTimer == null && _endTimer == null && !isGameOver.value;

  int? cellAt(Vector2 world) {
    final p = world - origin;
    final c = (p.x / cell).floor(), r = (p.y / cell).floor();
    if (c < 0 || c >= 10 || r < 0 || r >= 10) return null;
    return r * 10 + c;
  }

  /// The straight line from [selStart] toward [to], snapped to one of the
  /// eight directions.
  List<int> _snap(int start, Vector2 to) {
    final s = cellCenter(start);
    final d = to - s;
    if (d.length < cell * 0.4) return [start];
    final angle = (atan2(d.y, d.x) / (pi / 4)).round() * (pi / 4);
    final dx = cos(angle).round(), dy = sin(angle).round();
    final steps = (d.length / cell / (dx != 0 && dy != 0 ? sqrt2 : 1)).round();
    var x = start % 10, y = start ~/ 10;
    final out = [start];
    for (var k = 0; k < steps; k++) {
      x += dx;
      y += dy;
      if (x < 0 || x >= 10 || y < 0 || y >= 10) break;
      out.add(y * 10 + x);
    }
    return out;
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (!canPlay || paused) return;
    final c = cellAt(camera.globalToLocal(event.canvasPosition));
    selStart = c;
    selection = c == null ? [] : [c];
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final s = selStart;
    if (s == null || !canPlay) return;
    selection = _snap(s, camera.globalToLocal(event.canvasEndPosition));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (selection.length > 1) _check(selection);
    if (selection.length > 1) {
      selStart = null;
      selection = [];
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (!canPlay || paused) return;
    final c = cellAt(camera.globalToLocal(event.canvasPosition));
    if (c == null) return;
    final s = selStart;
    // Tap the first letter, then the last.
    if (s == null || s == c) {
      selStart = s == c ? null : c;
      selection = s == c ? [] : [c];
      return;
    }
    final line = puzzle.line(s, c);
    if (line == null) {
      selStart = c;
      selection = [c];
      return;
    }
    _check(line);
    selStart = null;
    selection = [];
  }

  void _check(List<int> cells) {
    final w = puzzle.select(cells);
    if (w == null) {
      if (cells.length > 2) {
        buzz();
        sfx(Sfx.error, volume: 0.4);
      }
      return;
    }
    foundOrder.add(w);
    wordsFound++;
    final pts = 10 * w.word.length;
    addScore(pts);
    buzz();
    sfx(Sfx.ding);
    final mid = (cellCenter(w.cells.first) + cellCenter(w.cells.last)) / 2;
    world.add(FloatingText('${w.word} +$pts', at: mid - Vector2(0, 20), color: const Color(0xFF5D4037), fontSize: 20));
    world.add(Burst(at: mid, color: marks[(foundOrder.length - 1) % marks.length], count: 14, speed: 140));
    _updateStatus();
    if (puzzle.complete) {
      final bonus = 50 * level + timeLeft.floor() * 2;
      addScore(bonus);
      sfx(Sfx.success);
      banner = 'All found! +$bonus';
      _levelDoneTimer = 0;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;

    final done = _levelDoneTimer;
    if (done != null) {
      _levelDoneTimer = done + dt;
      if (_levelDoneTimer! > 1.6) {
        level++;
        _newPuzzle();
      }
      return;
    }
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.6) endGame();
      return;
    }

    timeLeft -= dt;
    if (timeLeft <= 10 && timeLeft.ceil() != _lastSecond.ceil()) {
      buzz();
      sfx(Sfx.tick);
    }
    _lastSecond = timeLeft;
    if (timeLeft <= 0) {
      timeLeft = 0;
      banner = 'Time’s up!';
      sfx(Sfx.gameover);
      status.value = banner;
      _endTimer = 0;
      shake(8);
    }
  }
}

class WordSearchView extends Component with HasGameReference<WordSearchGame> {
  static const _ink = Color(0xFF4E342E);

  @override
  void render(Canvas canvas) {
    final g = game;
    final p = g.puzzle;
    const c = WordSearchGame.cell;
    final o = WordSearchGame.origin;
    final grid = Rect.fromLTWH(o.x, o.y, c * 10, c * 10);

    canvas.drawRRect(RRect.fromRectAndRadius(grid.inflate(12), const Radius.circular(16)), Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(RRect.fromRectAndRadius(grid.inflate(12), const Radius.circular(16)), Paint()
      ..color = const Color(0xFFE6D5B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    // Found words as coloured capsules under the letters.
    for (var k = 0; k < g.foundOrder.length; k++) {
      _capsule(canvas, g.foundOrder[k].cells, WordSearchGame.marks[k % WordSearchGame.marks.length].withValues(alpha: 0.75));
    }
    if (g.selection.isNotEmpty) _capsule(canvas, g.selection, const Color(0x669575CD));

    for (var i = 0; i < 100; i++) {
      final inSel = g.selection.contains(i);
      drawCenteredText(canvas, p.letters[i], WordSearchGame.cellCenter(i).toOffset(), color: inSel ? const Color(0xFF311B92) : _ink, size: 19, weight: FontWeight.w800);
    }

    // Timer bar.
    final total = WordSearch.timeFor(g.level).toDouble();
    final frac = (g.timeLeft / total).clamp(0.0, 1.0);
    final bar = Rect.fromLTWH(grid.left - 8, grid.top - 40, grid.width + 16, 10);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0xFFEFE3CF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height), const Radius.circular(5)),
      Paint()..color = g.timeLeft < 15 ? const Color(0xFFE53935) : const Color(0xFF66BB6A),
    );
    final secs = g.timeLeft.ceil();
    drawCenteredText(canvas, '${p.theme.name}   ${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}', Offset(0, bar.top - 16), color: _ink, size: 16);

    // Word list, three columns.
    final words = [...p.words]..sort((a, b) => a.word.compareTo(b.word));
    for (var k = 0; k < words.length; k++) {
      final col = k % 3, row = k ~/ 3;
      final at = Offset((col - 1) * 128.0, grid.bottom + 40 + row * 32.0);
      final done = p.found.contains(words[k].word);
      drawCenteredText(canvas, words[k].word, at, color: done ? const Color(0xFFBCAAA4) : _ink, size: 16, weight: FontWeight.w700);
      if (done) {
        final w = words[k].word.length * 6.0;
        canvas.drawLine(at.translate(-w, 0), at.translate(w, 0), Paint()
          ..color = const Color(0xFF8D6E63)
          ..strokeWidth = 2);
      }
    }

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, grid.center, fill: const Color(0xEE4E342E));
  }

  void _capsule(Canvas canvas, List<int> cells, Color color) {
    final a = WordSearchGame.cellCenter(cells.first).toOffset(), b = WordSearchGame.cellCenter(cells.last).toOffset();
    canvas.drawLine(a, b, Paint()
      ..color = color
      ..strokeWidth = WordSearchGame.cell * 0.8
      ..strokeCap = StrokeCap.round);
  }
}
