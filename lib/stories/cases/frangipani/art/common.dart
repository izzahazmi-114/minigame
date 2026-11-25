import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';

/// Shared pieces of Villa Kemboja: a 1987 colonial house in a storm, with
/// teak floors, dark wainscot, brass fittings and rain on every window.

const Color kTeak = Color(0xFF7A522F);
const Color kTeakDark = Color(0xFF462C1A);
const Color kTeakDeep = Color(0xFF2A1A10);
const Color kWainscot = Color(0xFF3E2817);
const Color kFloor = Color(0xFF6A4428);
const Color kBrass = Color(0xFFC9A15B);
const Color kBone = Color(0xFFEDE4D3);
const Color kMoon = Color(0xFF7D9CC8);
const Color kCandle = Color(0xFFFFB45A);

Paint fill(Color c) => Paint()..color = c;

Paint stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

Color lighten(Color c, double t) => Color.lerp(c, const Color(0xFFFFFFFF), t)!;
Color darken(Color c, double t) => Color.lerp(c, const Color(0xFF000000), t)!;

/// A stable pseudo-random number in [0, 1) for index [i] (no per-frame
/// Random: the same i always gives the same value).
double hash(int i) {
  final s = sin(i * 12.9898 + 78.233) * 43758.5453;
  return s - s.floorToDouble();
}

/// Lightning strength 0..1, on the house's nine-second storm cycle: a hard
/// flash, a second flicker, and a fading afterglow.
double flash(double t) {
  final p = t % 9.0;
  if (p < 0.09) return 1;
  if (p >= 8.8 && p < 8.85) return 0.7;
  if (p < 0.7) return 0.35 * (1 - (p - 0.09) / 0.61);
  return 0;
}

/// The matrix that maps the unit square onto the quad p0 (top-left), p1
/// (top-right), p2 (bottom-right), p3 (bottom-left): a true perspective.
Float64List quadMatrix(Offset p0, Offset p1, Offset p2, Offset p3) {
  final dx1 = p1.dx - p2.dx, dx2 = p3.dx - p2.dx, dx3 = p0.dx - p1.dx + p2.dx - p3.dx;
  final dy1 = p1.dy - p2.dy, dy2 = p3.dy - p2.dy, dy3 = p0.dy - p1.dy + p2.dy - p3.dy;
  final den = dx1 * dy2 - dx2 * dy1;
  final g = (dx3 * dy2 - dx2 * dy3) / den;
  final h = (dx1 * dy3 - dx3 * dy1) / den;
  final a = p1.dx - p0.dx + g * p1.dx, b = p3.dx - p0.dx + h * p3.dx;
  final d = p1.dy - p0.dy + g * p1.dy, e = p3.dy - p0.dy + h * p3.dy;
  return Float64List.fromList([a, d, 0, g, b, e, 0, h, 0, 0, 1, 0, p0.dx, p0.dy, 0, 1]);
}

/// Draws [draw] (in a [w] x [h] local box) laid flat on the floor quad.
void onFloor(Canvas c, List<Offset> quad, double w, double h, void Function(Canvas c) draw) {
  c.save();
  c.transform(quadMatrix(quad[0], quad[1], quad[2], quad[3]));
  c.scale(1 / w, 1 / h);
  draw(c);
  c.restore();
}

/// Teak boards running away from the viewer to a vanishing point above the
/// skirting, from a cached texture of fixed size.
void perspectiveFloor(Canvas c, Rect v, double top, Color base, String key) {
  const across = 616.0, along = 360.0;
  final floor = Rect.fromLTRB(v.left, top, v.right, v.bottom);
  final vanish = top - 300;
  final k = (top - vanish) / (v.bottom - vanish);
  final halfTop = v.width / 2 + 30;
  final halfBottom = halfTop / k;
  c.save();
  c.clipRect(floor);
  onFloor(c, [Offset(-halfTop, top), Offset(halfTop, top), Offset(halfBottom, v.bottom), Offset(-halfBottom, v.bottom)], across, along, (c) {
    c.rotate(pi / 2);
    woodFloor(c, const Rect.fromLTWH(0, -across, along, across), base, cacheKey: key);
  });
  c.restore();
  // Far boards sink into the shadow of the wall; a soft sheen nearer us.
  c.drawRect(
    floor,
    Paint()
      ..shader = Gradient.linear(
        floor.topCenter,
        floor.bottomCenter,
        const [Color(0xAA000000), Color(0x00000000), Color(0x0FFFE6C0), Color(0x33000000)],
        const [0, 0.28, 0.6, 1],
      ),
  );
}

/// A room shell: a patterned wall, dado rail, panelled wainscot, skirting
/// and a teak floor. Each surface caches under its own key.
void shell(
  Canvas c,
  Rect v,
  String id, {
  double floorY = 120,
  required Color wall,
  WallPattern pattern = WallPattern.plaster,
  bool wainscot = true,
  Color floor = kFloor,
}) {
  wallpaper(c, Rect.fromLTRB(v.left, v.top, v.right, floorY), wall, pattern, cacheKey: 'fh_${id}_wall');
  // Shadow up into the high ceiling, and a cornice.
  final top = Rect.fromLTRB(v.left, v.top, v.right, -300);
  if (top.height > 0) {
    c.drawRect(top, Paint()..shader = Gradient.linear(top.topCenter, top.bottomCenter, const [Color(0xCC000000), Color(0x00000000)]));
  }
  shadedRect(c, Rect.fromLTRB(v.left, -352, v.right, -340), darken(wall, 0.25));
  c.drawRect(Rect.fromLTRB(v.left, -340, v.right, -334), fill(const Color(0x44000000)));
  if (wainscot) {
    wallpaper(c, Rect.fromLTRB(v.left, floorY - 150, v.right, floorY - 14), kWainscot, WallPattern.panels, cacheKey: 'fh_${id}_wainscot');
    c.drawRect(Rect.fromLTRB(v.left, floorY - 162, v.right, floorY - 150), fill(const Color(0x33000000)));
    shadedRect(c, Rect.fromLTRB(v.left, floorY - 160, v.right, floorY - 150), kTeak);
  }
  shadedRect(c, Rect.fromLTRB(v.left, floorY - 16, v.right, floorY), kTeakDark);
  perspectiveFloor(c, v, floorY, floor, 'fh_${id}_floor');
}

/// Light falling off from the room's main source: a faint tint near [at],
/// deepening shadow away from it.
void roomLight(Canvas c, Rect v, Offset at, double radius, {Color tint = const Color(0xFFFFD9A0), double strength = 0.6}) {
  c.drawRect(
    v,
    Paint()
      ..shader = Gradient.radial(
        at,
        radius,
        [tint.withValues(alpha: 0.12), const Color(0x00000000), Color.fromRGBO(0, 0, 0, strength)],
        const [0, 0.45, 1],
      ),
  );
}

/// The last coat over every room: corners fall into shadow, a film grain.
void finish(Canvas c, Rect v) {
  vignette(c, v, strength: 0.5);
  grain(c, v, opacity: 0.05);
}

/// A soft drop shadow behind something hung on the wall.
void wallShadow(Canvas c, Rect r, {double dx = 4, double dy = 6}) {
  c.drawRRect(RRect.fromRectAndRadius(r.shift(Offset(dx, dy)).inflate(1), const Radius.circular(3)), fill(const Color(0x55000000)));
}

/// A brass knob or boss with a highlight.
void brass(Canvas c, Offset at, double r) {
  c.drawCircle(at.translate(1, 1.5), r, fill(const Color(0x66000000)));
  c.drawCircle(
    at,
    r,
    Paint()..shader = Gradient.radial(at.translate(-r * 0.4, -r * 0.4), r * 1.4, const [Color(0xFFF6E1A8), kBrass, Color(0xFF6E5228)], const [0, 0.45, 1]),
  );
}

/// A row of carved beads along the top or bottom edge of furniture.
void carvedEdge(Canvas c, double left, double right, double y, Color wood) {
  final dark = fill(darken(wood, 0.45));
  final lit = fill(lighten(wood, 0.25));
  for (var x = left + 4; x < right - 2; x += 7) {
    c.drawCircle(Offset(x, y + 0.6), 2.4, dark);
    c.drawCircle(Offset(x - 0.6, y - 0.6), 1.3, lit);
  }
}

/// A turned furniture leg.
void leg(Canvas c, double x, double top, double bottom, Color wood, {double w = 7}) {
  shadedRect(c, Rect.fromLTRB(x - w / 2, top, x + w / 2, bottom), wood, light: Alignment.centerLeft);
  final mid = (top + bottom) / 2;
  c.drawOval(Rect.fromCenter(center: Offset(x, mid), width: w + 4, height: 6), fill(darken(wood, 0.2)));
  c.drawOval(Rect.fromCenter(center: Offset(x - 1, mid - 1), width: w, height: 2.5), fill(lighten(wood, 0.2)));
}

/// A panelled teak door in its architrave, with a brass knob and a thin
/// line of cold light underneath.
void door(Canvas c, Rect r, {Color leaf = kTeak, bool knobLeft = false}) {
  shadedRect(c, r.inflate(8), kTeakDeep, radius: 2);
  c.drawRect(r.inflate(2), fill(const Color(0xAA000000)));
  shadedRect(c, r, leaf);
  final mx = r.width * 0.14, gap = r.width * 0.1;
  final pw = (r.width - mx * 2 - gap) / 2;
  final upper = r.height * 0.42, lower = r.height * 0.34;
  for (final col in [0, 1]) {
    final x = r.left + mx + col * (pw + gap);
    for (final p in [Rect.fromLTWH(x, r.top + r.height * 0.08, pw, upper), Rect.fromLTWH(x, r.top + r.height * 0.58, pw, lower)]) {
      if (p.width < 4) continue;
      shadedRect(c, p, darken(leaf, 0.22), light: Alignment.bottomRight);
      c.drawRect(p.deflate(3), stroke(darken(leaf, 0.35), 1));
    }
  }
  final kx = knobLeft ? r.left + 10 : r.right - 10;
  final plate = Rect.fromCenter(center: Offset(kx, r.top + r.height * 0.55), width: 6, height: 20);
  c.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(2)), fill(const Color(0xFF8A6A33)));
  brass(c, plate.center.translate(0, -4), 3.6);
  c.drawCircle(plate.center.translate(0, 5), 1.2, fill(const Color(0xFF1A120A)));
  c.drawRect(Rect.fromLTRB(r.left + 2, r.bottom - 2, r.right - 2, r.bottom), fill(kMoon.withValues(alpha: 0.35)));
}

/// A gilt frame with a picture painted by [picture] inside [r].
void giltFrame(Canvas c, Rect r, void Function(Canvas c, Rect r) picture, {double border = 7}) {
  wallShadow(c, r.inflate(border));
  shadedRect(c, r.inflate(border), const Color(0xFFA27A3A), radius: 2);
  c.drawRect(r.inflate(border - 2), stroke(const Color(0xFFE8C987), 1));
  c.drawRect(r.inflate(2), stroke(const Color(0xFF5A3F18), 2));
  c.save();
  c.clipRect(r);
  picture(c, r);
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0x22FFFFFF), Color(0x00FFFFFF), Color(0x14FFFFFF)], const [0, 0.5, 1]));
  c.restore();
}

/// Night glass: a storm sky, the banyan's dark shape, and lightning.
void _nightGlass(Canvas c, Rect r, double t) {
  final f = flash(t);
  c.drawRect(
    r,
    Paint()
      ..shader = Gradient.linear(r.topCenter, r.bottomCenter, [
        Color.lerp(const Color(0xFF1A2536), const Color(0xFFCADCF0), f)!,
        Color.lerp(const Color(0xFF2E3E52), const Color(0xFF9FB4CC), f)!,
      ]),
  );
  final tree = Path()
    ..moveTo(r.left, r.bottom)
    ..lineTo(r.left, r.bottom - r.height * 0.35)
    ..quadraticBezierTo(r.left + r.width * 0.2, r.bottom - r.height * 0.75, r.left + r.width * 0.55, r.bottom - r.height * 0.55)
    ..quadraticBezierTo(r.left + r.width * 0.85, r.bottom - r.height * 0.7, r.right, r.bottom - r.height * 0.4)
    ..lineTo(r.right, r.bottom)
    ..close();
  c.drawPath(tree, fill(Color.lerp(const Color(0xFF0C1218), const Color(0xFF2A3440), f)!));
}

/// Rain running down glass: streaks that fall with time, and still drops.
void rainOnGlass(Canvas c, Rect r, double t, {double alpha = 0.35}) {
  final streak = stroke(Color.fromRGBO(190, 210, 230, alpha), 1.1);
  for (var i = 0; i < 16; i++) {
    final x = r.left + 3 + hash(i) * (r.width - 6);
    final speed = 120 + hash(i + 40) * 160;
    final len = 8 + hash(i + 80) * 14;
    final y = r.top + ((hash(i + 20) * r.height + t * speed) % (r.height + len)) - len;
    final y0 = max(r.top, y), y1 = min(r.bottom, y + len);
    if (y1 > y0) c.drawLine(Offset(x, y0), Offset(x - 1.5, y1), streak);
  }
  final drop = fill(Color.fromRGBO(210, 225, 240, alpha * 0.9));
  for (var i = 0; i < 12; i++) {
    c.drawCircle(Offset(r.left + hash(i + 200) * r.width, r.top + hash(i + 300) * r.height), 1 + hash(i + 400) * 1.2, drop);
  }
}

/// A teak-framed window on the storm. [open] throws the casements wide and
/// shows louvred shutters folded back against the wall.
void window(Canvas c, Rect r, double t, {bool open = false, int cols = 2, int rows = 3}) {
  wallShadow(c, r.inflate(10), dx: 3, dy: 5);
  shadedRect(c, r.inflate(10), kTeakDark, radius: 2);
  c.drawRect(r.inflate(3), fill(const Color(0xFF120C08)));
  _nightGlass(c, r, t);
  rainOnGlass(c, r, t);
  if (open) {
    // Louvred shutters folded back on each side.
    for (final side in [-1, 1]) {
      final x0 = side < 0 ? r.left - 12 : r.right + 12;
      final w = 30.0 * side;
      final p = Path()
        ..moveTo(x0, r.top - 6)
        ..lineTo(x0 + w, r.top + 4)
        ..lineTo(x0 + w, r.bottom - 4)
        ..lineTo(x0, r.bottom + 6)
        ..close();
      c.drawPath(p, fill(const Color(0xFF5E4026)));
      for (var y = r.top + 6; y < r.bottom - 4; y += 7) {
        c.drawLine(Offset(x0 + 3 * side, y), Offset(x0 + w - 3 * side, y + 2), stroke(const Color(0xFF2E1E12), 1.6));
      }
      c.drawPath(p, stroke(const Color(0xFF2A1A10), 1.5));
    }
  } else {
    final bar = stroke(kTeakDark, 4)..strokeCap = StrokeCap.butt;
    for (var i = 1; i < cols; i++) {
      final x = r.left + r.width * i / cols;
      c.drawLine(Offset(x, r.top), Offset(x, r.bottom), bar);
    }
    for (var i = 1; i < rows; i++) {
      final y = r.top + r.height * i / rows;
      c.drawLine(Offset(r.left, y), Offset(r.right, y), bar);
    }
  }
  // Sill.
  final sill = Rect.fromLTWH(r.left - 16, r.bottom + 8, r.width + 32, 10);
  c.drawRect(sill.shift(const Offset(0, 6)), fill(const Color(0x55000000)));
  shadedRect(c, sill, kTeak);
}

/// Heavy drapes either side of a window, gathered by a tie-back.
void drapes(Canvas c, Rect r, Color cloth, double t) {
  final sway = sin(t * 0.8) * 2;
  for (final side in [-1.0, 1.0]) {
    final edge = side < 0 ? r.left - 4 : r.right + 4;
    final outer = edge + 34 * side;
    final tieY = r.center.dy + 26;
    final p = Path()
      ..moveTo(outer, r.top - 18)
      ..lineTo(edge - 2 * side, r.top - 18)
      ..quadraticBezierTo(edge + 6 * side, tieY - 30, edge + 16 * side + sway, tieY)
      ..quadraticBezierTo(edge + 2 * side, tieY + 40, edge - 4 * side + sway, r.bottom + 38)
      ..lineTo(outer + 4 * side, r.bottom + 38)
      ..close();
    final b = p.getBounds();
    c.drawPath(
      p,
      Paint()
        ..shader = Gradient.linear(b.centerLeft, b.centerRight, [
          darken(cloth, 0.35),
          lighten(cloth, 0.12),
          darken(cloth, 0.2),
          lighten(cloth, 0.06),
          darken(cloth, 0.4),
        ], const [0, 0.25, 0.5, 0.75, 1]),
    );
    c.drawLine(Offset(edge + 10 * side, tieY), Offset(outer, tieY + 2), stroke(kBrass, 3));
  }
  final pelmet = Rect.fromLTWH(r.left - 44, r.top - 30, r.width + 88, 16);
  c.drawRect(pelmet.shift(const Offset(0, 5)), fill(const Color(0x55000000)));
  shadedRect(c, pelmet, darken(cloth, 0.15), radius: 3);
  carvedEdge(c, pelmet.left, pelmet.right, pelmet.bottom - 2, darken(cloth, 0.1));
}

/// Moonlight from a window, drawn above the darkness: the glass glows
/// faintly, rain shows on it, and a pale shaft reaches the floor.
void windowGlow(Canvas c, Rect r, double t, {double floorY = 120, bool open = false, int cols = 2, int rows = 3, double shaftLean = 70}) {
  final f = flash(t);
  lampGlow(c, r.center, r.longestSide * 0.95, Color.lerp(const Color(0xFF1C2A40), const Color(0xFF8090A8), f)!);
  c.drawRect(r, fill(Color.lerp(const Color(0xFF3C5474), const Color(0xFFD8E6F4), f)!.withValues(alpha: 0.32 + 0.5 * f)));
  rainOnGlass(c, r, t, alpha: 0.45);
  if (!open) {
    final bar = stroke(const Color(0xCC1A120A), 4)..strokeCap = StrokeCap.butt;
    for (var i = 1; i < cols; i++) {
      final x = r.left + r.width * i / cols;
      c.drawLine(Offset(x, r.top), Offset(x, r.bottom), bar);
    }
    for (var i = 1; i < rows; i++) {
      final y = r.top + r.height * i / rows;
      c.drawLine(Offset(r.left, y), Offset(r.right, y), bar);
    }
  }
  final shaft = Path()
    ..moveTo(r.left + 6, floorY + 6)
    ..lineTo(r.right - 6, floorY + 6)
    ..lineTo(r.right + shaftLean + 30, floorY + 200)
    ..lineTo(r.left + shaftLean - 10, floorY + 200)
    ..close();
  windowLight(c, shaft, Color.lerp(const Color(0xFF4A6286), const Color(0xFFB8CCE4), f)!);
}

/// A pale wash over the whole room while the lightning lasts.
void lightningWash(Canvas c, Rect v, double t, {double strength = 0.2}) {
  final f = flash(t);
  if (f <= 0) return;
  c.drawRect(v, fill(const Color(0xFFBFD4E8).withValues(alpha: strength * f)));
}

/// A wax candle in a brass holder standing on [base]; returns the flame's
/// centre for the glow.
Offset candle(Canvas c, Offset base, double t, int i, {double height = 24}) {
  c.drawOval(Rect.fromCenter(center: base, width: 16, height: 5), fill(const Color(0xFF8A6A33)));
  shadedRect(c, Rect.fromCenter(center: base.translate(0, -3), width: 6, height: 6), kBrass);
  final stick = Rect.fromLTWH(base.dx - 3, base.dy - 5 - height, 6, height);
  shadedRect(c, stick, const Color(0xFFEDE4D3), light: Alignment.centerLeft);
  c.drawOval(Rect.fromLTWH(stick.left + 3, stick.top + 2, 3, 7), fill(const Color(0xFFF8F2E6)));
  final flame = Offset(base.dx + sin(t * 7 + i) * 0.8, stick.top - 6);
  final h = 9 + sin(t * 9 + i * 1.7) * 1.4;
  final p = Path()
    ..moveTo(flame.dx, flame.dy - h / 2 - 2)
    ..quadraticBezierTo(flame.dx + 4, flame.dy + 1, flame.dx, flame.dy + h / 2)
    ..quadraticBezierTo(flame.dx - 4, flame.dy + 1, flame.dx, flame.dy - h / 2 - 2);
  c.drawPath(p, Paint()..shader = Gradient.radial(flame.translate(0, 2), h, const [Color(0xFFFFFBE8), Color(0xFFFFC46B), Color(0xFFE0702A)], const [0, 0.4, 1]));
  c.drawLine(Offset(base.dx, stick.top), Offset(base.dx, stick.top - 2), stroke(const Color(0xFF221810), 1));
  return flame;
}

/// The candle flame's light, above the darkness.
void candleGlow(Canvas c, Offset flame, double t, int i, {double radius = 80, Color color = kCandle}) {
  final k = 0.94 + 0.06 * sin(t * 11 + i * 2.1);
  lampGlow(c, flame, radius * k, color);
  c.drawOval(Rect.fromCenter(center: flame, width: 5, height: 9), fill(const Color(0xDDFFF2C8)));
}

/// A five-petalled frangipani flower: cream petals with a yellow heart.
void frangipaniFlower(Canvas c, Offset at, double size, double turn) {
  for (var k = 0; k < 5; k++) {
    final a = turn + k * 2 * pi / 5;
    final tip = at + Offset(cos(a), sin(a)) * size;
    final p = Path()
      ..moveTo(at.dx, at.dy)
      ..quadraticBezierTo(at.dx + cos(a - 0.7) * size * 0.9, at.dy + sin(a - 0.7) * size * 0.9, tip.dx, tip.dy)
      ..quadraticBezierTo(at.dx + cos(a + 0.5) * size * 0.6, at.dy + sin(a + 0.5) * size * 0.6, at.dx, at.dy);
    c.drawPath(p, fill(const Color(0xFFF7F0E2)));
    c.drawPath(p, stroke(const Color(0x33806040), 0.6));
  }
  c.drawCircle(at, size * 0.32, fill(const Color(0xFFF2C14E)));
}
