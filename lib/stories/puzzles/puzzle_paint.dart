import 'package:flutter/painting.dart';

/// Story puzzle colours.
const Color pBone = Color(0xFFEDE4D3);
const Color pEmber = Color(0xFFE05A47);
const Color pBrass = Color(0xFFC9A15B);
const Color pPanel = Color(0xFF1E1416);
const Color pGood = Color(0xFF7BC47F);

/// Draws [text] wrapped inside [box], starting at its top.
double drawTextIn(
  Canvas canvas,
  String text,
  Rect box, {
  double size = 15,
  Color color = pBone,
  FontWeight weight = FontWeight.w600,
  TextAlign align = TextAlign.center,
  FontStyle style = FontStyle.normal,
}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: weight, fontStyle: style, height: 1.3)),
    textDirection: TextDirection.ltr,
    textAlign: align,
  )..layout(maxWidth: box.width);
  final dx = switch (align) { TextAlign.center => (box.width - tp.width) / 2, TextAlign.right => box.width - tp.width, _ => 0.0 };
  tp.paint(canvas, Offset(box.left + dx, box.top));
  return tp.height;
}

/// A rounded button-like box with a label.
void drawButton(Canvas canvas, Rect r, String label, {bool enabled = true, Color fill = const Color(0xFF8E1B1B)}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));
  canvas.drawRRect(rr, Paint()..color = enabled ? fill : const Color(0x33FFFFFF));
  drawTextIn(canvas, label, Rect.fromLTWH(r.left, r.center.dy - 10, r.width, 22), size: 16, weight: FontWeight.w800, color: enabled ? pBone : const Color(0x88FFFFFF));
}
