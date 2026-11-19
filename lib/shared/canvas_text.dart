import 'package:flutter/painting.dart';

/// Draws [text] centred on [center]. Used by board games for labels.
void drawCenteredText(
  Canvas canvas,
  String text,
  Offset center, {
  Color color = const Color(0xFFFFFFFF),
  double size = 16,
  FontWeight weight = FontWeight.w900,
}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: weight)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// A rounded banner in the middle of a board, for "You win!" and similar.
void drawBanner(Canvas canvas, String text, Offset center, {Color fill = const Color(0xE6101020), Color color = const Color(0xFFFFD447)}) {
  final r = RRect.fromRectAndRadius(Rect.fromCenter(center: center, width: 290, height: 72), const Radius.circular(20));
  canvas.drawRRect(r, Paint()..color = fill);
  drawCenteredText(canvas, text, center, color: color, size: 28);
}
