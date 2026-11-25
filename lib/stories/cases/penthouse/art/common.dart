import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';

/// Shared pieces of Menara Seri: night glass over Kuala Lumpur, polished
/// floors that mirror the furniture, warm lamps in cool city light, and the
/// cold fluorescent tubes of the building's back rooms.

const Color kWarm = Color(0xFFFFC27A);
const Color kCity = Color(0xFF6F8FD0);
const Color kFluoro = Color(0xFFDDF0FF);
const Color kSteel = Color(0xFF9AA3AE);
const Color kSkin = Color(0xFFC49A7A);
const Color kSkinDark = Color(0xFF8E6448);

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

// ---------------------------------------------------------------- skyline --

const double _panoW = 1400, _panoH = 600;

/// Where the twin towers' and KL Tower's red beacons sit in the panorama.
const List<Offset> _beacons = [Offset(733, 96), Offset(793, 96), Offset(330, 196)];

/// Kuala Lumpur at night behind glass in [r]: a cached panorama whose
/// ground line sits at y = [base], with the beacons blinking on top.
/// [shift] slides the city sideways (the twin towers sit 63 right of centre,
/// times [scale]).
/// [scale] shrinks the whole city (the cached picture is replayed scaled).
void skyline(Canvas c, Rect r, double t, {double base = 140, double shift = 0, double scale = 1}) {
  c.save();
  c.clipRect(r);
  c.drawRect(r, fill(const Color(0xFF060917)));
  c.translate(r.center.dx + shift, base);
  c.scale(scale);
  const dest = Rect.fromLTWH(-_panoW / 2, -_panoH, _panoW, _panoH);
  cachedDrawing(c, dest, _panorama, cacheKey: 'pf_skyline');
  if ((t * 1.1) % 1 < 0.45) {
    for (final b in _beacons) {
      final p = dest.topLeft + b;
      c.drawCircle(p, 6, fill(const Color(0x55FF3B3B)));
      c.drawCircle(p, 2.4, fill(const Color(0xFFFF5A4D)));
    }
  }
  c.restore();
}

void _panorama(Canvas c, Rect r) {
  final rnd = Random(7);
  final w = r.width, h = r.height;
  c.drawRect(
    r,
    Paint()
      ..shader = Gradient.linear(Offset.zero, Offset(0, h), const [
        Color(0xFF060917),
        Color(0xFF111638),
        Color(0xFF2D2752),
        Color(0xFF5E4058),
      ], const [0, 0.45, 0.8, 1]),
  );
  // A hazy moon and a few stars the city has not drowned out.
  for (var i = 0; i < 40; i++) {
    c.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.4), 0.6 + rnd.nextDouble() * 0.7, fill(Color.fromRGBO(230, 235, 255, 0.25 + rnd.nextDouble() * 0.4)));
  }
  const moon = Offset(1040, 110);
  c.drawCircle(moon, 60, Paint()..shader = Gradient.radial(moon, 60, const [Color(0x44C8D4FF), Color(0x00C8D4FF)]));
  c.drawCircle(moon, 13, fill(const Color(0xFFEDEBDD)));
  c.drawCircle(moon.translate(4, -3), 10, fill(const Color(0xFFF7F5EA)));

  // Far towers in the haze.
  for (var i = 0; i < 70; i++) {
    final tw = 14 + rnd.nextDouble() * 28;
    final th = 50 + rnd.nextDouble() * 170;
    final x = rnd.nextDouble() * w;
    final b = Rect.fromLTWH(x, h - th, tw, th);
    c.drawRect(b, fill(Color.lerp(const Color(0xFF1C2147), const Color(0xFF2A2A52), rnd.nextDouble())!));
    for (var y = b.top + 5; y < b.bottom - 3; y += 8) {
      for (var wx = b.left + 3; wx < b.right - 3; wx += 6) {
        if (rnd.nextDouble() < 0.25) c.drawRect(Rect.fromLTWH(wx, y, 2, 3), fill(const Color(0x66FFD08A)));
      }
    }
  }
  // KL Tower: a slim shaft, the pod and its mast.
  const kx = 330.0;
  c.drawPath(
    Path()
      ..moveTo(kx - 9, h)
      ..lineTo(kx - 4, h - 330)
      ..lineTo(kx + 4, h - 330)
      ..lineTo(kx + 9, h)
      ..close(),
    Paint()..shader = Gradient.linear(Offset(kx - 9, 0), Offset(kx + 9, 0), const [Color(0xFF8E9CC8), Color(0xFF3A4570)]),
  );
  c.drawOval(Rect.fromCenter(center: Offset(kx, h - 340), width: 40, height: 20), fill(const Color(0xFF6A78A8)));
  c.drawOval(Rect.fromCenter(center: Offset(kx, h - 343), width: 34, height: 8), fill(const Color(0xFFBFE3FF)));
  c.drawRect(Rect.fromLTWH(kx - 1.5, h - 404, 3, 56), fill(const Color(0xFF9AA8D0)));
  c.drawCircle(Offset(kx, h - 343), 40, Paint()..shader = Gradient.radial(Offset(kx, h - 343), 40, const [Color(0x3380C0FF), Color(0x0080C0FF)]));

  // The Petronas Twin Towers: stepped, silver, lit from below.
  const tx = [733.0, 793.0];
  c.drawCircle(Offset(763, h - 230), 220, Paint()..shader = Gradient.radial(Offset(763, h - 230), 220, const [Color(0x40B8C8FF), Color(0x00B8C8FF)]));
  for (final cx in tx) {
    const steps = [(0.0, 17.0), (300.0, 14.0), (360.0, 11.0), (400.0, 8.0), (430.0, 5.0)];
    for (var s = 0; s < steps.length; s++) {
      final (y0, half) = steps[s];
      final y1 = s + 1 < steps.length ? steps[s + 1].$1 : 455.0;
      final b = Rect.fromLTRB(cx - half, h - y1, cx + half, h - y0);
      c.drawRect(b, Paint()..shader = Gradient.linear(b.centerLeft, b.centerRight, const [Color(0xFFE6EEFF), Color(0xFFAEBCE0), Color(0xFF55618C)], const [0, 0.45, 1]));
      for (var y = b.top + 4; y < b.bottom; y += 6) {
        c.drawLine(Offset(b.left, y), Offset(b.right, y), fill(const Color(0x33212A50)));
      }
      c.drawLine(Offset(cx, b.top), Offset(cx, b.bottom), stroke(const Color(0x55FFFFFF), 1));
    }
    c.drawPath(
      Path()
        ..moveTo(cx - 3, h - 455)
        ..lineTo(cx, h - 504)
        ..lineTo(cx + 3, h - 455)
        ..close(),
      fill(const Color(0xFFDDE6FF)),
    );
  }
  // The skybridge and its legs.
  c.drawRect(Rect.fromLTWH(745, h - 245, 36, 6), fill(const Color(0xFFCFDAF5)));
  c.drawLine(Offset(752, h - 239), Offset(763, h - 205), stroke(const Color(0xAACFDAF5), 2));
  c.drawLine(Offset(774, h - 239), Offset(763, h - 205), stroke(const Color(0xAACFDAF5), 2));

  // Near towers, kept low where they would hide the twins.
  for (var i = 0; i < 30; i++) {
    final tw = 32 + rnd.nextDouble() * 36;
    var th = 110 + rnd.nextDouble() * 300;
    final x = i * w / 30 + rnd.nextDouble() * 18 - 9;
    if (x + tw > 680 && x < 850) th = min(th, 150);
    if (x + tw > 300 && x < 362) th = min(th, 170);
    final b = Rect.fromLTWH(x, h - th, tw, th);
    final tone = rnd.nextDouble();
    c.drawRect(b, Paint()..shader = Gradient.linear(b.centerLeft, b.centerRight, [Color.lerp(const Color(0xFF1A2042), const Color(0xFF262B52), tone)!, Color.lerp(const Color(0xFF0C0F22), const Color(0xFF141834), tone)!]));
    final warm = rnd.nextDouble() < 0.7;
    for (var y = b.top + 7; y < b.bottom - 4; y += 9) {
      for (var wx = b.left + 4; wx < b.right - 5; wx += 7) {
        final p = rnd.nextDouble();
        if (p < 0.38) {
          c.drawRect(Rect.fromLTWH(wx, y, 3.5, 4.5), fill(warm ? const Color(0xD9FFD58A) : const Color(0xCCD6E8FF)));
        } else if (p < 0.5) {
          c.drawRect(Rect.fromLTWH(wx, y, 3.5, 4.5), fill(const Color(0x33FFD58A)));
        }
      }
    }
    // Some crowns carry a band of coloured LED light.
    if (rnd.nextDouble() < 0.3) {
      final col = [const Color(0xFF3FD0FF), const Color(0xFFFF5AB4), const Color(0xFF6CFFB0)][rnd.nextInt(3)];
      c.drawRect(Rect.fromLTWH(b.left, b.top, b.width, 3), fill(col));
      c.drawRect(Rect.fromLTWH(b.left - 4, b.top - 6, b.width + 8, 14), fill(col.withValues(alpha: 0.18)));
    }
    if (rnd.nextDouble() < 0.4) c.drawCircle(Offset(b.center.dx, b.top - 2), 1.6, fill(const Color(0xAAFF5A4D)));
  }
  // City glow at the horizon and the streets far below.
  final haze = Rect.fromLTWH(0, h - 120, w, 120);
  c.drawRect(haze, Paint()..shader = Gradient.linear(haze.topCenter, haze.bottomCenter, const [Color(0x00FF9A50), Color(0x55FF9A50)]));
  for (var i = 0; i < 120; i++) {
    c.drawCircle(Offset(rnd.nextDouble() * w, h - rnd.nextDouble() * 14), 1 + rnd.nextDouble(), fill(rnd.nextBool() ? const Color(0xCCFFE2A8) : const Color(0xCCFF6A5A)));
  }
}

/// The look of glass over whatever is behind it: a cool tint and two
/// diagonal streaks of reflected room light.
void glassSheen(Canvas c, Rect r, {double strength = 1}) {
  c.save();
  c.clipRect(r);
  c.drawRect(r, fill(Color.fromRGBO(40, 70, 120, 0.10 * strength)));
  for (final (a, b) in [(0.08, 0.2), (0.5, 0.56)]) {
    final p = Path()
      ..moveTo(r.left + r.width * a + r.height * 0.3, r.top)
      ..lineTo(r.left + r.width * b + r.height * 0.3, r.top)
      ..lineTo(r.left + r.width * b, r.bottom)
      ..lineTo(r.left + r.width * a, r.bottom)
      ..close();
    c.drawPath(p, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [Color.fromRGBO(255, 255, 255, 0.10 * strength), Color.fromRGBO(255, 255, 255, 0.02 * strength)]));
  }
  c.restore();
}

/// A slim aluminium mullion or frame bar.
void mullion(Canvas c, Rect r) {
  shadedRect(c, r, const Color(0xFF3A4152), light: Alignment.centerLeft);
  c.drawLine(Offset(r.left + 1.5, r.top), Offset(r.left + 1.5, r.bottom), stroke(const Color(0x55BFD0F0), 1));
}

// ----------------------------------------------------------------- floors --

/// Large polished tiles running back to a vanishing point above [top], with
/// a soft sheen. Drawn from lines each frame: cheap, and no randomness.
void stoneFloor(Canvas c, Rect v, double top, Color base, {double tile = 110, double vx = 0, double depth = 340}) {
  final f = Rect.fromLTRB(v.left, top, v.right, v.bottom);
  c.drawRect(
    f,
    Paint()
      ..shader = Gradient.linear(f.topCenter, f.bottomCenter, [darken(base, 0.35), lighten(base, 0.04), darken(base, 0.15)], const [0, 0.45, 1]),
  );
  c.save();
  c.clipRect(f);
  final vp = Offset(vx, top - depth);
  final joint = stroke(const Color(0x48000000), 1.2);
  final lit = stroke(const Color(0x14FFFFFF), 1);
  final kTop = depth / (v.bottom - vp.dy);
  for (var i = -10; i <= 10; i++) {
    final xb = vx + i * tile;
    final xt = vx + i * tile * kTop;
    c.drawLine(Offset(xt, top), Offset(xb, v.bottom), joint);
    c.drawLine(Offset(xt + 1, top), Offset(xb + 1.5, v.bottom), lit);
  }
  for (var n = 0; n < 12; n++) {
    final k = 1 / (1 - n * 0.16);
    if (k <= 0) break;
    final y = top + depth * (k - 1);
    if (y > v.bottom) break;
    c.drawLine(Offset(v.left, y), Offset(v.right, y), joint);
    c.drawLine(Offset(v.left, y + 1), Offset(v.right, y + 1), lit);
  }
  // Faint veins in the stone.
  for (var i = 0; i < 9; i++) {
    final x = v.left + hash(i + 900) * v.width;
    final y = top + 20 + hash(i + 910) * (v.bottom - top - 40);
    c.drawPath(
      Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + 30, y + 6, x + 60 + hash(i) * 40, y - 4 + hash(i + 3) * 10),
      stroke(const Color(0x10FFFFFF), 1),
    );
  }
  c.restore();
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

/// Boards laid flat from [top] to the bottom of the view in perspective,
/// from a cached texture of fixed size.
void boardFloor(Canvas c, Rect v, double top, Color base, String key, {bool across = false}) {
  const tw = 616.0, th = 360.0;
  final floor = Rect.fromLTRB(v.left, top, v.right, v.bottom);
  final vanish = top - 320;
  final k = (top - vanish) / (v.bottom - vanish);
  final halfTop = v.width / 2 + 40;
  final halfBottom = halfTop / k;
  c.save();
  c.clipRect(floor);
  c.transform(quadMatrix(Offset(-halfTop, top), Offset(halfTop, top), Offset(halfBottom, v.bottom), Offset(-halfBottom, v.bottom)));
  c.scale(1 / tw, 1 / th);
  if (across) {
    woodFloor(c, const Rect.fromLTWH(0, 0, tw, th), base, cacheKey: key);
  } else {
    c.rotate(pi / 2);
    woodFloor(c, const Rect.fromLTWH(0, -tw, th, tw), base, cacheKey: key);
  }
  c.restore();
  c.drawRect(
    floor,
    Paint()
      ..shader = Gradient.linear(floor.topCenter, floor.bottomCenter, const [Color(0x99000000), Color(0x00000000), Color(0x0AFFFFFF), Color(0x33000000)], const [0, 0.3, 0.6, 1]),
  );
}

/// A faint mirror image of [draw] in a polished floor below [baseY]: about
/// 15% strong, fading out over [depth].
void floorReflection(Canvas c, Rect bounds, double baseY, void Function(Canvas c) draw, {double depth = 70, double opacity = 0.15}) {
  final area = Rect.fromLTRB(bounds.left - 6, baseY, bounds.right + 6, baseY + depth);
  c.saveLayer(area, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
  c.save();
  c.translate(0, baseY * 2);
  c.scale(1, -1);
  draw(c);
  c.restore();
  c.drawRect(
    area,
    Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = Gradient.linear(area.topCenter, area.bottomCenter, const [Color(0xFFFFFFFF), Color(0x00FFFFFF)]),
  );
  c.restore();
}

/// A skirting strip where a wall meets the floor.
void skirting(Canvas c, Rect v, double y, Color color) {
  shadedRect(c, Rect.fromLTRB(v.left, y - 8, v.right, y), color);
  c.drawRect(Rect.fromLTRB(v.left, y, v.right, y + 6), Paint()..shader = Gradient.linear(Offset(0, y), Offset(0, y + 6), const [Color(0x55000000), Color(0x00000000)]));
}

// ------------------------------------------------------------------ light --

/// Cool ambient falling off from [at], with deeper shade at the edges.
void roomLight(Canvas c, Rect v, Offset at, double radius, {Color tint = kCity, double strength = 0.55}) {
  c.drawRect(
    v,
    Paint()
      ..shader = Gradient.radial(at, radius, [tint.withValues(alpha: 0.10), const Color(0x00000000), Color.fromRGBO(0, 0, 0, strength)], const [0, 0.5, 1]),
  );
}

/// A ceiling fluorescent fitting in [r], lit, with its cold light below.
void fluorescent(Canvas c, Rect r, {double flicker = 1}) {
  shadedRect(c, r.inflate(3), const Color(0xFF8A9098), radius: 2);
  c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.height / 2)), fill(Color.lerp(const Color(0xFF9AA4AE), const Color(0xFFF6FBFF), flicker)!));
  c.drawRect(Rect.fromLTWH(r.left + 4, r.top + 1, r.width - 8, 1.5), fill(const Color(0xCCFFFFFF)));
  lampGlow(c, r.center, r.width * 0.9 * (0.6 + 0.4 * flicker), kFluoro);
}

/// A downlight cone from a ceiling spot at [at] onto a floor at [floorY].
void downlight(Canvas c, Offset at, double floorY, {Color color = kWarm, double spread = 60}) {
  c.drawCircle(at, 4, fill(lighten(color, 0.7)));
  final cone = Path()
    ..moveTo(at.dx - 5, at.dy)
    ..lineTo(at.dx + 5, at.dy)
    ..lineTo(at.dx + spread, floorY)
    ..lineTo(at.dx - spread, floorY)
    ..close();
  windowLight(c, cone, color);
  c.drawOval(Rect.fromCenter(center: Offset(at.dx, floorY), width: spread * 2.6, height: 34), Paint()..shader = Gradient.radial(Offset(at.dx, floorY), spread * 1.3, [color.withValues(alpha: 0.28), color.withValues(alpha: 0)]));
}

/// A lit screen in [r] with light spilling around it.
void glowScreen(Canvas c, Rect r, Color color, {double radius = 2, double spill = 1}) {
  lampGlow(c, r.center, r.longestSide * 0.8 * spill, color);
  c.drawRRect(
    RRect.fromRectAndRadius(r, Radius.circular(radius)),
    Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, [lighten(color, 0.25), color, darken(color, 0.25)], const [0, 0.5, 1]),
  );
}

/// The last coat over every room: corners into shadow, a film grain.
void finish(Canvas c, Rect v, {double strength = 0.5}) {
  vignette(c, v, strength: strength);
  grain(c, v, opacity: 0.05);
}

// ----------------------------------------------------------------- people --

/// A person standing in [r] (head at the top, shoes at the bottom), lit
/// from the left.
void standing(Canvas c, Rect r, {required Color suit, Color shirt = const Color(0xFFE8E4DC), Color skin = kSkin, Color hair = const Color(0xFF1A1412), Color? legs}) {
  final cx = r.center.dx, w = r.width, h = r.height;
  final head = h * 0.1;
  final shoulders = r.top + head * 2.2;
  contactShadow(c, Rect.fromLTRB(r.left - 4, r.bottom - 10, r.right + 4, r.bottom), opacity: 0.5);
  // Legs and shoes.
  final legCol = legs ?? darken(suit, 0.15);
  for (final s in [-1.0, 1.0]) {
    shadedRect(c, Rect.fromLTRB(cx + s * w * 0.06 - (s < 0 ? w * 0.2 : 0), r.top + h * 0.56, cx + s * w * 0.06 + (s > 0 ? w * 0.2 : 0), r.bottom - 4), legCol, light: Alignment.centerLeft);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(cx + (s < 0 ? -w * 0.32 : w * 0.04), r.bottom - 6, cx + (s < 0 ? -w * 0.04 : w * 0.32), r.bottom), const Radius.circular(3)), fill(const Color(0xFF0E0C0C)));
  }
  // Torso: a jacket over a shirt.
  final torso = Path()
    ..moveTo(cx - w * 0.42, shoulders + 6)
    ..quadraticBezierTo(cx - w * 0.44, shoulders, cx - w * 0.2, shoulders - 2)
    ..lineTo(cx + w * 0.2, shoulders - 2)
    ..quadraticBezierTo(cx + w * 0.44, shoulders, cx + w * 0.42, shoulders + 6)
    ..lineTo(cx + w * 0.34, r.top + h * 0.6)
    ..lineTo(cx - w * 0.34, r.top + h * 0.6)
    ..close();
  final tb = torso.getBounds();
  c.drawPath(torso, Paint()..shader = Gradient.linear(tb.centerLeft, tb.centerRight, [lighten(suit, 0.18), suit, darken(suit, 0.35)], const [0, 0.5, 1]));
  c.drawPath(
    Path()
      ..moveTo(cx - w * 0.12, shoulders - 2)
      ..lineTo(cx, shoulders + h * 0.16)
      ..lineTo(cx + w * 0.12, shoulders - 2)
      ..close(),
    fill(shirt),
  );
  // Neck and head, with hair and a hint of a face turned to the light.
  c.drawRect(Rect.fromCenter(center: Offset(cx, shoulders - 4), width: w * 0.2, height: 8), fill(darken(skin, 0.15)));
  final face = Rect.fromCenter(center: Offset(cx, r.top + head), width: head * 1.6, height: head * 2);
  c.drawOval(face, Paint()..shader = Gradient.radial(face.center.translate(-head * 0.4, -head * 0.3), head * 1.6, [lighten(skin, 0.15), darken(skin, 0.25)]));
  c.drawPath(
    Path()
      ..addArc(face.inflate(1.5), pi * 1.02, pi * 0.98)
      ..close(),
    fill(hair),
  );
}

/// A person seated, seen from the front from the waist up: head centre
/// [at], scale [s] (1 is about a 10-unit head).
void seated(Canvas c, Offset at, double s, {required Color top, Color skin = kSkin, Color hair = const Color(0xFF1A1412), bool longHair = false}) {
  final head = 10 * s;
  if (longHair) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(0, head * 0.8), width: head * 2.4, height: head * 3), Radius.circular(head)), fill(hair));
  }
  final body = Path()
    ..moveTo(at.dx - head * 2.2, at.dy + head * 5)
    ..quadraticBezierTo(at.dx - head * 2.3, at.dy + head * 1.6, at.dx - head * 0.8, at.dy + head * 1.4)
    ..lineTo(at.dx + head * 0.8, at.dy + head * 1.4)
    ..quadraticBezierTo(at.dx + head * 2.3, at.dy + head * 1.6, at.dx + head * 2.2, at.dy + head * 5)
    ..close();
  final b = body.getBounds();
  c.drawPath(body, Paint()..shader = Gradient.linear(b.centerLeft, b.centerRight, [lighten(top, 0.2), top, darken(top, 0.35)], const [0, 0.5, 1]));
  c.drawRect(Rect.fromCenter(center: at.translate(0, head * 1.1), width: head * 0.7, height: head * 0.8), fill(darken(skin, 0.2)));
  final face = Rect.fromCenter(center: at, width: head * 1.6, height: head * 2);
  c.drawOval(face, Paint()..shader = Gradient.radial(face.center.translate(-head * 0.4, -head * 0.3), head * 1.6, [lighten(skin, 0.12), darken(skin, 0.25)]));
  c.drawPath(Path()..addArc(face.inflate(1.2), pi * 1.05, pi * 0.9), fill(hair));
}

// ----------------------------------------------------------------- digits --

const Map<String, String> _segments = {
  '0': 'abcdef', '1': 'bc', '2': 'abged', '3': 'abgcd', '4': 'fgbc', '5': 'afgcd',
  '6': 'afgedc', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg', 'C': 'afed', '-': 'g',
};

/// Seven-segment characters across [r], one cell per character.
void segments(Canvas c, String text, Rect r, Color on, {double gap = 0.25}) {
  final cw = r.width / (text.length + gap * (text.length - 1));
  final t = max(1.5, cw * 0.18);
  final p = fill(on);
  for (var i = 0; i < text.length; i++) {
    final x = r.left + i * cw * (1 + gap);
    final segs = _segments[text[i]] ?? '';
    final top = r.top, mid = r.center.dy, bot = r.bottom;
    for (final s in segs.split('')) {
      final seg = switch (s) {
        'a' => Rect.fromLTRB(x + t, top, x + cw - t, top + t),
        'b' => Rect.fromLTRB(x + cw - t, top + t * 0.5, x + cw, mid),
        'c' => Rect.fromLTRB(x + cw - t, mid, x + cw, bot - t * 0.5),
        'd' => Rect.fromLTRB(x + t, bot - t, x + cw - t, bot),
        'e' => Rect.fromLTRB(x, mid, x + t, bot - t * 0.5),
        'f' => Rect.fromLTRB(x, top + t * 0.5, x + t, mid),
        _ => Rect.fromLTRB(x + t, mid - t / 2, x + cw - t, mid + t / 2),
      };
      c.drawRect(seg, p);
    }
  }
}

/// Lines of small grey "type" across [r]: a page of text seen from afar.
void typeLines(Canvas c, Rect r, {Color color = const Color(0xFF6A6E78), double step = 4, int seed = 0, double weight = 1.4}) {
  var i = 0;
  for (var y = r.top; y < r.bottom - weight / 2; y += step) {
    final len = r.width * (0.55 + 0.45 * hash(seed + i));
    c.drawLine(Offset(r.left, y), Offset(r.left + len, y), stroke(color, weight)..strokeCap = StrokeCap.butt);
    i++;
  }
}
