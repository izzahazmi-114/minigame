import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show FontWeight, Shadow, TextDirection, TextPainter, TextSpan, TextStyle;

import 'kelapa_cards.dart';

/// Drawing for Kutip Kelapa: cards, icons, the table and the night kampung.
/// Everything is painted with shapes, so it stays sharp at any size.

/// Each number's ink colour, jewel tones from 0 to 12.
const List<Color> numberInk = [
  Color(0xFF6D5A4F),
  Color(0xFF8D6E63),
  Color(0xFFB8860B),
  Color(0xFF7C8B1F),
  Color(0xFF388E3C),
  Color(0xFF00897B),
  Color(0xFF0277BD),
  Color(0xFF3949AB),
  Color(0xFF6A1B9A),
  Color(0xFFAD1457),
  Color(0xFFC62828),
  Color(0xFFE65100),
  Color(0xFF4E342E),
];

const Color _gold = Color(0xFFE2B84E);
const Color _goldDark = Color(0xFFA67C1F);
const Color _goldLight = Color(0xFFFFE9A8);

/// Text with an optional soft shadow, centred on [center].
void artText(
  Canvas canvas,
  String text,
  Offset center, {
  double size = 16,
  Color color = const Color(0xFFFFFFFF),
  FontWeight weight = FontWeight.w900,
  bool shadow = false,
  Color shadowColor = const Color(0x88000000),
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: weight,
        height: 1.0,
        shadows: shadow ? [Shadow(color: shadowColor, offset: Offset(0, size * 0.06), blurRadius: size * 0.12)] : null,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

Paint _goldStroke(Rect r, double width) => Paint()
  ..shader = Gradient.linear(r.topLeft, r.bottomRight, const [_goldLight, _gold, _goldDark, _gold, _goldLight], const [0, 0.3, 0.55, 0.8, 1])
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

/// A soft drop shadow under a card-shaped [rr].
void _cardShadow(Canvas canvas, RRect rr, double size) {
  canvas.drawRRect(
    rr.shift(Offset(0, size * 0.05)),
    Paint()
      ..color = const Color(0x77000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.5, size * 0.06)),
  );
}

/// The kawung batik motif: four petals round a dot.
void _kawung(Canvas canvas, Offset c, double s, Paint paint) {
  for (var k = 0; k < 4; k++) {
    final a = k * pi / 2 + pi / 4;
    canvas.save();
    canvas.translate(c.dx + cos(a) * s * 0.42, c.dy + sin(a) * s * 0.42);
    canvas.rotate(a);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: s * 0.62, height: s * 0.36), paint);
    canvas.restore();
  }
  canvas.drawCircle(c, s * 0.1, paint);
}

/// A grid of kawung motifs filling [r] (clip first).
void _batikFill(Canvas canvas, Rect r, double cell, Color color) {
  final paint = Paint()..color = color;
  for (var y = r.top - cell; y < r.bottom + cell; y += cell) {
    for (var x = r.left - cell; x < r.right + cell; x += cell) {
      _kawung(canvas, Offset(x, y), cell * 0.62, paint);
    }
  }
}

// ---- Icons ----

/// A coconut with husk fibres and its three eyes. [golden] for Kelapa Emas.
void drawCoconut(Canvas canvas, Offset c, double size, {bool golden = false}) {
  final r = size / 2;
  final body = Rect.fromCircle(center: c, radius: r);
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..shader = Gradient.radial(
        c.translate(-r * 0.35, -r * 0.4),
        r * 1.4,
        golden ? const [Color(0xFFFFF3B0), Color(0xFFF2B62B), Color(0xFF9A6B0A)] : const [Color(0xFFA9774A), Color(0xFF6B4423), Color(0xFF3E2512)],
        const [0, 0.55, 1],
      ),
  );
  // Fibres.
  final fibre = Paint()
    ..color = golden ? const Color(0x55FFFFFF) : const Color(0x44D7B48A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.6, size * 0.025);
  canvas.save();
  canvas.clipPath(Path()..addOval(body));
  for (var k = -3; k <= 3; k++) {
    canvas.drawArc(Rect.fromCenter(center: c.translate(k * r * 0.32, 0), width: r * 1.2, height: r * 2.4), -pi / 2, pi, false, fibre);
  }
  canvas.restore();
  // Three eyes.
  final eye = Paint()..color = golden ? const Color(0xFF8A5A00) : const Color(0xFF26160A);
  for (final d in const [Offset(-0.22, -0.38), Offset(0.22, -0.38), Offset(0, -0.12)]) {
    canvas.drawCircle(c + d * r, max(0.8, r * 0.1), eye);
  }
  // Shine.
  canvas.drawOval(
    Rect.fromCenter(center: c.translate(-r * 0.38, -r * 0.42), width: r * 0.55, height: r * 0.3),
    Paint()..color = const Color(0x40FFFFFF),
  );
  if (golden) {
    _sparkle(canvas, c.translate(r * 0.85, -r * 0.8), r * 0.35);
    _sparkle(canvas, c.translate(-r * 0.9, r * 0.6), r * 0.25);
  }
}

void _sparkle(Canvas canvas, Offset c, double s) {
  final p = Path()
    ..moveTo(c.dx, c.dy - s)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s)
    ..close();
  canvas.drawPath(p, Paint()..color = const Color(0xFFFFFDE7));
}

/// A spiky durian for the bonus cards.
void drawDurian(Canvas canvas, Offset c, double size) {
  final r = size / 2;
  final spikes = Path();
  const n = 14;
  for (var i = 0; i <= n * 2; i++) {
    final a = i / (n * 2) * pi * 2;
    final rr = i.isEven ? r : r * 0.82;
    final p = c + Offset(cos(a) * rr, sin(a) * rr * 1.08);
    i == 0 ? spikes.moveTo(p.dx, p.dy) : spikes.lineTo(p.dx, p.dy);
  }
  spikes.close();
  canvas.drawPath(
    spikes,
    Paint()..shader = Gradient.radial(c.translate(-r * 0.3, -r * 0.3), r * 1.4, const [Color(0xFFC5E1A5), Color(0xFF7CB342), Color(0xFF33691E)], const [0, 0.5, 1]),
  );
  final dot = Paint()..color = const Color(0x6633691E);
  for (var k = 0; k < 9; k++) {
    final a = k * 2.4;
    canvas.drawCircle(c + Offset(cos(a), sin(a)) * r * (0.25 + (k % 3) * 0.18), max(0.6, r * 0.06), dot);
  }
  // Stem.
  canvas.drawLine(
    c.translate(0, -r * 1.02),
    c.translate(r * 0.15, -r * 1.3),
    Paint()
      ..color = const Color(0xFF5D4037)
      ..strokeWidth = max(1.0, r * 0.14)
      ..strokeCap = StrokeCap.round,
  );
}

void _cloud(Canvas canvas, Offset c, double w, Paint paint) {
  canvas.drawCircle(c.translate(-w * 0.22, 0), w * 0.2, paint);
  canvas.drawCircle(c.translate(w * 0.02, -w * 0.12), w * 0.26, paint);
  canvas.drawCircle(c.translate(w * 0.26, 0.02 * w), w * 0.18, paint);
  canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(0, w * 0.08), width: w * 0.86, height: w * 0.24), Radius.circular(w * 0.12)), paint);
}

/// A rain cloud with falling drops.
void drawRainCloud(Canvas canvas, Offset c, double size) {
  final drop = Paint()..color = const Color(0xFFE3F2FD);
  for (var k = 0; k < 4; k++) {
    final x = c.dx - size * 0.27 + k * size * 0.18;
    final y = c.dy + size * 0.2 + (k.isEven ? 0 : size * 0.1);
    final p = Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(x + size * 0.06, y + size * 0.1, x, y + size * 0.13)
      ..quadraticBezierTo(x - size * 0.06, y + size * 0.1, x, y)
      ..close();
    canvas.drawPath(p, drop);
  }
  _cloud(canvas, c.translate(0, -size * 0.08), size, Paint()..shader = Gradient.linear(c.translate(0, -size * 0.4), c.translate(0, size * 0.1), const [Color(0xFFFFFFFF), Color(0xFFB0C4DE)]));
}

/// A dark storm cloud with a lightning bolt.
void drawStorm(Canvas canvas, Offset c, double size) {
  final bolt = Path()
    ..moveTo(c.dx + size * 0.05, c.dy + size * 0.02)
    ..lineTo(c.dx - size * 0.14, c.dy + size * 0.3)
    ..lineTo(c.dx + size * 0.0, c.dy + size * 0.28)
    ..lineTo(c.dx - size * 0.08, c.dy + size * 0.52)
    ..lineTo(c.dx + size * 0.18, c.dy + size * 0.18)
    ..lineTo(c.dx + size * 0.03, c.dy + size * 0.2)
    ..lineTo(c.dx + size * 0.14, c.dy + size * 0.02)
    ..close();
  canvas.drawPath(
    bolt,
    Paint()
      ..color = const Color(0xAAFFEB3B)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.0, size * 0.05)),
  );
  canvas.drawPath(bolt, Paint()..color = const Color(0xFFFFEB3B));
  _cloud(canvas, c.translate(0, -size * 0.1), size, Paint()..shader = Gradient.linear(c.translate(0, -size * 0.4), c.translate(0, size * 0.1), const [Color(0xFF9FA8DA), Color(0xFF3F3D6B)]));
}

/// A wooden ladder.
void drawLadder(Canvas canvas, Offset c, double size) {
  final h = size, w = size * 0.5;
  final wood = Paint()
    ..shader = Gradient.linear(c.translate(-w / 2, 0), c.translate(w / 2, 0), const [Color(0xFFD7A86E), Color(0xFF8D5A2B)])
    ..strokeWidth = max(1.2, size * 0.09)
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(c.translate(-w / 2, -h / 2), c.translate(-w * 0.38, h / 2), wood);
  canvas.drawLine(c.translate(w / 2, -h / 2), c.translate(w * 0.38, h / 2), wood);
  final rung = Paint()
    ..color = const Color(0xFFC08A4E)
    ..strokeWidth = max(1.0, size * 0.07)
    ..strokeCap = StrokeCap.round;
  for (var k = 0; k < 4; k++) {
    final y = -h * 0.36 + k * h * 0.24;
    final inset = w * 0.06 * (k / 3);
    canvas.drawLine(c.translate(-w / 2 + inset, y), c.translate(w / 2 - inset, y), rung);
  }
}

/// A cheeky monkey face.
void drawMonkey(Canvas canvas, Offset c, double size) {
  final r = size / 2;
  final fur = Paint()..shader = Gradient.radial(c.translate(-r * 0.3, -r * 0.3), r * 1.5, const [Color(0xFFA1887F), Color(0xFF6D4C41), Color(0xFF3E2723)], const [0, 0.5, 1]);
  final skin = Paint()..color = const Color(0xFFF3D2B0);
  for (final dx in [-1.0, 1.0]) {
    canvas.drawCircle(c.translate(dx * r * 0.82, -r * 0.1), r * 0.3, fur);
    canvas.drawCircle(c.translate(dx * r * 0.82, -r * 0.1), r * 0.16, skin);
  }
  canvas.drawCircle(c, r * 0.78, fur);
  canvas.drawOval(Rect.fromCenter(center: c.translate(0, r * 0.18), width: r * 1.1, height: r * 0.85), skin);
  canvas.drawOval(Rect.fromCenter(center: c.translate(-r * 0.24, -r * 0.18), width: r * 0.42, height: r * 0.38), skin);
  canvas.drawOval(Rect.fromCenter(center: c.translate(r * 0.24, -r * 0.18), width: r * 0.42, height: r * 0.38), skin);
  final dark = Paint()..color = const Color(0xFF26160A);
  canvas.drawCircle(c.translate(-r * 0.22, -r * 0.16), max(0.8, r * 0.09), dark);
  canvas.drawCircle(c.translate(r * 0.22, -r * 0.16), max(0.8, r * 0.09), dark);
  canvas.drawCircle(c.translate(-r * 0.08, r * 0.12), max(0.5, r * 0.04), dark);
  canvas.drawCircle(c.translate(r * 0.08, r * 0.12), max(0.5, r * 0.04), dark);
  canvas.drawArc(Rect.fromCenter(center: c.translate(0, r * 0.26), width: r * 0.5, height: r * 0.3), 0.2, pi - 0.4, false, Paint()
    ..color = const Color(0xFF26160A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.8, r * 0.07)
    ..strokeCap = StrokeCap.round);
}

/// A peeking eye.
void drawEye(Canvas canvas, Offset c, double size) {
  final w = size, h = size * 0.56;
  final almond = Path()
    ..moveTo(c.dx - w / 2, c.dy)
    ..quadraticBezierTo(c.dx, c.dy - h, c.dx + w / 2, c.dy)
    ..quadraticBezierTo(c.dx, c.dy + h, c.dx - w / 2, c.dy)
    ..close();
  canvas.drawPath(almond, Paint()..color = const Color(0xFFFFFFFF));
  canvas.save();
  canvas.clipPath(almond);
  canvas.drawCircle(c, h * 0.62, Paint()..shader = Gradient.radial(c, h * 0.62, const [Color(0xFF4DD0E1), Color(0xFF00695C)]));
  canvas.drawCircle(c, h * 0.28, Paint()..color = const Color(0xFF0B1A1A));
  canvas.drawCircle(c.translate(-h * 0.18, -h * 0.18), h * 0.12, Paint()..color = const Color(0xDDFFFFFF));
  canvas.restore();
  canvas.drawPath(almond, Paint()
    ..color = const Color(0xFF1B2B2B)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.8, size * 0.05));
  final lash = Paint()
    ..color = const Color(0xFF1B2B2B)
    ..strokeWidth = max(0.7, size * 0.04)
    ..strokeCap = StrokeCap.round;
  for (var k = -2; k <= 2; k++) {
    final x = c.dx + k * w * 0.16;
    final y = c.dy - h * 0.5 * (1 - (k * k) / 9) - h * 0.02;
    canvas.drawLine(Offset(x, y), Offset(x + k * w * 0.03, y - h * 0.3), lash);
  }
}

/// A palm trunk with a big arrow climbing it.
void drawClimb(Canvas canvas, Offset c, double size) {
  final trunk = Paint()
    ..color = const Color(0xFF8D6E63)
    ..strokeWidth = max(1.5, size * 0.2)
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(c.translate(-size * 0.22, size * 0.5), c.translate(-size * 0.12, -size * 0.45), trunk);
  final ring = Paint()
    ..color = const Color(0xFF5D4037)
    ..strokeWidth = max(0.7, size * 0.04);
  for (var k = 0; k < 4; k++) {
    final y = size * 0.35 - k * size * 0.24;
    final x = -size * 0.2 + k * size * 0.025;
    canvas.drawLine(c.translate(x - size * 0.1, y), c.translate(x + size * 0.1, y - size * 0.02), ring);
  }
  final arrow = Path()
    ..moveTo(c.dx + size * 0.2, c.dy - size * 0.5)
    ..lineTo(c.dx + size * 0.46, c.dy - size * 0.14)
    ..lineTo(c.dx + size * 0.3, c.dy - size * 0.14)
    ..lineTo(c.dx + size * 0.3, c.dy + size * 0.45)
    ..lineTo(c.dx + size * 0.1, c.dy + size * 0.45)
    ..lineTo(c.dx + size * 0.1, c.dy - size * 0.14)
    ..lineTo(c.dx - size * 0.06, c.dy - size * 0.14)
    ..close();
  canvas.drawPath(arrow, Paint()..color = const Color(0xFFFFF59D));
  canvas.drawPath(arrow, Paint()
    ..color = const Color(0xFF827717)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.7, size * 0.04));
}

/// A woven rattan basket.
void drawBasket(Canvas canvas, Offset c, double size) {
  final w = size, h = size * 0.62;
  final top = c.dy - h * 0.15;
  canvas.drawArc(Rect.fromCenter(center: Offset(c.dx, top), width: w * 0.7, height: h * 1.3), pi, pi, false, Paint()
    ..color = const Color(0xFF8D5A2B)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.0, size * 0.08));
  final body = Path()
    ..moveTo(c.dx - w / 2, top)
    ..lineTo(c.dx + w / 2, top)
    ..lineTo(c.dx + w * 0.36, top + h)
    ..lineTo(c.dx - w * 0.36, top + h)
    ..close();
  canvas.drawPath(body, Paint()..shader = Gradient.linear(Offset(c.dx, top), Offset(c.dx, top + h), const [Color(0xFFE0B07A), Color(0xFF9C6B3A)]));
  canvas.save();
  canvas.clipPath(body);
  final weave = Paint()
    ..color = const Color(0x667A4A1E)
    ..strokeWidth = max(0.6, size * 0.035);
  for (var k = 1; k < 4; k++) {
    canvas.drawLine(Offset(c.dx - w / 2, top + k * h / 4), Offset(c.dx + w / 2, top + k * h / 4), weave);
  }
  for (var k = -4; k <= 4; k++) {
    canvas.drawLine(Offset(c.dx + k * w * 0.11, top), Offset(c.dx + k * w * 0.085, top + h), weave);
  }
  canvas.restore();
  canvas.drawRect(Rect.fromLTWH(c.dx - w / 2, top - size * 0.03, w, size * 0.08), Paint()..color = const Color(0xFF7A4A1E));
}

/// Teh tarik being pulled from one cup to another.
void drawTehTarik(Canvas canvas, Offset c, double size) {
  void cup(Offset at, double s) {
    final p = Path()
      ..moveTo(at.dx - s * 0.5, at.dy - s * 0.5)
      ..lineTo(at.dx + s * 0.5, at.dy - s * 0.5)
      ..lineTo(at.dx + s * 0.38, at.dy + s * 0.5)
      ..lineTo(at.dx - s * 0.38, at.dy + s * 0.5)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFFF5F5F5));
    canvas.save();
    canvas.clipPath(p);
    canvas.drawRect(Rect.fromLTWH(at.dx - s, at.dy - s * 0.2, s * 2, s), Paint()..color = const Color(0xFFC68A4E));
    canvas.drawRect(Rect.fromLTWH(at.dx - s, at.dy - s * 0.3, s * 2, s * 0.14), Paint()..color = const Color(0xFFF3E0C8));
    canvas.restore();
    canvas.drawPath(p, Paint()
      ..color = const Color(0xFF9E9E9E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(0.6, s * 0.06));
  }

  cup(c.translate(-size * 0.22, -size * 0.32), size * 0.38);
  cup(c.translate(size * 0.18, size * 0.3), size * 0.44);
  canvas.drawPath(
    Path()
      ..moveTo(c.dx - size * 0.05, c.dy - size * 0.42)
      ..quadraticBezierTo(c.dx + size * 0.2, c.dy - size * 0.3, c.dx + size * 0.16, c.dy + size * 0.1),
    Paint()
      ..color = const Color(0xFFC68A4E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, size * 0.07)
      ..strokeCap = StrokeCap.round,
  );
}

// ---- Cards ----

(List<Color>, Color) _specialLook(CardKind kind) => switch (kind) {
  CardKind.plus => (const [Color(0xFFFFF1B8), Color(0xFFF6C344), Color(0xFFD99A1E)], const Color(0xFF5D3A00)),
  CardKind.times2 => (const [Color(0xFFFFE57F), Color(0xFFFFB300), Color(0xFFE65100)], const Color(0xFF4E2600)),
  CardKind.hujan => (const [Color(0xFF90CAF9), Color(0xFF1E88E5), Color(0xFF0D47A1)], const Color(0xFFFFFFFF)),
  CardKind.ribut => (const [Color(0xFFB39DDB), Color(0xFF5E35B1), Color(0xFF1A0B4A)], const Color(0xFFFFFFFF)),
  CardKind.tangga => (const [Color(0xFFA5D6A7), Color(0xFF43A047), Color(0xFF1B5E20)], const Color(0xFFFFFFFF)),
  CardKind.monyet => (const [Color(0xFFFFCC80), Color(0xFFEF6C00), Color(0xFF7A3300)], const Color(0xFFFFFFFF)),
  CardKind.intai => (const [Color(0xFF80DEEA), Color(0xFF00838F), Color(0xFF003F45)], const Color(0xFFFFFFFF)),
  CardKind.laju => (const [Color(0xFFF0F4C3), Color(0xFFAFB42B), Color(0xFF5A5C00)], const Color(0xFFFFFFFF)),
  CardKind.bakul => (const [Color(0xFFFFE0B2), Color(0xFFB98552), Color(0xFF5D3A1A)], const Color(0xFFFFFFFF)),
  CardKind.tehTarik => (const [Color(0xFFFFAB91), Color(0xFFD84315), Color(0xFF6D1B0A)], const Color(0xFFFFFFFF)),
  CardKind.number => (const [Color(0xFFFFFBF0), Color(0xFFF7EAD0), Color(0xFFEBD6AE)], const Color(0xFF000000)),
};

String _specialName(CardKind kind) => switch (kind) {
  CardKind.hujan => 'HUJAN',
  CardKind.ribut => 'RIBUT',
  CardKind.tangga => 'TANGGA',
  CardKind.times2 => 'EMAS',
  CardKind.monyet => 'MONYET',
  CardKind.intai => 'INTAI',
  CardKind.laju => 'LAJU +5',
  CardKind.bakul => 'BAKUL',
  CardKind.tehTarik => 'TEH TARIK',
  _ => 'BONUS',
};

void _drawIcon(Canvas canvas, KCard card, Offset c, double size) {
  switch (card.kind) {
    case CardKind.number:
      drawCoconut(canvas, c, size);
    case CardKind.plus:
      drawDurian(canvas, c, size * 0.9);
    case CardKind.times2:
      drawCoconut(canvas, c, size * 0.9, golden: true);
    case CardKind.hujan:
      drawRainCloud(canvas, c, size * 1.2);
    case CardKind.ribut:
      drawStorm(canvas, c, size * 1.2);
    case CardKind.tangga:
      drawLadder(canvas, c, size);
    case CardKind.monyet:
      drawMonkey(canvas, c, size);
    case CardKind.intai:
      drawEye(canvas, c, size * 1.1);
    case CardKind.laju:
      drawClimb(canvas, c, size);
    case CardKind.bakul:
      drawBasket(canvas, c, size * 1.05);
    case CardKind.tehTarik:
      drawTehTarik(canvas, c, size);
  }
}

String cardLabel(KCard card) => switch (card.kind) {
  CardKind.number => '${card.value}',
  CardKind.plus => '+${card.value}',
  CardKind.times2 => '×2',
  _ => '',
};

/// A full-size face-up card. [shine] from 0 to 1 sweeps a gleam across it
/// (pass a negative value for none).
void drawCardFace(Canvas canvas, Rect r, KCard card, {bool bust = false, double shine = -1}) {
  final w = r.width;
  final rr = RRect.fromRectAndRadius(r, Radius.circular(w * 0.12));
  _cardShadow(canvas, rr, w);
  final (colors, ink0) = _specialLook(card.kind);
  final isNumber = card.kind == CardKind.number;
  final ink = isNumber ? numberInk[card.value.clamp(0, 12)] : ink0;

  canvas.drawRRect(rr, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, colors, const [0, 0.55, 1]));

  // Batik pattern, faint, inside the frame.
  canvas.save();
  canvas.clipRRect(rr.deflate(w * 0.07));
  _batikFill(canvas, r, w * 0.34, isNumber ? ink.withAlpha(0x12) : const Color(0x1FFFFFFF));
  canvas.restore();

  // Gold foil border and an inner hairline.
  canvas.drawRRect(rr, _goldStroke(r, max(1.2, w * 0.05)));
  canvas.drawRRect(
    rr.deflate(w * 0.075),
    Paint()
      ..color = isNumber ? ink.withAlpha(0x66) : const Color(0x88FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(0.6, w * 0.015),
  );

  final label = cardLabel(card);
  if (isNumber || card.kind == CardKind.plus || card.kind == CardKind.times2) {
    // Corner indices, the bottom one upside down like a real card.
    if (w >= 34) {
      final cs = w * 0.17;
      artText(canvas, label, r.topLeft.translate(w * 0.18, w * 0.2), size: cs, color: ink);
      canvas.save();
      canvas.translate(r.right - w * 0.18, r.bottom - w * 0.2);
      canvas.rotate(pi);
      artText(canvas, label, Offset.zero, size: cs, color: ink);
      canvas.restore();
    }
    _drawIcon(canvas, card, r.center.translate(0, -r.height * 0.13), w * 0.4);
    artText(canvas, label, r.center.translate(0, r.height * 0.22), size: w * (label.length > 2 ? 0.3 : 0.4), color: ink, shadow: true, shadowColor: const Color(0x55000000));
  } else {
    _drawIcon(canvas, card, r.center.translate(0, -r.height * 0.08), w * 0.46);
    // A ribbon with the card's name.
    final band = Rect.fromCenter(center: r.center.translate(0, r.height * 0.3), width: w * 0.9, height: r.height * 0.16);
    canvas.drawRRect(RRect.fromRectAndRadius(band, Radius.circular(band.height * 0.3)), Paint()..color = const Color(0x55000000));
    final name = _specialName(card.kind);
    artText(canvas, name, band.center, size: w * (name.length > 7 ? 0.12 : 0.15), color: ink, shadow: true);
  }

  if (shine >= 0 && shine <= 1) {
    canvas.save();
    canvas.clipRRect(rr);
    final x = r.left - w + shine * (w * 3);
    canvas.drawPath(
      Path()
        ..moveTo(x, r.top)
        ..lineTo(x + w * 0.35, r.top)
        ..lineTo(x - w * 0.25, r.bottom)
        ..lineTo(x - w * 0.6, r.bottom)
        ..close(),
      Paint()..color = const Color(0x66FFFFFF),
    );
    canvas.restore();
  }

  if (bust) {
    canvas.drawRRect(rr, Paint()..color = const Color(0x55D50000));
    final crack = Paint()
      ..color = const Color(0xCCB71C1C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, w * 0.03);
    canvas.drawPath(
      Path()
        ..moveTo(r.left + w * 0.2, r.top)
        ..lineTo(r.left + w * 0.45, r.top + r.height * 0.35)
        ..lineTo(r.left + w * 0.3, r.top + r.height * 0.55)
        ..lineTo(r.left + w * 0.6, r.bottom),
      crack,
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..color = const Color(0xFFD50000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, w * 0.05),
    );
  }
}

/// A small card for the seats round the table.
void drawMiniCard(Canvas canvas, Rect r, KCard card, {bool bust = false}) {
  final w = r.width;
  final rr = RRect.fromRectAndRadius(r, Radius.circular(w * 0.18));
  final (colors, ink0) = _specialLook(card.kind);
  final isNumber = card.kind == CardKind.number;
  final ink = isNumber ? numberInk[card.value.clamp(0, 12)] : ink0;
  canvas.drawRRect(rr.shift(const Offset(0, 1.2)), Paint()..color = const Color(0x66000000));
  canvas.drawRRect(rr, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, colors, const [0, 0.55, 1]));
  canvas.drawRRect(rr, _goldStroke(r, 1.1));
  if (bust) canvas.drawRRect(rr, Paint()..color = const Color(0x77D50000));
  if (isNumber || card.kind == CardKind.plus || card.kind == CardKind.times2) {
    final label = cardLabel(card);
    artText(canvas, label, r.center, size: w * (label.length > 2 ? 0.42 : 0.62), color: bust ? const Color(0xFFFFFFFF) : ink);
  } else {
    _drawIcon(canvas, card, r.center, w * 0.62);
  }
}

/// The back of a card: green batik with a gold coconut medallion.
void drawCardBack(Canvas canvas, Rect r) {
  final w = r.width;
  final rr = RRect.fromRectAndRadius(r, Radius.circular(w * 0.12));
  _cardShadow(canvas, rr, w);
  canvas.drawRRect(rr, Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xFF2E7D32), Color(0xFF14421A), Color(0xFF0B2A10)], const [0, 0.5, 1]));
  canvas.save();
  canvas.clipRRect(rr.deflate(w * 0.08));
  _batikFill(canvas, r, w * 0.3, const Color(0x40E2B84E));
  canvas.restore();
  canvas.drawRRect(rr, _goldStroke(r, max(1.2, w * 0.05)));
  canvas.drawRRect(rr.deflate(w * 0.08), Paint()
    ..color = const Color(0x88E2B84E)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.6, w * 0.015));
  if (w > 14) {
    final c = r.center;
    canvas.drawCircle(c, w * 0.28, Paint()..shader = Gradient.radial(c, w * 0.28, const [Color(0xFF1B5E20), Color(0xFF0B2A10)]));
    canvas.drawCircle(c, w * 0.28, _goldStroke(Rect.fromCircle(center: c, radius: w * 0.28), max(1.0, w * 0.035)));
    drawCoconut(canvas, c, w * 0.32);
  }
}

// ---- The scene ----

/// A kampung night: sky, stars, moon, palms and a string of lanterns.
void drawNightBackdrop(Canvas canvas, Rect view, double time) {
  canvas.drawRect(view, Paint()..shader = Gradient.linear(view.topCenter, view.bottomCenter, const [Color(0xFF0A1330), Color(0xFF16284A), Color(0xFF1C3524), Color(0xFF0F1E12)], const [0, 0.35, 0.7, 1]));
  // Stars, twinkling.
  final rng = Random(7);
  for (var i = 0; i < 60; i++) {
    final p = Offset(view.left + rng.nextDouble() * view.width, view.top + rng.nextDouble() * view.height * 0.45);
    final tw = 0.5 + 0.5 * sin(time * (1 + rng.nextDouble() * 2) + i);
    canvas.drawCircle(p, 0.6 + rng.nextDouble() * 1.2, Paint()..color = Color.fromRGBO(255, 255, 230, 0.25 + 0.6 * tw));
  }
  // Moon.
  final moon = Offset(view.right - 70, view.top + 90);
  canvas.drawCircle(moon, 46, Paint()..color = const Color(0x22FFF3C4));
  canvas.drawCircle(moon, 26, Paint()..color = const Color(0xFFFFF3C4));
  canvas.drawCircle(moon.translate(9, -5), 23, Paint()..color = const Color(0xFF0E1A3A));
  // Palm silhouettes at the edges.
  _palm(canvas, Offset(view.left + 10, view.bottom), 330, -0.18, time);
  _palm(canvas, Offset(view.right - 6, view.bottom), 290, 0.2, time + 1);
  // Lanterns on a string across the top.
  final string = Paint()
    ..color = const Color(0x55FFE0B2)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  final y0 = view.top + 18;
  final path = Path()..moveTo(view.left, y0);
  path.quadraticBezierTo(view.center.dx, y0 + 40, view.right, y0);
  canvas.drawPath(path, string);
  const colors = [Color(0xFFFF7043), Color(0xFFFFCA28), Color(0xFFEF5350), Color(0xFF66BB6A), Color(0xFFFFA726)];
  for (var k = 0; k < 7; k++) {
    final t = (k + 0.5) / 7;
    final x = view.left + view.width * t;
    final y = y0 + 40 * 4 * t * (1 - t) * 0.5 + 8;
    final c = colors[k % colors.length];
    final glow = 0.75 + 0.25 * sin(time * 2 + k);
    canvas.drawCircle(Offset(x, y + 8), 22, Paint()..shader = Gradient.radial(Offset(x, y + 8), 22, [c.withAlpha((90 * glow).round()), c.withAlpha(0)]));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y + 8), width: 12, height: 15), const Radius.circular(5)), Paint()..color = c);
    canvas.drawRect(Rect.fromCenter(center: Offset(x, y), width: 7, height: 2.5), Paint()..color = const Color(0xFF5D4037));
  }
}

void _palm(Canvas canvas, Offset base, double height, double lean, double time) {
  final sway = sin(time * 0.6) * 0.03;
  final top = base + Offset((lean + sway) * height, -height);
  final dark = Paint()..color = const Color(0xFF07120A);
  final trunk = Path()
    ..moveTo(base.dx - 9, base.dy)
    ..quadraticBezierTo(base.dx + (top.dx - base.dx) * 0.2, base.dy - height * 0.5, top.dx - 3, top.dy)
    ..lineTo(top.dx + 3, top.dy)
    ..quadraticBezierTo(base.dx + (top.dx - base.dx) * 0.2 + 12, base.dy - height * 0.5, base.dx + 9, base.dy)
    ..close();
  canvas.drawPath(trunk, dark);
  for (var k = 0; k < 7; k++) {
    final a = -pi / 2 + (k - 3) * 0.55 + sway * 3;
    final end = top + Offset(cos(a) * 95, sin(a) * 50 + 30);
    final ctrl = top + Offset(cos(a) * 55, sin(a) * 50 - 25);
    final leaf = Path()
      ..moveTo(top.dx, top.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy - 8, end.dx, end.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy + 8, top.dx, top.dy)
      ..close();
    canvas.drawPath(leaf, dark);
  }
}

/// The round table: wooden rim with a gold inlay and green felt.
void drawRoundTable(Canvas canvas, Offset c, Size size) {
  final felt = Rect.fromCenter(center: c, width: size.width, height: size.height);
  final rim = felt.inflate(14);
  canvas.drawOval(rim.shift(const Offset(0, 10)), Paint()
    ..color = const Color(0x99000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
  canvas.drawOval(rim, Paint()..shader = Gradient.linear(rim.topLeft, rim.bottomRight, const [Color(0xFFB07A44), Color(0xFF6D4524), Color(0xFF3E2410)], const [0, 0.5, 1]));
  canvas.drawOval(rim.deflate(3), Paint()
    ..color = const Color(0x33FFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5);
  canvas.drawOval(felt, Paint()..shader = Gradient.radial(c.translate(0, -size.height * 0.1), size.height * 0.62, const [Color(0xFF4CA35A), Color(0xFF2B6B33), Color(0xFF173F1E)], const [0, 0.65, 1]));
  canvas.drawOval(felt.deflate(12), _goldStroke(felt, 1.6)..color = const Color(0x99E2B84E));
  canvas.save();
  canvas.clipPath(Path()..addOval(felt));
  _batikFill(canvas, felt, 46, const Color(0x0DFFFFFF));
  canvas.restore();
}

/// A dark glass seat panel. [glow] pulses a coloured halo when it's this
/// player's turn or they can be picked.
void drawSeatPanel(Canvas canvas, Rect r, Color accent, {bool glow = false, bool dim = false, double time = 0, double radius = 16}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
  if (glow) {
    final a = 0.55 + 0.45 * sin(time * 5);
    canvas.drawRRect(rr.inflate(3), Paint()
      ..color = accent.withAlpha((200 * a).round())
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
  }
  canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = const Color(0x66000000));
  canvas.drawRRect(rr, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, dim ? const [Color(0xEE3A1F1F), Color(0xEE1E0F0F)] : const [Color(0xEE24341E), Color(0xEE0E1A0C)]));
  // Top sheen.
  canvas.drawRRect(
    RRect.fromRectAndCorners(Rect.fromLTWH(r.left + 2, r.top + 2, r.width - 4, min(18, r.height * 0.3)), topLeft: Radius.circular(radius - 2), topRight: Radius.circular(radius - 2)),
    Paint()..color = const Color(0x14FFFFFF),
  );
  canvas.drawRRect(rr, Paint()
    ..color = glow ? accent : accent.withAlpha(0x77)
    ..style = PaintingStyle.stroke
    ..strokeWidth = glow ? 2.5 : 1.4);
}

/// A round avatar with the player's initial.
void drawAvatar(Canvas canvas, Offset c, double r, Color color, String name, {bool robot = false}) {
  canvas.drawCircle(c, r + 1.5, Paint()..color = const Color(0xAAFFFFFF));
  canvas.drawCircle(c, r, Paint()..shader = Gradient.radial(c.translate(-r * 0.3, -r * 0.3), r * 1.6, [Color.lerp(color, const Color(0xFFFFFFFF), 0.35)!, color, Color.lerp(color, const Color(0xFF000000), 0.35)!], const [0, 0.5, 1]));
  final initial = robot ? '🤖' : (name.isEmpty ? '?' : name.characters0.toUpperCase());
  artText(canvas, initial, c, size: r * 1.05, color: const Color(0xFFFFFFFF), shadow: true);
}

extension on String {
  /// The first character (good enough for names typed on a phone).
  String get characters0 => runes.isEmpty ? '' : String.fromCharCode(runes.first);
}

/// A chunky 3D button.
void drawFancyButton(Canvas canvas, Rect r, String label, Color base, {Color text = const Color(0xFFFFFFFF), bool enabled = true, double size = 20}) {
  final color = enabled ? base : const Color(0xFF4A4A4A);
  final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height * 0.32));
  final dark = Color.lerp(color, const Color(0xFF000000), 0.4)!;
  canvas.drawRRect(rr.shift(const Offset(0, 6)), Paint()..color = const Color(0x66000000));
  canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = dark);
  canvas.drawRRect(rr, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [Color.lerp(color, const Color(0xFFFFFFFF), 0.22)!, color]));
  canvas.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(r.left + 6, r.top + 3, r.width - 12, r.height * 0.36), Radius.circular(r.height * 0.2)),
    Paint()..color = const Color(0x22FFFFFF),
  );
  artText(canvas, label, r.center, size: size, color: enabled ? text : const Color(0xFF9E9E9E), shadow: enabled);
}
