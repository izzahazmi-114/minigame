import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'log_reader_logic.dart';

const Map<String, Color> _sourceColors = {
  'Lift': Color(0xFF64B5F6),
  'Door': Color(0xFF81C784),
  'Smart-home': Color(0xFFFFB74D),
  'Camera': Color(0xFFE57373),
};

/// The building's logs in one list. Drag to scroll, tap a line to flag it.
class LogReaderGame extends StoryPuzzleGame {
  LogReaderGame(this.config) : reader = LogReader(config);

  final LogReaderConfig config;
  final LogReader reader;
  double scroll = 0;
  double? _dragFrom;
  int? _checksOut;
  double _noteTime = 0;

  static const double top = -250;
  static const double minRowH = 46;
  static const double rowTextWidth = 400 - 140;
  static const double bottom = 270;

  /// Slot height per entry (row plus a 4 px gap), grown to fit the entry text.
  late final List<double> rowHeights = [
    for (final e in config.entries) max(minRowH, measureTextHeight(e.text, rowTextWidth, size: 13) + 20),
  ];
  late final List<double> _offsets = () {
    var y = 0.0;
    return [for (final h in rowHeights) (y += h) - h];
  }();

  double get _maxScroll => max(0, rowHeights.fold<double>(0, (a, b) => a + b) - (bottom - top));

  /// Where a row's entry text is drawn.
  @visibleForTesting
  Rect textRect(int i) {
    final r = rowRect(i);
    return Rect.fromLTWH(r.left + 104, r.top + 6, rowTextWidth, r.height - 8);
  }

  /// Where the "checks out" note is drawn: in the time/source column, which
  /// it replaces while showing, so it never touches the entry text.
  @visibleForTesting
  Rect noteRect(int i) {
    final r = rowRect(i);
    return Rect.fromLTWH(r.left + 12, r.top + 4, 88, 34);
  }

  @visibleForTesting
  bool get noteShowing => _checksOut != null && _noteTime > 0;

  Rect rowRect(int i) => Rect.fromLTWH(-200, top + _offsets[i] - scroll, 400, rowHeights[i] - 4);

  @override
  void tapAt(Offset p) {
    if (p.dy < top || p.dy > bottom) return;
    for (var i = 0; i < config.entries.length; i++) {
      if (!rowRect(i).contains(p)) continue;
      switch (reader.flag(i)) {
        case FlagResult.flagged:
          Sound.play(Sfx.click, volume: 0.6);
          if (reader.solved) {
            Sound.play(Sfx.success);
            solved.value = true;
          }
        case FlagResult.checksOut:
          Sound.play(Sfx.error, volume: 0.35);
          _checksOut = i;
          _noteTime = 1.4;
        case FlagResult.already:
          break;
      }
      return;
    }
  }

  @override
  void dragStart(Offset p) => _dragFrom = p.dy;

  @override
  void dragMove(Offset p) {
    final from = _dragFrom;
    if (from == null) return;
    scroll = (scroll - (p.dy - from)).clamp(0, _maxScroll).toDouble();
    _dragFrom = p.dy;
  }

  @override
  void dragEnd() => _dragFrom = null;

  @override
  void update(double dt) {
    super.update(dt);
    if (_noteTime > 0) _noteTime = max(0, _noteTime - dt);
  }

  @override
  void paint(Canvas canvas) {
    drawTextIn(canvas, 'Flagged ${reader.flagged} of ${reader.needed}', const Rect.fromLTWH(-200, -292, 400, 20), size: 15, color: pBrass, weight: FontWeight.w800);
    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(-210, top, 210, bottom));
    for (var i = 0; i < config.entries.length; i++) {
      final r = rowRect(i);
      if (r.bottom < top || r.top > bottom) continue;
      final e = config.entries[i];
      final flagged = reader.flaggedRows.contains(i);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = flagged ? const Color(0x55E53935) : const Color(0xFF1C1E26));
      canvas.drawRect(Rect.fromLTWH(r.left, r.top, 5, r.height), Paint()..color = _sourceColors[e.source] ?? pBone);
      final noting = _checksOut == i && _noteTime > 0;
      if (noting) {
        drawTextIn(canvas, 'That one checks out', noteRect(i), size: 11, color: pGood, align: TextAlign.left, maxLines: 2);
      } else {
        drawTextIn(canvas, e.time, Rect.fromLTWH(r.left + 12, r.top + 4, 80, 18), size: 13, color: const Color(0xFFB0B4C0), align: TextAlign.left, weight: FontWeight.w700);
        drawTextIn(canvas, e.source, Rect.fromLTWH(r.left + 12, r.top + 22, 90, 16), size: 11, color: _sourceColors[e.source] ?? pBone, align: TextAlign.left);
      }
      drawTextIn(canvas, e.text, textRect(i), size: 13, align: TextAlign.left);
      if (flagged) drawTextIn(canvas, '⚑', Rect.fromLTWH(r.right - 30, r.top + 10, 24, 22), size: 18, color: pEmber);
    }
    canvas.restore();
    if (_maxScroll > 0) drawTextIn(canvas, 'Drag to scroll', const Rect.fromLTWH(-200, 276, 400, 18), size: 12, color: const Color(0x99EDE4D3));
  }
}
