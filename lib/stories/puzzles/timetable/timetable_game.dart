import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'timetable_logic.dart';

/// The real timetable on the left, claims on the right. Tap a claim you think
/// is false, then tap what disproves it: a stub below or a timetable row.
class TimetableGame extends StoryPuzzleGame {
  TimetableGame(this.config) : puzzle = TimetablePuzzle(config);

  final TimetableConfig config;
  final TimetablePuzzle puzzle;
  String? _selected;
  String _note = 'Tap a claim, then what disproves it';
  Color _noteColor = const Color(0x99EDE4D3);

  static const double top = -250;
  static const double chipH = 32;
  static const double chipGap = 6;

  double get _chipsTop => 280 - config.proofs.length * (chipH + chipGap) + chipGap;
  double get _areaBottom => _chipsTop - 14;

  Rect rowRect(int i) {
    final n = max(1, config.rows.length);
    final h = min(64.0, (_areaBottom - top + 6) / n);
    return Rect.fromLTWH(-200, top + i * h, 150, h - 6);
  }

  Rect entryRect(int i) {
    final n = max(1, config.entries.length);
    final h = min(64.0, (_areaBottom - top + 6) / n);
    return Rect.fromLTWH(-40, top + i * h, 240, h - 6);
  }

  Rect proofRect(int i) => Rect.fromLTWH(-200, _chipsTop + i * (chipH + chipGap), 400, chipH);

  @override
  void tapAt(Offset p) {
    for (var i = 0; i < config.entries.length; i++) {
      if (entryRect(i).contains(p)) {
        final id = config.entries[i].id;
        if (puzzle.paired.contains(id)) return;
        _selected = _selected == id ? null : id;
        Sound.play(Sfx.click, volume: 0.5);
        return;
      }
    }
    final sel = _selected;
    if (sel == null) return;
    String? proof;
    for (var i = 0; i < config.rows.length; i++) {
      if (rowRect(i).contains(p)) proof = config.rows[i].id;
    }
    for (var i = 0; i < config.proofs.length; i++) {
      if (proofRect(i).contains(p)) proof = config.proofs[i].id;
    }
    if (proof == null) return;
    switch (puzzle.pair(sel, proof)) {
      case PairResult.paired:
        Sound.play(Sfx.click, volume: 0.6);
        _selected = null;
        _note = 'Disproved';
        _noteColor = pGood;
        if (puzzle.solved) {
          Sound.play(Sfx.success);
          solved.value = true;
        }
      case PairResult.fitsTimetable:
        Sound.play(Sfx.error, volume: 0.35);
        _selected = null;
        _note = 'That one fits the timetable.';
        _noteColor = pEmber;
      case PairResult.wrongProof:
        Sound.play(Sfx.error, volume: 0.35);
        _note = "That doesn't disprove it.";
        _noteColor = pEmber;
      case PairResult.alreadyPaired:
        break;
    }
  }

  @override
  void paint(Canvas canvas) {
    drawTextIn(canvas, _note, const Rect.fromLTWH(-200, -292, 400, 34), size: 14, color: _noteColor, weight: FontWeight.w800, maxLines: 2);
    for (var i = 0; i < config.rows.length; i++) {
      final r = rowRect(i);
      final row = config.rows[i];
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = const Color(0xFF1C1E26));
      canvas.drawRect(Rect.fromLTWH(r.left, r.top, 4, r.height), Paint()..color = pBrass);
      if (r.height >= 44) {
        drawTextIn(canvas, row.time, Rect.fromLTWH(r.left + 10, r.top + 3, r.width - 14, 18), size: 13, color: pBrass, weight: FontWeight.w800, align: TextAlign.left);
        drawTextIn(canvas, row.label, Rect.fromLTWH(r.left + 10, r.top + 22, r.width - 14, max(12, r.height - 26)), size: 12, align: TextAlign.left, maxLines: 2);
      } else {
        // A long timetable: one line each for the time and the stop.
        drawTextIn(canvas, row.time, Rect.fromLTWH(r.left + 10, r.top + 2, r.width - 14, 14), size: 12, color: pBrass, weight: FontWeight.w800, align: TextAlign.left, maxLines: 1);
        drawTextIn(canvas, row.label, Rect.fromLTWH(r.left + 10, r.top + 16, r.width - 14, r.height - 17), size: 11, align: TextAlign.left, maxLines: 1);
      }
    }
    for (var i = 0; i < config.entries.length; i++) {
      final r = entryRect(i);
      final e = config.entries[i];
      final done = puzzle.paired.contains(e.id);
      final sel = _selected == e.id;
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = done ? const Color(0x55E53935) : const Color(0xFF241A1D));
      if (sel) canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = pBrass..style = PaintingStyle.stroke..strokeWidth = 2);
      drawTextIn(canvas, e.text, Rect.fromLTWH(r.left + 10, r.top + 4, r.width - (done ? 44 : 20), r.height - 8), size: 14, align: TextAlign.left, color: done ? const Color(0x99EDE4D3) : pBone, maxLines: 3);
      if (done) drawTextIn(canvas, '✗', Rect.fromLTWH(r.right - 32, r.top + (r.height - 24) / 2, 24, 24), size: 18, color: pEmber);
    }
    for (var i = 0; i < config.proofs.length; i++) {
      final r = proofRect(i);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(16)), Paint()..color = _selected != null ? const Color(0xFF3A2E1C) : const Color(0xFF1C1E26));
      drawTextIn(canvas, config.proofs[i].label, Rect.fromLTWH(r.left + 12, r.top + 4, r.width - 24, r.height - 8), size: 13, maxLines: 1);
    }
  }
}
