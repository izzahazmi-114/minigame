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
import 'sudoku_logic.dart';

/// Sudoku: fill every row, column and 3 × 3 box with 1–9. Each solved
/// puzzle leads to a harder one; three wrong numbers end the run.
class SudokuGame extends FlameGame with TapCallbacks, MiniGame<World> {
  SudokuGame({Random? rng}) : sudoku = Sudoku(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 40;
  static final Vector2 origin = Vector2(-cell * 4.5, -50 - cell * 4.5);
  static const double padY = 196;
  static const double padSize = 38;
  static const int maxMistakes = 3;

  final Sudoku sudoku;
  final ValueNotifier<String> status = ValueNotifier('');

  int level = 1;
  int mistakes = 0;
  int? selected;
  double levelTime = 0;

  /// A wrong digit shown briefly in red: (cell, digit, age).
  (int, int, double)? wrong;

  /// Cells that just completed a row, column or box, with their age.
  final Map<int, double> glow = {};
  double? _levelDoneTimer;
  double? _endTimer;
  String banner = '';

  @override
  String get scoreKey => 'sudoku';

  @override
  Color backgroundColor() => const Color(0xFFF3F0FA);

  static Vector2 cellCenter(int i) => origin + Vector2((i % 9 + 0.5) * cell, (i ~/ 9 + 0.5) * cell);
  static Vector2 padCenter(int d) => Vector2((d - 5) * (padSize + 2), padY);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(SudokuView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    level = 1;
    mistakes = 0;
    _endTimer = null;
    _newPuzzle();
  }

  void _newPuzzle() {
    sudoku.generate(clues: Sudoku.cluesFor(level));
    selected = null;
    wrong = null;
    glow.clear();
    levelTime = 0;
    _levelDoneTimer = null;
    banner = '';
    _refresh();
  }

  void _refresh() => status.value = 'Level $level · Mistakes $mistakes/$maxMistakes';

  bool get canPlay => _levelDoneTimer == null && _endTimer == null && !isGameOver.value;

  @override
  void onTapUp(TapUpEvent event) {
    if (!canPlay || paused) return;
    final p = camera.globalToLocal(event.canvasPosition);
    final local = p - origin;
    final c = (local.x / cell).floor(), r = (local.y / cell).floor();
    if (r >= 0 && r < 9 && c >= 0 && c < 9) {
      selected = r * 9 + c;
      sfx(Sfx.tap, volume: 0.5);
      return;
    }
    for (var d = 1; d <= 9; d++) {
      final pc = padCenter(d);
      if ((p.x - pc.x).abs() <= padSize / 2 + 1 && (p.y - pc.y).abs() <= 30) {
        enterDigit(d);
        return;
      }
    }
  }

  /// Puts digit [d] in the selected square, as a tap on the number pad does.
  void enterDigit(int d) {
    final i = selected;
    if (i == null || sudoku.given[i] || sudoku.cells[i] != 0) return;
    if (sudoku.placed(d) >= 9) return;
    if (sudoku.enter(i, d)) {
      addScore(5);
      buzz();
      sfx(Sfx.place, volume: 0.6);
      _checkGroups(i);
      if (sudoku.solved) _levelDone();
    } else {
      mistakes++;
      wrong = (i, d, 0);
      shake(6);
      buzz(heavy: true);
      sfx(Sfx.error);
      _refresh();
      if (mistakes >= maxMistakes) {
        banner = 'Out of mistakes';
        sfx(Sfx.lose);
        status.value = banner;
        _endTimer = 0;
      }
    }
  }

  /// Rewards finishing the row, column or box of cell [i].
  void _checkGroups(int i) {
    final r = i ~/ 9, c = i % 9;
    final groups = [
      [for (var k = 0; k < 9; k++) r * 9 + k],
      [for (var k = 0; k < 9; k++) k * 9 + c],
      [for (var k = 0; k < 9; k++) (r - r % 3 + k ~/ 3) * 9 + (c - c % 3 + k % 3)],
    ];
    for (final group in groups) {
      if (group.every((x) => sudoku.cells[x] != 0)) {
        addScore(15);
        sfx(Sfx.ding, volume: 0.6);
        for (final x in group) {
          glow[x] = 0;
        }
        world.add(FloatingText('+15', at: cellCenter(i) - Vector2(0, 26), color: const Color(0xFF7C5CFF), fontSize: 18));
      }
    }
  }

  void _levelDone() {
    final bonus = 100 * level + max<int>(0, 240 - levelTime.round());
    addScore(bonus);
    sfx(Sfx.success);
    banner = 'Solved! +$bonus';
    world.add(Burst(at: Vector2(0, origin.y + cell * 4.5), color: const Color(0xFF7C5CFF), count: 40, speed: 260, size: 5));
    _levelDoneTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    if (canPlay) levelTime += dt;
    for (final k in glow.keys.toList()) {
      glow[k] = glow[k]! + dt;
      if (glow[k]! > 0.8) glow.remove(k);
    }
    final w = wrong;
    if (w != null) wrong = w.$3 + dt > 0.7 ? null : (w.$1, w.$2, w.$3 + dt);

    final done = _levelDoneTimer;
    if (done != null) {
      _levelDoneTimer = done + dt;
      if (_levelDoneTimer! > 1.6) {
        level++;
        _newPuzzle();
      }
    }
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.4) endGame();
    }
  }
}

class SudokuView extends Component with HasGameReference<SudokuGame> {
  static const _ink = Color(0xFF2D2A4A);
  static const _accent = Color(0xFF7C5CFF);

  @override
  void render(Canvas canvas) {
    final g = game;
    const c = SudokuGame.cell;
    final o = SudokuGame.origin;
    final rect = Rect.fromLTWH(o.x, o.y, c * 9, c * 9);
    final s = g.sudoku;
    final sel = g.selected;
    final selDigit = sel == null ? 0 : s.cells[sel];

    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(6), const Radius.circular(10)), Paint()..color = _ink);
    canvas.drawRect(rect, Paint()..color = const Color(0xFFFFFFFF));

    for (var i = 0; i < 81; i++) {
      final r = Rect.fromCenter(center: SudokuGame.cellCenter(i).toOffset(), width: c, height: c);
      Color? fill;
      if (sel != null) {
        final sr = sel ~/ 9, sc = sel % 9, ir = i ~/ 9, ic = i % 9;
        final related = sr == ir || sc == ic || (sr ~/ 3 == ir ~/ 3 && sc ~/ 3 == ic ~/ 3);
        if (related) fill = const Color(0xFFECE7FF);
        if (selDigit != 0 && s.cells[i] == selDigit) fill = const Color(0xFFD3C8FF);
        if (i == sel) fill = const Color(0xFFB9A8FF);
      }
      final gl = g.glow[i];
      if (gl != null) fill = Color.lerp(const Color(0xFFFFE27A), fill ?? const Color(0xFFFFFFFF), gl / 0.8);
      if (fill != null) canvas.drawRect(r, Paint()..color = fill);
      final v = s.cells[i];
      if (v != 0) {
        drawCenteredText(canvas, '$v', r.center, color: s.given[i] ? _ink : _accent, size: 22, weight: s.given[i] ? FontWeight.w800 : FontWeight.w600);
      }
    }

    final w = g.wrong;
    if (w != null) {
      final r = Rect.fromCenter(center: SudokuGame.cellCenter(w.$1).toOffset(), width: c, height: c);
      canvas.drawRect(r, Paint()..color = Color.fromRGBO(255, 80, 80, 0.35 * (1 - w.$3 / 0.7)));
      drawCenteredText(canvas, '${w.$2}', r.center, color: const Color(0xFFE53935), size: 22);
    }

    final thin = Paint()
      ..color = const Color(0xFFCFC9E6)
      ..strokeWidth = 1;
    final thick = Paint()
      ..color = _ink
      ..strokeWidth = 2.5;
    for (var k = 0; k <= 9; k++) {
      final p = k % 3 == 0 ? thick : thin;
      canvas.drawLine(Offset(o.x + k * c, o.y), Offset(o.x + k * c, rect.bottom), p);
      canvas.drawLine(Offset(o.x, o.y + k * c), Offset(rect.right, o.y + k * c), p);
    }

    // Number pad. Digits that are all placed fade out.
    for (var d = 1; d <= 9; d++) {
      final pc = SudokuGame.padCenter(d).toOffset();
      final full = s.placed(d) >= 9;
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: pc, width: SudokuGame.padSize, height: 56), const Radius.circular(10));
      canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x22000000));
      canvas.drawRRect(r, Paint()..color = full ? const Color(0xFFE4E0F0) : const Color(0xFFFFFFFF));
      drawCenteredText(canvas, '$d', pc.translate(0, -6), color: full ? const Color(0xFFB0AACC) : _accent, size: 24);
      drawCenteredText(canvas, '${9 - s.placed(d)}', pc.translate(0, 16), color: const Color(0xFF9E98BC), size: 10, weight: FontWeight.w600);
    }

    // Level, mistakes and time.
    final top = rect.top - 26;
    drawCenteredText(canvas, 'Level ${g.level}', Offset(rect.left + 40, top), color: _ink, size: 16);
    for (var i = 0; i < SudokuGame.maxMistakes; i++) {
      _heart(canvas, Offset((i - 1) * 24.0, top), full: i < SudokuGame.maxMistakes - g.mistakes);
    }
    final t = g.levelTime.floor();
    drawCenteredText(canvas, '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}', Offset(rect.right - 30, top), color: _ink, size: 16);

    if (sel == null && g.canPlay) {
      drawCenteredText(canvas, 'Tap a square, then a number', Offset(0, rect.bottom + 22), color: const Color(0xFF8C86AA), size: 13, weight: FontWeight.w600);
    }

    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, rect.center);
  }

  /// A life: filled while you still have it, an outline once it's lost.
  void _heart(Canvas canvas, Offset c, {required bool full}) {
    const s = 8.0;
    final path = Path()
      ..moveTo(c.dx, c.dy + s)
      ..cubicTo(c.dx - s * 1.6, c.dy - s * 0.1, c.dx - s * 0.8, c.dy - s * 1.3, c.dx, c.dy - s * 0.45)
      ..cubicTo(c.dx + s * 0.8, c.dy - s * 1.3, c.dx + s * 1.6, c.dy - s * 0.1, c.dx, c.dy + s)
      ..close();
    canvas.drawPath(path, Paint()
      ..color = const Color(0xFFE53935)
      ..style = full ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = 1.8);
  }
}
