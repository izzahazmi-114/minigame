import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../../engine/case_data.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'present_logic.dart';

/// Catch the lies: tap a statement, then the evidence that breaks it.
class PresentGame extends StoryPuzzleGame {
  PresentGame(this.config, {required this.evidence, this.names = const {}}) : presenter = Presenter(config);

  final PresentConfig config;

  /// The evidence the player has found.
  final List<Evidence> evidence;

  /// Speaker id → display name.
  final Map<String, String> names;
  final Presenter presenter;
  int? selected;
  int page = 0;
  String? _note;
  bool _noteBad = false;

  static const int perPage = 10;
  int get pages => max(1, (evidence.length / perPage).ceil());

  double get _stmtH => min(76.0, 300 / config.statements.length);
  Rect stmtRect(int i) => Rect.fromLTWH(-196, -292 + i * _stmtH, 392, _stmtH - 8);
  Rect chipRect(int k) => Rect.fromLTWH(k.isEven ? -196 : 2, 52 + (k ~/ 2) * 44, 194, 38);
  static const Rect moreRect = Rect.fromLTWH(-60, 276, 120, 22);

  @override
  void tapAt(Offset p) {
    for (var i = 0; i < config.statements.length; i++) {
      if (stmtRect(i).contains(p)) {
        selected = presenter.caughtStatements.contains(i) ? null : i;
        _note = selected == null ? null : 'Now pick the evidence that proves it false.';
        _noteBad = false;
        Sound.play(Sfx.select, volume: 0.5);
        return;
      }
    }
    if (pages > 1 && moreRect.inflate(6).contains(p)) {
      page = (page + 1) % pages;
      Sound.play(Sfx.paper, volume: 0.4);
      return;
    }
    final shown = evidence.skip(page * perPage).take(perPage).toList();
    for (var k = 0; k < shown.length; k++) {
      if (!chipRect(k).contains(p)) continue;
      final s = selected;
      if (s == null) {
        _note = 'First tap the statement you want to challenge.';
        _noteBad = true;
        return;
      }
      switch (presenter.present(s, shown[k].id)) {
        case PresentResult.caught:
          Sound.play(Sfx.hit);
          _note = 'Caught! That proves it false.';
          _noteBad = false;
          selected = null;
          if (presenter.solved) solved.value = true;
        case PresentResult.wrong:
          Sound.play(Sfx.error, volume: 0.5);
          _note = "That doesn't prove anything about it.";
          _noteBad = true;
        case PresentResult.already:
          break;
      }
      return;
    }
  }

  @override
  void paint(Canvas canvas) {
    for (var i = 0; i < config.statements.length; i++) {
      final st = config.statements[i];
      final r = stmtRect(i);
      final caught = presenter.caughtStatements.contains(i);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(12));
      canvas.drawRRect(rr, Paint()..color = caught ? const Color(0x338E1B1B) : pPanel);
      canvas.drawRRect(rr, Paint()
        ..color = selected == i ? pEmber : const Color(0x33FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected == i ? 2.5 : 1.2);
      drawTextIn(canvas, names[st.speaker] ?? st.speaker, Rect.fromLTWH(r.left + 12, r.top + 6, 200, 18), size: 12, color: pBrass, align: TextAlign.left, weight: FontWeight.w900);
      drawTextIn(canvas, '“${st.text}”', Rect.fromLTWH(r.left + 12, r.top + 24, r.width - 24, r.height - 26), size: 14, align: TextAlign.left);
      if (caught) drawTextIn(canvas, 'LIE', Rect.fromLTWH(r.right - 60, r.top + 6, 50, 18), size: 13, color: pEmber, weight: FontWeight.w900);
    }
    drawTextIn(canvas, 'Lies caught: ${presenter.caught} of ${config.needed}', const Rect.fromLTWH(-196, 8, 392, 18), size: 13, color: pBrass, weight: FontWeight.w800);
    if (_note != null) drawTextIn(canvas, _note!, const Rect.fromLTWH(-196, 28, 392, 18), size: 12, color: _noteBad ? pEmber : const Color(0xFFB0A89A));
    final shown = evidence.skip(page * perPage).take(perPage).toList();
    for (var k = 0; k < shown.length; k++) {
      final r = chipRect(k);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), Paint()..color = const Color(0xFF2A1E1A));
      drawTextIn(canvas, shown[k].name, Rect.fromLTWH(r.left + 8, r.top + 9, r.width - 16, 20), size: 13, weight: FontWeight.w800);
    }
    if (evidence.isEmpty) drawTextIn(canvas, 'You have no evidence yet.', const Rect.fromLTWH(-196, 80, 392, 20), color: const Color(0x99EDE4D3));
    if (pages > 1) drawTextIn(canvas, 'More evidence ▸ (${page + 1}/$pages)', moreRect, size: 13, color: pBrass, weight: FontWeight.w800);
  }
}
