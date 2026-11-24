import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'fingerprint_logic.dart';

/// Draws a fingerprint in [r] from its features: the ridge pattern, a pale
/// scar line, and tick marks along a ruler showing the ridge count.
void drawPrint(Canvas canvas, Rect r, PrintFeatures f, {bool partial = false}) {
  canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), Paint()..color = const Color(0xFFF1ECE2));
  canvas.save();
  canvas.clipRRect(RRect.fromRectAndRadius(r.deflate(4), const Radius.circular(8)));
  final c = r.center.translate(-r.width * 0.06, 0);
  final ink = Paint()
    ..color = const Color(0xFF2B2B33)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.2, r.width / 80);
  final n = f.ridges;
  final step = r.width * 0.42 / n;
  for (var i = 1; i <= n; i++) {
    final s = step * i;
    switch (f.type) {
      case PrintType.whorl:
        canvas.drawOval(Rect.fromCenter(center: c, width: s * 2, height: s * 2.5), ink);
      case PrintType.loop:
        final path = Path()
          ..moveTo(c.dx - s, c.dy + r.height * 0.45)
          ..lineTo(c.dx - s, c.dy)
          ..arcToPoint(Offset(c.dx + s, c.dy), radius: Radius.circular(s))
          ..lineTo(c.dx + s * 1.2, c.dy + r.height * 0.45);
        canvas.drawPath(path, ink);
      case PrintType.arch:
        final y = c.dy + r.height * 0.3 - s * 1.1;
        final path = Path()
          ..moveTo(r.left, y + s * 0.6)
          ..quadraticBezierTo(c.dx, y - s * 0.9, r.right, y + s * 0.6);
        canvas.drawPath(path, ink);
    }
  }
  if (f.scar) {
    canvas.drawLine(Offset(r.left + r.width * 0.15, r.top + r.height * 0.25), Offset(r.right - r.width * 0.2, r.bottom - r.height * 0.3), Paint()
      ..color = const Color(0xFFF1ECE2)
      ..strokeWidth = max(3, r.width / 22));
  }
  canvas.restore();
  // The ruler: one tick per ridge crossing it.
  final ruler = Rect.fromLTWH(r.right - r.width * 0.12, r.top + 8, r.width * 0.06, r.height - 16);
  canvas.drawRect(ruler, Paint()..color = const Color(0xFFE6C36A));
  for (var i = 0; i < n; i++) {
    final y = ruler.top + 4 + i * (ruler.height - 8) / max(1, n - 1);
    canvas.drawLine(Offset(ruler.left, y), Offset(ruler.right, y), Paint()
      ..color = const Color(0xFF2B2B33)
      ..strokeWidth = 1.5);
  }
  if (partial) {
    // Only part of the print was lifted: smudge out a corner.
    canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width * 0.3, r.height * 0.35), Paint()..color = const Color(0xFFD9D2C3));
  }
}

/// Compare the lifted print with everyone's prints and pick the match.
class FingerprintGame extends StoryPuzzleGame {
  FingerprintGame(this.config) : match = FingerprintMatch(config);

  final FingerprintConfig config;
  final FingerprintMatch match;
  String? _note;
  int? _wrong;

  static const Rect unknownRect = Rect.fromLTWH(-90, -285, 180, 220);
  final Rect noneButton = const Rect.fromLTWH(-150, 160, 300, 40);

  void _pick(String id, int? index) {
    if (match.pick(id)) {
      Sound.play(Sfx.success);
      solved.value = true;
    } else {
      Sound.play(Sfx.error, volume: 0.5);
      _wrong = index;
      _note = id == FingerprintConfig.none ? 'Look again: one of them does match.' : 'No match. Compare the pattern, the scar and the ridge count.';
    }
  }

  Rect candidateRect(int i) {
    final n = config.candidates.length;
    final w = min(86.0, 392 / n - 8);
    return Rect.fromLTWH(-196 + i * (w + 8) + (392 - n * (w + 8) + 8) / 2, 0, w, w * 1.22);
  }

  @override
  void tapAt(Offset p) {
    if (config.noneLabel != null && noneButton.contains(p)) {
      _pick(FingerprintConfig.none, null);
      return;
    }
    for (var i = 0; i < config.candidates.length; i++) {
      if (!candidateRect(i).inflate(4).contains(p)) continue;
      _pick(config.candidates[i].id, i);
      return;
    }
  }

  @override
  void paint(Canvas canvas) {
    drawPrint(canvas, unknownRect, config.unknown, partial: true);
    drawTextIn(canvas, 'Lifted print', Rect.fromLTWH(unknownRect.left, unknownRect.bottom + 6, unknownRect.width, 18), size: 13, color: const Color(0xFFB0A89A));
    for (var i = 0; i < config.candidates.length; i++) {
      final r = candidateRect(i);
      drawPrint(canvas, r, config.candidates[i].f);
      if (_wrong == i) {
        canvas.drawRRect(RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(12)), Paint()
          ..color = pEmber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
      }
      drawTextIn(canvas, config.candidates[i].label, Rect.fromLTWH(r.left - 6, r.bottom + 6, r.width + 12, 34), size: 12, weight: FontWeight.w800);
    }
    final none = config.noneLabel;
    if (none != null) drawButton(canvas, noneButton, none, fill: const Color(0xFF3A3F55));
    if (_note != null) drawTextIn(canvas, _note!, const Rect.fromLTWH(-196, 208, 392, 40), size: 13, color: pEmber);
    drawTextIn(canvas, 'Tap the print that matches', const Rect.fromLTWH(-196, 250, 392, 20), size: 13, color: const Color(0x99EDE4D3));
  }
}
