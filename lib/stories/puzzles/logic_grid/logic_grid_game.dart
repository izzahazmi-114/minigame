import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'logic_grid_logic.dart';

/// A who-was-where grid. Tap a square: once for ✗, twice for ✓.
class LogicGridGame extends StoryPuzzleGame {
  LogicGridGame(this.config) : grid = LogicGrid(config);

  final LogicGridConfig config;
  final LogicGrid grid;

  static const double labelW = 104;
  static const double rowH = 40;

  /// Set while painting: the grid starts below however long the clues are
  /// (leaving room for the slanted place names), but never so low that it
  /// runs off the bottom.
  double gridTop = 0;

  double get cellW => min(60.0, (392 - labelW) / config.places.length);
  double get gridLeft => -196 + labelW;

  Rect cell(int person, int place) => Rect.fromLTWH(gridLeft + place * cellW, gridTop + person * rowH, cellW, rowH);

  @override
  void tapAt(Offset p) {
    for (var r = 0; r < config.people.length; r++) {
      for (var c = 0; c < config.places.length; c++) {
        if (cell(r, c).contains(p)) {
          grid.cycle(config.people[r], config.places[c]);
          Sound.play(Sfx.click, volume: 0.4);
          if (grid.solved) {
            Sound.play(Sfx.success);
            solved.value = true;
          }
          return;
        }
      }
    }
  }

  @override
  void paint(Canvas canvas) {
    var y = -294.0;
    for (final clue in config.clues) {
      y += drawTextIn(canvas, '• $clue', Rect.fromLTWH(-196, y, 392, 60), size: 12.5, align: TextAlign.left, color: const Color(0xFFD8CBB4)) + 3;
    }
    final lowest = 300 - 40 - config.people.length * rowH;
    gridTop = min(lowest, y + 78);

    // Place names, slanted above their columns.
    for (var c = 0; c < config.places.length; c++) {
      final x = gridLeft + c * cellW + cellW / 2;
      canvas.save();
      canvas.translate(x, gridTop - 6);
      canvas.rotate(-pi / 4);
      drawTextIn(canvas, config.places[c], const Rect.fromLTWH(0, -9, 120, 20), size: 12, align: TextAlign.left, weight: FontWeight.w800);
      canvas.restore();
    }
    for (var r = 0; r < config.people.length; r++) {
      final id = config.people[r];
      final row = cell(r, 0);
      drawTextIn(canvas, config.labels[id] ?? id, Rect.fromLTWH(-196, row.center.dy - 9, labelW - 8, 20), size: 13, align: TextAlign.right, weight: FontWeight.w800);
      for (var c = 0; c < config.places.length; c++) {
        final rect = cell(r, c).deflate(2);
        final m = grid.at(id, config.places[c]);
        canvas.drawRect(rect, Paint()..color = m == CellMark.yes ? const Color(0x447BC47F) : pPanel);
        canvas.drawRect(rect, Paint()
          ..color = const Color(0x44FFFFFF)
          ..style = PaintingStyle.stroke);
        if (m != CellMark.empty) {
          drawTextIn(canvas, m == CellMark.yes ? '✓' : '✗', Rect.fromLTWH(rect.left, rect.center.dy - 12, rect.width, 24), size: 20, color: m == CellMark.yes ? pGood : pEmber, weight: FontWeight.w900);
        }
      }
    }
    final bottom = gridTop + config.people.length * rowH + 14;
    final msg = grid.complete && !grid.solved ? "Something doesn't add up. Check the clues again." : 'Tap once for ✗, twice for ✓.';
    drawTextIn(canvas, msg, Rect.fromLTWH(-196, bottom, 392, 40), size: 13, color: grid.complete && !grid.solved ? pEmber : const Color(0x99EDE4D3));
  }
}
