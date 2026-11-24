import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'spot_diff_logic.dart';

/// Two signatures, one real and one copied. Tap every spot where the copy
/// is different.
class SpotDiffGame extends StoryPuzzleGame {
  SpotDiffGame(this.config) : diff = SpotDiff(config);

  final SpotDiffConfig config;
  final SpotDiff diff;
  Offset? _miss;
  double _missTime = 0;

  static const Offset topCenter = Offset(0, -150);
  static const Offset copyCenter = Offset(0, 95);
  static const Size card = Size(390, 190);

  @override
  void tapAt(Offset p) {
    final copy = Rect.fromCenter(center: copyCenter, width: card.width, height: card.height);
    if (!copy.contains(p)) return;
    final local = p - copyCenter;
    // On a document, anywhere along a line counts.
    switch (diff.tap(config.topLines == null ? local : Offset(0, local.dy))) {
      case TapResult.found:
        Sound.play(Sfx.star, volume: 0.6);
        if (diff.solved) solved.value = true;
      case TapResult.miss:
        _miss = p;
        _missTime = 0.5;
        Sound.play(Sfx.error, volume: 0.35);
      case TapResult.repeat:
        break;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_missTime > 0) _missTime = max(0, _missTime - dt);
  }

  @override
  void paint(Canvas canvas) {
    _card(canvas, topCenter, config.topLabel, copy: false);
    _card(canvas, copyCenter, config.bottomLabel, copy: true);
    final diffs = config.differences;
    for (final i in diff.foundIndexes) {
      final at = copyCenter + diffs[i];
      if (config.topLines != null) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: card.width - 16, height: 20), const Radius.circular(6)), Paint()
          ..color = pGood
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
      } else {
        canvas.drawCircle(at, config.radius, Paint()
          ..color = pGood
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
      }
    }
    final m = _miss;
    if (m != null && _missTime > 0) canvas.drawCircle(m, 14, Paint()..color = Color.fromRGBO(224, 90, 71, _missTime));
    drawTextIn(canvas, 'Differences found: ${diff.found} of ${diffs.length}', const Rect.fromLTWH(-196, 200, 392, 20), size: 14, color: pBrass, weight: FontWeight.w800);
  }

  void _card(Canvas canvas, Offset c, String label, {required bool copy}) {
    final r = Rect.fromCenter(center: c, width: card.width, height: card.height);
    canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = const Color(0xFFE6D6B3));
    drawTextIn(canvas, label, Rect.fromLTWH(r.left + 10, r.top + 8, 300, 18), size: 12, color: const Color(0xFF6B5B45), align: TextAlign.left, weight: FontWeight.w800);
    final lines = copy ? config.bottomLines : config.topLines;
    if (lines != null) {
      for (var i = 0; i < lines.length; i++) {
        final y = c.dy + SpotDiffConfig.lineOffset(i).dy;
        drawTextIn(canvas, lines[i], Rect.fromLTWH(r.left + 14, y - 8, r.width - 28, 18), size: 12.5, color: const Color(0xFF2A1E0E), align: TextAlign.left, weight: FontWeight.w600);
      }
      return;
    }
    canvas.drawLine(Offset(r.left + 30, c.dy + 50), Offset(r.right - 30, c.dy + 50), Paint()..color = const Color(0x553B2C17));
    final ink = Paint()
      ..color = const Color(0xFF1A237E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    // The signature: a looping capital, then the rest of the name.
    final sig = Path()
      ..moveTo(c.dx - 150, c.dy + 30)
      ..cubicTo(c.dx - 150, c.dy - 60, c.dx - 120, c.dy - 60, c.dx - 118, c.dy + 30)
      ..moveTo(c.dx - 150, c.dy - 5)
      ..lineTo(c.dx - 95, c.dy - 10)
      ..moveTo(c.dx - 95, c.dy + 30)
      ..cubicTo(c.dx - 95, c.dy - 50, c.dx - 70, c.dy - 50, c.dx - 70, c.dy + 30);
    var x = c.dx - 70;
    for (var i = 0; i < 6; i++) {
      sig.cubicTo(x + 8, c.dy - 20, x + 16, c.dy - 20, x + 22, c.dy + 25);
      x += 22;
    }
    sig.cubicTo(x + 30, c.dy + 40, x + 60, c.dy - 10, x + 120, c.dy + 10);
    canvas.drawPath(sig, ink);
    // At each difference: the real one has a smooth hook, the copy a sharp
    // angle (the forger's own habit).
    for (final d in config.differences) {
      final p = c + d;
      final mark = Path();
      if (copy) {
        mark
          ..moveTo(p.dx - 9, p.dy - 8)
          ..lineTo(p.dx, p.dy + 8)
          ..lineTo(p.dx + 9, p.dy - 8);
      } else {
        mark
          ..moveTo(p.dx - 9, p.dy - 4)
          ..quadraticBezierTo(p.dx, p.dy + 10, p.dx + 9, p.dy - 4);
      }
      canvas.drawPath(mark, ink);
    }
  }
}
