import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Story puzzle colours.
const Color pBone = Color(0xFFEDE4D3);
const Color pEmber = Color(0xFFE05A47);
const Color pBrass = Color(0xFFC9A15B);
const Color pPanel = Color(0xFF1E1416);
const Color pGood = Color(0xFF7BC47F);

/// How many times text still did not fit at its smallest size.
@visibleForTesting
int drawTextOverflows = 0;

const String _fontFamily = 'Roboto';

TextStyle _style(double size, Color color, FontWeight weight, FontStyle style) =>
    TextStyle(color: color, fontSize: size, fontWeight: weight, fontStyle: style, height: 1.3, fontFamily: _fontFamily);

/// The height [text] takes when wrapped to [width].
double measureTextHeight(String text, double width, {double size = 15, FontWeight weight = FontWeight.w600}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: _style(size, pBone, weight, FontStyle.normal)),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  final h = tp.height;
  tp.dispose();
  return h;
}

/// Draws [text] wrapped inside [box], starting at its top, and returns the
/// height drawn. With [fit] on, text that is too tall (or has a word wider than
/// the box) shrinks in 1 px steps down to [minSize], then is cut with an
/// ellipsis. A box of infinite height only wraps.
double drawTextIn(
  Canvas canvas,
  String text,
  Rect box, {
  double size = 15,
  Color color = pBone,
  FontWeight weight = FontWeight.w600,
  TextAlign align = TextAlign.center,
  FontStyle style = FontStyle.normal,
  int? maxLines,
  bool fit = true,
  double minSize = 11,
}) {
  TextPainter lay(double s, {int? lines, bool ellipsis = false}) => TextPainter(
        text: TextSpan(text: text, style: _style(s, color, weight, style)),
        textDirection: TextDirection.ltr,
        textAlign: align,
        maxLines: lines,
        ellipsis: ellipsis ? '…' : null,
      )..layout(maxWidth: box.width);

  bool fits(TextPainter t) =>
      !t.didExceedMaxLines && t.height <= box.height + 0.01 && t.minIntrinsicWidth <= box.width + 0.01;

  var tp = lay(size, lines: maxLines);
  if (fit && box.height.isFinite && !fits(tp)) {
    final floor = size < minSize ? size : minSize;
    var s = size - 1;
    var done = false;
    while (s >= floor) {
      tp.dispose();
      tp = lay(s, lines: maxLines);
      if (fits(tp)) {
        done = true;
        break;
      }
      s -= 1;
    }
    if (!done) {
      tp.dispose();
      final probe = lay(floor);
      final lineH = probe.height / probe.computeLineMetrics().length;
      probe.dispose();
      var lines = (box.height / lineH).floor();
      if (lines < 1) lines = 1;
      if (maxLines != null && maxLines < lines) lines = maxLines;
      tp = lay(floor, lines: lines, ellipsis: true);
      drawTextOverflows++;
    }
  }
  final dx = switch (align) { TextAlign.center => (box.width - tp.width) / 2, TextAlign.right => box.width - tp.width, _ => 0.0 };
  tp.paint(canvas, Offset(box.left + dx, box.top));
  final h = tp.height;
  tp.dispose();
  return h;
}

/// A rounded button-like box with a label.
void drawButton(Canvas canvas, Rect r, String label, {bool enabled = true, Color fill = const Color(0xFF8E1B1B)}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));
  canvas.drawRRect(rr, Paint()..color = enabled ? fill : const Color(0x33FFFFFF));
  drawTextIn(canvas, label, Rect.fromLTWH(r.left, r.center.dy - 10, r.width, 22), size: 16, weight: FontWeight.w800, color: enabled ? pBone : const Color(0x88FFFFFF));
}
