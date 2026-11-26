import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';

/// Shared pieces of Residensi Kenanga, a modern KL condo: white-painted
/// concrete, fluorescent tubes, grey floor tiles, shoe racks by the doors,
/// and the city lit up behind every window.

const Color kPaint = Color(0xFFE4DFD4);
const Color kPaintShade = Color(0xFFB8B2A4);
const Color kConcrete = Color(0xFF7A7C7A);
const Color kTile = Color(0xFFB8B4AA);
const Color kSteel = Color(0xFF8A9298);
const Color kTube = Color(0xFFEFF6FF);
const Color kLamp = Color(0xFFFFC27A);
const Color kNight = Color(0xFF1C2440);
const Color kDusk = Color(0xFFE89A6A);
const Color kSkin = Color(0xFFC49A7A);
const Color kSkinDark = Color(0xFF8E6448);
const Color kMyvi = Color(0xFFE8E8E4);
const Color kHonda = Color(0xFF6A7076);
const Color kTape = Color(0xFFE8C832);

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

/// Draws [draw] (in a [w] x [h] local box) mapped onto [quad] (top-left,
/// top-right, bottom-right, bottom-left).
void onQuad(Canvas c, List<Offset> quad, double w, double h, void Function(Canvas c) draw) {
  c.save();
  c.transform(quadMatrix(quad[0], quad[1], quad[2], quad[3]));
  c.scale(1 / w, 1 / h);
  draw(c);
  c.restore();
}

// ------------------------------------------------------------ walls, floor --

/// A painted wall from the top of the view down to [bottom], recorded once
/// under [key], with a skirting board along its foot.
void wall(Canvas c, Rect v, double bottom, String key, {Color base = kPaint, WallPattern pattern = WallPattern.plaster}) {
  final r = Rect.fromLTRB(v.left, v.top, v.right, bottom);
  wallpaper(c, r, base, pattern, cacheKey: key);
  shadedRect(c, Rect.fromLTRB(v.left, bottom - 10, v.right, bottom), darken(base, 0.3), light: Alignment.topCenter);
  c.drawRect(Rect.fromLTRB(v.left, bottom, v.right, bottom + 8), Paint()..shader = Gradient.linear(Offset(0, bottom), Offset(0, bottom + 8), const [Color(0x55000000), Color(0x00000000)]));
}

/// A floor laid flat from [top] to the bottom of the view in perspective:
/// [texture] is recorded once under [key] in a 640 x 400 box (x across the
/// room, y from the back wall towards you) and replayed on the quad.
void floorPlane(Canvas c, Rect v, double top, String key, void Function(Canvas c, Rect r) texture, {double depth = 320}) {
  const tw = 640.0, th = 400.0;
  final floor = Rect.fromLTRB(v.left, top, v.right, v.bottom);
  final vanish = top - depth;
  final k = (top - vanish) / (v.bottom - vanish);
  final halfTop = v.width / 2 + 30;
  final halfBottom = halfTop / k;
  c.save();
  c.clipRect(floor);
  onQuad(c, [Offset(-halfTop, top), Offset(halfTop, top), Offset(halfBottom, v.bottom), Offset(-halfBottom, v.bottom)], tw, th, (c) {
    cachedDrawing(c, const Rect.fromLTWH(0, 0, tw, th), texture, cacheKey: key);
  });
  c.restore();
  c.drawRect(floor, Paint()..shader = Gradient.linear(Offset(0, top), Offset(0, v.bottom), const [Color(0x44000000), Color(0x00000000)], const [0, 0.4]));
}

/// Square floor tiles with grout, each a touch different in tone.
void Function(Canvas, Rect) tiles({Color base = kTile, double size = 64, Color grout = const Color(0x55303030)}) => (cv, r) {
      var i = 0;
      for (var y = 0.0; y < r.height; y += size) {
        for (var x = 0.0; x < r.width; x += size) {
          final tone = (hash(i++) - 0.5) * 0.08;
          cv.drawRect(Rect.fromLTWH(x, y, size, size), fill(tone > 0 ? lighten(base, tone) : darken(base, -tone)));
        }
      }
      final g = stroke(grout, 2);
      for (var x = 0.0; x <= r.width; x += size) {
        cv.drawLine(Offset(x, 0), Offset(x, r.height), g);
      }
      for (var y = 0.0; y <= r.height; y += size) {
        cv.drawLine(Offset(0, y), Offset(r.width, y), g);
      }
      for (var k = 0; k < 24; k++) {
        cv.drawOval(Rect.fromCenter(center: Offset(hash(k + 300) * r.width, hash(k + 400) * r.height), width: 40 + hash(k) * 60, height: 12), fill(const Color(0x10FFFFFF)));
      }
    };

/// Bare car-park concrete: a mottled grey slab with oil stains.
void Function(Canvas, Rect) concrete({Color base = kConcrete}) => (cv, r) {
      cv.drawRect(r, fill(base));
      for (var k = 0; k < 220; k++) {
        final p = Offset(hash(k * 3 + 1) * r.width, hash(k * 3 + 2) * r.height);
        cv.drawCircle(p, 2 + hash(k * 3) * 10, fill((k.isEven ? const Color(0xFF000000) : const Color(0xFFFFFFFF)).withValues(alpha: 0.05)));
      }
      for (var k = 0; k < 10; k++) {
        cv.drawOval(Rect.fromCenter(center: Offset(hash(k + 77) * r.width, hash(k + 99) * r.height), width: 50 + hash(k + 5) * 70, height: 18 + hash(k + 6) * 16), fill(const Color(0x22000000)));
      }
      final joint = stroke(const Color(0x33000000), 2);
      for (var x = 0.0; x < r.width; x += 160) {
        cv.drawLine(Offset(x, 0), Offset(x, r.height), joint);
      }
    };

/// Office carpet tiles: a fine weave, the tiles laid in alternating grain.
void Function(Canvas, Rect) carpet({Color base = const Color(0xFF4A5058)}) => (cv, r) {
      const s = 80.0;
      var i = 0;
      for (var y = 0.0; y < r.height; y += s) {
        for (var x = 0.0; x < r.width; x += s) {
          final t = Rect.fromLTWH(x, y, s, s);
          cv.drawRect(t, fill((i++).isEven ? base : lighten(base, 0.05)));
          final dark = stroke(darken(base, 0.2).withValues(alpha: 0.4), 1);
          for (var k = 4.0; k < s; k += 6) {
            if (i.isEven) {
              cv.drawLine(Offset(x + k, y), Offset(x + k, y + s), dark);
            } else {
              cv.drawLine(Offset(x, y + k), Offset(x + s, y + k), dark);
            }
          }
        }
      }
    };

/// Light falling off from the room's main source: a faint tint near [at],
/// deepening shadow away from it.
void roomLight(Canvas c, Rect v, Offset at, double radius, {Color tint = kLamp, double strength = 0.5}) {
  c.drawRect(v, Paint()..shader = Gradient.radial(at, radius, [tint.withValues(alpha: 0.12), const Color(0x00000000), Color.fromRGBO(0, 0, 0, strength)], const [0, 0.5, 1]));
}

/// The last coat over every room: corners fall into shadow, a film grain.
void finish(Canvas c, Rect v, {double strength = 0.45}) {
  vignette(c, v, strength: strength);
  grain(c, v, opacity: 0.05);
}

// ---------------------------------------------------------------- the city --

/// Kuala Lumpur through glass in [r]: a sky from [top] colour down to
/// [low], a ragged line of towers with lit windows, and the odd aircraft
/// light blinking with time. Recorded once under [key].
void cityView(Canvas c, Rect r, double t, String key, {Color top = kNight, Color low = const Color(0xFF3A3A5A), double towerTone = 0.0}) {
  cachedDrawing(c, r, (cv, rect) {
    cv.drawRect(rect, Paint()..shader = Gradient.linear(rect.topCenter, rect.bottomCenter, [top, low]));
    final seed = key.length * 13;
    var x = -6.0;
    var i = 0;
    while (x < rect.width) {
      final w = 14 + hash(seed + i) * 26;
      final h = rect.height * (0.25 + hash(seed + i + 50) * 0.6);
      final tower = Rect.fromLTWH(x, rect.height - h, w, h);
      final col = Color.lerp(const Color(0xFF14182A), const Color(0xFF3A3E52), towerTone + hash(seed + i + 9) * 0.3)!;
      cv.drawRect(tower, fill(col));
      for (var wy = tower.top + 4; wy < rect.height - 2; wy += 6) {
        for (var wx = tower.left + 3; wx < tower.right - 3; wx += 5) {
          if (hash((wx * 7 + wy * 13).toInt() + seed) > 0.62) cv.drawRect(Rect.fromLTWH(wx, wy, 2.4, 2.6), fill(const Color(0xCCFFE2A0)));
        }
      }
      x += w + 2 + hash(seed + i + 3) * 8;
      i++;
    }
  }, cacheKey: key);
  // An aircraft-warning light on the tallest roof.
  final on = (t * 0.8) % 1.0 < 0.5;
  if (on) c.drawCircle(Offset(r.left + r.width * 0.62, r.top + r.height * 0.2), 1.6, fill(const Color(0xFFFF4A3A)));
}

/// A window in [r]: an aluminium frame, the city behind, and a mullion down
/// the middle.
void cityWindow(Canvas c, Rect r, double t, String key, {Color top = kNight, Color low = const Color(0xFF3A3A5A), bool mullion = true}) {
  shadedRect(c, r.inflate(5), const Color(0xFFC8CCD0), radius: 2);
  cityView(c, r, t, key, top: top, low: low);
  c.drawLine(r.topLeft.translate(8, 6), Offset(r.left + r.width * 0.4, r.bottom - 6), stroke(const Color(0x14FFFFFF), 10));
  if (mullion) c.drawRect(Rect.fromCenter(center: r.center, width: 4, height: r.height), fill(const Color(0xFFB8BCC0)));
  c.drawRect(r, stroke(const Color(0x88505860), 1.5));
}

// --------------------------------------------------------------- fittings --

/// A ceiling fluorescent tube in its batten at [r].
void tube(Canvas c, Rect r, {bool lit = true}) {
  shadedRect(c, r.inflate(3), const Color(0xFFD8DCDE), radius: 2);
  c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.height / 2)), fill(lit ? kTube : const Color(0xFF8A9096)));
  if (lit) lampGlow(c, r.center, r.width * 1.1, const Color(0xFFDDEEFF));
}

/// A flush door in [r], with a lever handle, a steel kick plate and an
/// optional unit number plate.
void door(Canvas c, Rect r, {Color leaf = const Color(0xFF8A6448), String? number, bool handleLeft = false}) {
  shadedRect(c, r.inflate(4), const Color(0xFFCFC8BA));
  shadedRect(c, r, leaf, light: Alignment.topLeft);
  c.drawRect(Rect.fromLTWH(r.left + 3, r.bottom - r.height * 0.1, r.width - 6, r.height * 0.08), fill(darken(kSteel, 0.1)));
  final hx = handleLeft ? r.left + r.width * 0.14 : r.right - r.width * 0.14;
  final hy = r.top + r.height * 0.52;
  c.drawLine(Offset(hx, hy), Offset(hx + (handleLeft ? 1 : -1) * r.width * 0.18, hy), stroke(const Color(0xFFD8DCDE), 3));
  c.drawCircle(Offset(hx, hy), 3, fill(const Color(0xFFB8BCC0)));
  if (number != null) {
    final plate = Rect.fromCenter(center: Offset(r.center.dx, r.top + r.height * 0.18), width: r.width * 0.42, height: max(8, r.height * 0.08));
    c.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(2)), fill(const Color(0xFFE8E4D8)));
    typeLines(c, plate.deflate(2), color: const Color(0xFF3A3A40), step: plate.height, weight: max(1.2, plate.height * 0.3));
  }
  c.drawCircle(Offset(r.center.dx, r.top + r.height * 0.32), 1.6, fill(const Color(0xFF2A2A2A)));
}

/// A plain shelf with a shadow under it, [r] being its top board.
void shelf(Canvas c, Rect r, {Color color = const Color(0xFFD8D0C0)}) {
  c.drawRect(Rect.fromLTRB(r.left, r.bottom, r.right, r.bottom + 6), fill(const Color(0x33000000)));
  shadedRect(c, r, color, light: Alignment.topCenter);
}

/// A row of bottles and boxes standing on y = [base] from [left] to
/// [right], their tones drawn from [palette].
void bottles(Canvas c, double left, double right, double base, int seed, List<Color> palette) {
  var x = left + 3;
  var i = seed;
  while (x < right - 10) {
    final w = 9 + hash(i) * 10, h = 14 + hash(i + 7) * 20;
    final col = palette[i % palette.length];
    final rr = RRect.fromRectAndCorners(Rect.fromLTWH(x, base - h, w, h), topLeft: const Radius.circular(3), topRight: const Radius.circular(3));
    c.drawRRect(rr, Paint()..shader = Gradient.linear(Offset(x, 0), Offset(x + w, 0), [lighten(col, 0.25), darken(col, 0.2)]));
    c.drawRect(Rect.fromLTWH(x + w * 0.3, base - h - 4, w * 0.4, 4), fill(darken(col, 0.3)));
    c.drawRect(Rect.fromLTWH(x + 1, base - h * 0.6, w - 2, h * 0.25), fill(const Color(0x55FFFFFF)));
    x += w + 3;
    i++;
  }
}

/// Lines of small grey "type" across [r]: a page of text seen from afar.
void typeLines(Canvas c, Rect r, {Color color = const Color(0xFF6A6E78), double step = 4, int seed = 0, double weight = 1.4}) {
  final p = stroke(color, weight);
  var i = seed;
  for (var y = r.top + step / 2; y < r.bottom; y += step) {
    final len = r.width * (0.55 + hash(i++) * 0.45);
    c.drawLine(Offset(r.left, y), Offset(r.left + len, y), p);
  }
}

/// A sheet of paper at [r], turned by [turn] radians, with lines of type.
void paper(Canvas c, Rect r, {double turn = 0, Color color = const Color(0xFFF0EAD8), int seed = 0, Color ink = const Color(0xFF5A5E6A)}) {
  c.save();
  c.translate(r.center.dx, r.center.dy);
  c.rotate(turn);
  final local = Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height);
  c.drawRect(local.shift(const Offset(1.5, 2)), fill(const Color(0x55000000)));
  c.drawRect(local, fill(color));
  typeLines(c, local.deflate(min(4, r.width * 0.15)), color: ink, step: 3.5, seed: seed, weight: 1);
  c.restore();
}

/// A potted plant: a pot in [pot], leaves rising above it.
void plant(Canvas c, Rect pot, {Color potColor = const Color(0xFFB0643A), Color leaf = const Color(0xFF3E7A3A), int seed = 0, double height = 60}) {
  contactShadow(c, pot, opacity: 0.4);
  for (var k = 0; k < 9; k++) {
    final a = -pi / 2 + (hash(seed + k) - 0.5) * 2.2;
    final len = height * (0.5 + hash(seed + k + 20) * 0.5);
    final base = Offset(pot.center.dx + (hash(seed + k + 40) - 0.5) * pot.width * 0.4, pot.top + 2);
    final tip = base + Offset(cos(a), sin(a)) * len;
    final mid = Offset.lerp(base, tip, 0.5)! + Offset(-sin(a), cos(a)) * 8;
    final leafPath = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(mid.dx + 6, mid.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(mid.dx - 6, mid.dy, base.dx, base.dy);
    c.drawPath(leafPath, fill(k.isEven ? leaf : lighten(leaf, 0.18)));
  }
  final p = Path()
    ..moveTo(pot.left, pot.top)
    ..lineTo(pot.right, pot.top)
    ..lineTo(pot.right - pot.width * 0.12, pot.bottom)
    ..lineTo(pot.left + pot.width * 0.12, pot.bottom)
    ..close();
  c.drawPath(p, Paint()..shader = Gradient.linear(pot.centerLeft, pot.centerRight, [lighten(potColor, 0.15), darken(potColor, 0.25)]));
  c.drawRect(Rect.fromLTWH(pot.left - 2, pot.top - 3, pot.width + 4, 5), fill(lighten(potColor, 0.1)));
}

/// A blinking LED, above the darkness or on a lit device.
void led(Canvas c, Offset at, Color color, double t, {double rate = 1.3, double phase = 0, double radius = 20}) {
  final on = 0.5 + 0.5 * sin((t * rate + phase) * 2 * pi);
  c.drawCircle(at, 2.2, fill(Color.lerp(darken(color, 0.6), color, on)!));
  if (on > 0.3) lampGlow(c, at, radius * on, color);
}

// ---------------------------------------------------------------- people --

/// A person standing in [r] (head at the top, shoes at the bottom), lit
/// from the left. [tudung] covers the hair with a headscarf.
void standing(Canvas c, Rect r, {required Color top, Color legs = const Color(0xFF2A2E38), Color skin = kSkin, Color hair = const Color(0xFF1A1412), Color? tudung, bool skirt = false}) {
  final w = r.width, h = r.height;
  final cx = r.center.dx;
  final headR = h * 0.075;
  final headC = Offset(cx, r.top + headR + 1);
  contactShadow(c, Rect.fromCenter(center: r.bottomCenter.translate(0, -4), width: w * 0.9, height: 8), opacity: 0.45);
  // Legs.
  final legTop = r.top + h * 0.55;
  if (skirt) {
    c.drawPath(Path()
      ..moveTo(cx - w * 0.2, legTop)
      ..lineTo(cx + w * 0.2, legTop)
      ..lineTo(cx + w * 0.26, r.bottom - h * 0.04)
      ..lineTo(cx - w * 0.26, r.bottom - h * 0.04)
      ..close(), Paint()..shader = Gradient.linear(Offset(cx - w * 0.3, 0), Offset(cx + w * 0.3, 0), [lighten(legs, 0.15), darken(legs, 0.25)]));
  } else {
    for (final s in [-1.0, 1.0]) {
      final leg = Rect.fromLTRB(cx + (s < 0 ? -w * 0.2 : w * 0.02), legTop, cx + (s < 0 ? -w * 0.02 : w * 0.2), r.bottom - h * 0.03);
      c.drawRect(leg, fill(s < 0 ? lighten(legs, 0.08) : darken(legs, 0.12)));
    }
  }
  for (final s in [-1.0, 1.0]) {
    c.drawOval(Rect.fromCenter(center: Offset(cx + s * w * 0.12, r.bottom - h * 0.02), width: w * 0.24, height: h * 0.04), fill(const Color(0xFF1A1A1C)));
  }
  // Body and arms.
  final body = Path()
    ..moveTo(cx - w * 0.26, r.top + h * 0.2)
    ..quadraticBezierTo(cx, r.top + h * 0.16, cx + w * 0.26, r.top + h * 0.2)
    ..lineTo(cx + w * 0.22, legTop + h * 0.02)
    ..lineTo(cx - w * 0.22, legTop + h * 0.02)
    ..close();
  c.drawPath(body, Paint()..shader = Gradient.linear(Offset(cx - w * 0.3, 0), Offset(cx + w * 0.3, 0), [lighten(top, 0.18), darken(top, 0.22)]));
  for (final s in [-1.0, 1.0]) {
    c.drawLine(Offset(cx + s * w * 0.27, r.top + h * 0.23), Offset(cx + s * w * 0.33, r.top + h * 0.5), stroke(s < 0 ? lighten(top, 0.1) : darken(top, 0.2), w * 0.12));
    c.drawCircle(Offset(cx + s * w * 0.33, r.top + h * 0.52), w * 0.06, fill(skin));
  }
  // Head.
  c.drawRect(Rect.fromCenter(center: Offset(cx, r.top + h * 0.17), width: w * 0.12, height: h * 0.05), fill(darken(skin, 0.15)));
  if (tudung != null) {
    c.drawPath(Path()
      ..moveTo(cx - headR * 1.35, headC.dy - headR * 0.2)
      ..quadraticBezierTo(cx, headC.dy - headR * 1.7, cx + headR * 1.35, headC.dy - headR * 0.2)
      ..lineTo(cx + w * 0.3, r.top + h * 0.26)
      ..lineTo(cx - w * 0.3, r.top + h * 0.26)
      ..close(), Paint()..shader = Gradient.linear(Offset(cx - w * 0.3, 0), Offset(cx + w * 0.3, 0), [lighten(tudung, 0.2), darken(tudung, 0.2)]));
    c.drawOval(Rect.fromCenter(center: headC.translate(0, headR * 0.15), width: headR * 1.5, height: headR * 1.75), fill(skin));
  } else {
    c.drawCircle(headC, headR, Paint()..shader = Gradient.linear(headC.translate(-headR, 0), headC.translate(headR, 0), [lighten(skin, 0.1), darken(skin, 0.2)]));
    c.drawArc(Rect.fromCircle(center: headC.translate(0, -headR * 0.15), radius: headR * 1.05), pi, pi, true, fill(hair));
  }
}

// ------------------------------------------------------------------- cars --

/// A small white hatchback seen from the front in [r]: windscreen, round
/// headlamps, a grille and two black tyres.
void hatchFront(Canvas c, Rect r, {Color body = kMyvi, bool lamps = false}) {
  final w = r.width, h = r.height;
  contactShadow(c, Rect.fromLTRB(r.left, r.bottom - 10, r.right, r.bottom + 4), opacity: 0.6);
  for (final x in [r.left + w * 0.06, r.right - w * 0.2]) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, r.bottom - h * 0.22, w * 0.14, h * 0.22), const Radius.circular(4)), fill(const Color(0xFF18181A)));
  }
  final shell = Path()
    ..moveTo(r.left + w * 0.04, r.bottom - h * 0.14)
    ..lineTo(r.left + w * 0.02, r.top + h * 0.5)
    ..quadraticBezierTo(r.left + w * 0.06, r.top + h * 0.42, r.left + w * 0.2, r.top + h * 0.1)
    ..quadraticBezierTo(r.center.dx, r.top - h * 0.02, r.right - w * 0.2, r.top + h * 0.1)
    ..quadraticBezierTo(r.right - w * 0.06, r.top + h * 0.42, r.right - w * 0.02, r.top + h * 0.5)
    ..lineTo(r.right - w * 0.04, r.bottom - h * 0.14)
    ..close();
  c.drawPath(shell, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [lighten(body, 0.1), body, darken(body, 0.25)], const [0, 0.5, 1]));
  final glass = Path()
    ..moveTo(r.left + w * 0.2, r.top + h * 0.42)
    ..lineTo(r.left + w * 0.26, r.top + h * 0.14)
    ..quadraticBezierTo(r.center.dx, r.top + h * 0.06, r.right - w * 0.26, r.top + h * 0.14)
    ..lineTo(r.right - w * 0.2, r.top + h * 0.42)
    ..close();
  c.drawPath(glass, Paint()..shader = Gradient.linear(r.topCenter, Offset(r.center.dx, r.top + h * 0.42), const [Color(0xFF2A3440), Color(0xFF5A6A78)]));
  c.drawLine(Offset(r.left + w * 0.32, r.top + h * 0.16), Offset(r.left + w * 0.4, r.top + h * 0.4), stroke(const Color(0x22FFFFFF), 6));
  for (final s in [-1.0, 1.0]) {
    final lc = Offset(r.center.dx + s * w * 0.32, r.top + h * 0.58);
    c.drawOval(Rect.fromCenter(center: lc, width: w * 0.16, height: h * 0.1), fill(lamps ? const Color(0xFFFFF4D0) : const Color(0xFFC8D0D8)));
    c.drawOval(Rect.fromCenter(center: lc, width: w * 0.16, height: h * 0.1), stroke(const Color(0x66303438), 1));
  }
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(r.center.dx, r.top + h * 0.66), width: w * 0.34, height: h * 0.08), const Radius.circular(3)), fill(const Color(0xFF2A2C30)));
  final plate = Rect.fromCenter(center: Offset(r.center.dx, r.top + h * 0.8), width: w * 0.3, height: h * 0.07);
  c.drawRect(plate, fill(const Color(0xFF101012)));
  typeLines(c, plate.deflate(2), color: const Color(0xFFE8E8E8), step: plate.height, weight: 1.6);
  c.drawRect(Rect.fromLTRB(r.left + w * 0.04, r.bottom - h * 0.16, r.right - w * 0.04, r.bottom - h * 0.12), fill(const Color(0xFF3A3C40)));
}

/// A car-park bay line and a painted lot number on the floor.
void bayLine(Canvas c, Offset from, Offset to) => c.drawLine(from, to, stroke(const Color(0xCCE8E0B8), 4));
