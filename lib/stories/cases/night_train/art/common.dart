import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';

/// Shared pieces of the Bintang Timur Express: a 1980s sleeper train at
/// night, with varnished panelling, brass fittings, green berth curtains,
/// window blinds over black fields, and the odd kampung light sliding past.

const Color kVarnish = Color(0xFF6E3C1E);
const Color kVarnishDark = Color(0xFF3E200E);
const Color kVarnishDeep = Color(0xFF22120A);
const Color kBrass = Color(0xFFC9A15B);
const Color kCream = Color(0xFFE6DCC4);
const Color kLamp = Color(0xFFFFC27A);
const Color kMoon = Color(0xFF7D9CC8);
const Color kCurtain = Color(0xFF2F5A40);
const Color kNavy = Color(0xFF1E2A48);
const Color kSteel = Color(0xFF8A9298);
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

// ------------------------------------------------------------------ walls --

/// Varnished veneer panelling in [r]: framed panels of figured wood with
/// brass beading, recorded once under [key].
void panelling(Canvas c, Rect r, String key, {Color base = kVarnish, double pitch = 70}) {
  cachedDrawing(c, r, (cv, rect) {
    cv.drawRect(rect, Paint()..shader = Gradient.linear(rect.topCenter, rect.bottomCenter, [lighten(base, 0.05), darken(base, 0.2)]));
    var i = 0;
    for (var x = 4.0; x < rect.width; x += pitch) {
      final p = Rect.fromLTWH(x, 10, pitch - 8, rect.height - 20);
      final tone = (hash(i * 7 + key.length) - 0.5) * 0.16;
      final col = tone > 0 ? lighten(base, tone) : darken(base, -tone);
      cv.drawRect(p, Paint()..shader = Gradient.linear(p.topLeft, p.bottomRight, [lighten(col, 0.1), darken(col, 0.12)]));
      // Figured grain: long wavy lines.
      for (var k = 0; k < 7; k++) {
        final gx = p.left + 4 + hash(i * 31 + k) * (p.width - 8);
        final path = Path()..moveTo(gx, p.top + 2);
        for (var y = p.top + 20; y < p.bottom; y += 20) {
          path.lineTo(gx + sin(y * 0.05 + k + i) * 2.5, y);
        }
        cv.drawPath(path, stroke(darken(col, 0.3).withValues(alpha: 0.35), 0.8));
      }
      cv.drawRect(p, stroke(const Color(0x66000000), 2));
      cv.drawLine(p.topLeft.translate(1, 1), p.topRight.translate(-1, 1), stroke(lighten(base, 0.3).withValues(alpha: 0.4), 1));
      i++;
    }
    // Brass beading along the top and bottom rails.
    for (final y in [4.0, rect.height - 5]) {
      cv.drawRect(Rect.fromLTWH(0, y - 1.5, rect.width, 3), fill(const Color(0xFF9A7A40)));
      cv.drawLine(Offset(0, y - 1), Offset(rect.width, y - 1), stroke(const Color(0x88F6E1A8), 0.8));
    }
  }, cacheKey: key);
}

/// The curved carriage ceiling down to [bottom]: a pale cream vault, ribbed,
/// falling into shadow at the top.
void ceiling(Canvas c, Rect v, double bottom, {Color base = const Color(0xFFB8AC92)}) {
  final r = Rect.fromLTRB(v.left, v.top, v.right, bottom);
  if (r.height <= 0) return;
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [darken(base, 0.75), darken(base, 0.35), base], const [0, 0.55, 1]));
  for (var x = -280.0; x <= 280; x += 70) {
    c.drawLine(Offset(x * 0.7, r.top), Offset(x, bottom), stroke(const Color(0x22000000), 2));
  }
  shadedRect(c, Rect.fromLTRB(v.left, bottom - 8, v.right, bottom), darken(base, 0.2), light: Alignment.topCenter);
  c.drawRect(Rect.fromLTRB(v.left, bottom, v.right, bottom + 5), Paint()..shader = Gradient.linear(Offset(0, bottom), Offset(0, bottom + 5), const [Color(0x66000000), Color(0x00000000)]));
}

/// A skirting kick-plate where the wall meets the floor.
void kickPlate(Canvas c, Rect v, double y, {Color color = const Color(0xFF6A6E72)}) {
  shadedRect(c, Rect.fromLTRB(v.left, y - 12, v.right, y), color, light: Alignment.topCenter);
  c.drawLine(Offset(v.left, y - 11), Offset(v.right, y - 11), stroke(const Color(0x66FFFFFF), 1));
  c.drawRect(Rect.fromLTRB(v.left, y, v.right, y + 8), Paint()..shader = Gradient.linear(Offset(0, y), Offset(0, y + 8), const [Color(0x66000000), Color(0x00000000)]));
}

// ------------------------------------------------------------------ floor --

/// A floor laid flat from [top] to the bottom of the view in perspective:
/// [texture] is recorded once under [key] in a 640 x 400 box (x across the
/// carriage, y from the back wall towards you) and replayed on the quad.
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
  c.drawRect(
    floor,
    Paint()
      ..shader = Gradient.linear(floor.topCenter, floor.bottomCenter, const [Color(0x99000000), Color(0x00000000), Color(0x0AFFFFFF), Color(0x40000000)], const [0, 0.3, 0.6, 1]),
  );
}

/// Grey-green railway lino with a speckle, and an optional carpet runner
/// (a band across the carriage between [runnerTop] and [runnerBottom] in
/// the texture's 400-deep box).
void Function(Canvas, Rect) lino({Color base = const Color(0xFF4E564E), Color? runner, double runnerTop = 120, double runnerBottom = 300}) => (cv, r) {
  cv.drawRect(r, fill(base));
  for (var i = 0; i < 900; i++) {
    cv.drawCircle(Offset(hash(i) * r.width, hash(i + 5000) * r.height), 0.8 + hash(i + 9000) * 1.2, fill((i.isEven ? lighten(base, 0.18) : darken(base, 0.3)).withValues(alpha: 0.5)));
  }
  for (var x = 0.0; x < r.width; x += 80) {
    cv.drawLine(Offset(x, 0), Offset(x, r.height), stroke(const Color(0x33000000), 1));
  }
  if (runner != null) {
    final band = Rect.fromLTRB(0, runnerTop, r.width, runnerBottom);
    cv.drawRect(band, fill(runner));
    // A woven border and a diamond pattern down the middle.
    for (final y in [runnerTop + 8, runnerBottom - 8]) {
      cv.drawLine(Offset(0, y), Offset(r.width, y), stroke(const Color(0xFFC9A15B), 3));
    }
    final dark = fill(darken(runner, 0.3));
    final cy = (runnerTop + runnerBottom) / 2, hh = min(14.0, (runnerBottom - runnerTop) / 2 - 18);
    for (var x = 0.0; x < r.width + 40; x += 40) {
      cv.drawPath(Path()
        ..moveTo(x, cy - hh)
        ..lineTo(x + 14, cy)
        ..lineTo(x, cy + hh)
        ..lineTo(x - 14, cy)
        ..close(), dark);
      cv.drawCircle(Offset(x + 20, cy), 2.5, fill(lighten(runner, 0.2)));
    }
    for (final y in [runnerTop, runnerBottom]) {
      shadedRect(cv, Rect.fromLTWH(0, y - 3, r.width, 6), const Color(0xFFB08A48));
    }
  }
};

/// The cabins' floor: dark lino under a blue-grey carpet (one shared
/// texture for every cabin).
void cabinFloor(Canvas c, Rect v, double top, {double depth = 320}) => floorPlane(c, v, top, 'nt_cabin_floor', _cabinCarpet, depth: depth);

void _cabinCarpet(Canvas cv, Rect r) {
  const base = Color(0xFF2E3650);
  cv.drawRect(r, fill(base));
  for (var i = 0; i < 1400; i++) {
    cv.drawCircle(Offset(hash(i + 11) * r.width, hash(i + 7011) * r.height), 0.7 + hash(i + 3011) * 0.9, fill((i.isEven ? lighten(base, 0.15) : darken(base, 0.35)).withValues(alpha: 0.5)));
  }
  // A small woven fleck in rows.
  for (var y = 10.0; y < r.height; y += 22) {
    for (var x = ((y ~/ 22).isOdd ? 11.0 : 0.0); x < r.width; x += 22) {
      cv.drawCircle(Offset(x, y), 1.6, fill(const Color(0x40C9A15B)));
    }
  }
  cv.drawRect(Rect.fromLTWH(0, 0, r.width, 10), fill(const Color(0x44000000)));
}

/// Ribbed steel chequer plate (the luggage van, the vestibules).
void Function(Canvas, Rect) chequer({Color base = const Color(0xFF5A5E62)}) => (cv, r) {
  cv.drawRect(r, fill(base));
  final hi = stroke(lighten(base, 0.3).withValues(alpha: 0.6), 2.5);
  final lo = stroke(darken(base, 0.4).withValues(alpha: 0.6), 2.5);
  var row = 0;
  for (var y = 8.0; y < r.height; y += 18) {
    for (var x = (row.isEven ? 6.0 : 15.0); x < r.width; x += 18) {
      final a = (row + (x ~/ 18)).isEven;
      final d = a ? const Offset(4, -3) : const Offset(4, 3);
      cv.drawLine(Offset(x, y), Offset(x, y) + d, lo);
      cv.drawLine(Offset(x - 0.6, y - 0.8), Offset(x - 0.6, y - 0.8) + d, hi);
    }
    row++;
  }
  for (var i = 0; i < 40; i++) {
    cv.drawOval(Rect.fromCenter(center: Offset(hash(i + 300) * r.width, hash(i + 400) * r.height), width: 20 + hash(i) * 50, height: 8 + hash(i + 1) * 14), fill(const Color(0x22000000)));
  }
};

/// Worn wooden boards running across (their own cached texture, [key]).
void Function(Canvas, Rect) planks(Color base, String key) => (cv, r) => woodFloor(cv, r, base, cacheKey: key);

// ---------------------------------------------------------------- windows --

/// What you see out of the train at night: a deep blue sky, the moon, a
/// black line of palms and hills, and lights sliding past with time.
void nightGlass(Canvas c, Rect r, double t, {double moonX = 0.72}) {
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)));
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF0A1226), Color(0xFF1C2C4A), Color(0xFF26385A)], const [0, 0.6, 1]));
  // Stars and the moon.
  for (var i = 0; i < 14; i++) {
    c.drawCircle(Offset(r.left + hash(i + 20) * r.width, r.top + hash(i + 40) * r.height * 0.5), 0.7, fill(const Color(0x99E8F0FF)));
  }
  final moon = Offset(r.left + r.width * moonX, r.top + r.height * 0.28);
  c.drawCircle(moon, r.height * 0.1 + 3, fill(const Color(0x33C8D8F0)));
  c.drawCircle(moon, r.height * 0.1, fill(const Color(0xFFE6EEF8)));
  c.drawCircle(moon.translate(r.height * 0.04, -r.height * 0.02), r.height * 0.09, fill(const Color(0xFF2A3C5C)));
  // Far hills drift slowly, near palms rush by.
  final hill = Path()..moveTo(r.left, r.bottom);
  final hs = (t * 6) % 200;
  for (var x = -200.0; x <= r.width + 200; x += 25) {
    final i = ((x + hs) / 25).floor();
    hill.lineTo(r.left + x - hs % 25, r.top + r.height * (0.62 + 0.08 * hash(i.abs() + 600)));
  }
  hill
    ..lineTo(r.right, r.bottom)
    ..close();
  c.drawPath(hill, fill(const Color(0xFF111A2C)));
  final ps = (t * 90) % 90;
  final palm = fill(const Color(0xFF05080F));
  for (var x = -90.0; x < r.width + 90; x += 45) {
    final i = (((x + t * 90) / 45).floor()).abs();
    if (hash(i + 700) < 0.45) continue;
    final px = r.left + x - ps % 45 + hash(i + 710) * 20;
    final base = r.bottom;
    final top = r.top + r.height * (0.5 + 0.15 * hash(i + 720));
    c.drawLine(Offset(px, base), Offset(px + 3, top), stroke(const Color(0xFF05080F), 2.5));
    for (var k = 0; k < 5; k++) {
      final a = -pi / 2 + (k - 2) * 0.7;
      c.drawPath(Path()
        ..moveTo(px + 3, top)
        ..quadraticBezierTo(px + 3 + cos(a) * 12, top + sin(a) * 12 - 4, px + 3 + cos(a) * 20, top + sin(a) * 10 + 8), stroke(const Color(0xFF05080F), 2));
    }
  }
  c.drawRect(Rect.fromLTRB(r.left, r.bottom - r.height * 0.14, r.right, r.bottom), palm);
  // A kampung light or a level crossing, sliding past every few seconds.
  for (var k = 0; k < 2; k++) {
    final period = 3.4 + k * 2.1;
    final p = ((t + k * 1.7) % period) / period;
    final x = r.right + 20 - p * (r.width + 60);
    final y = r.top + r.height * (0.74 + 0.08 * k);
    c.drawCircle(Offset(x, y), 6, fill(Color.fromRGBO(255, 200, 120, 0.25)));
    c.drawCircle(Offset(x, y), 2, fill(k == 0 ? const Color(0xFFFFD890) : const Color(0xFFFF8A60)));
  }
  // Reflections on the glass.
  c.drawPath(Path()
    ..moveTo(r.left + r.width * 0.12, r.top)
    ..lineTo(r.left + r.width * 0.3, r.top)
    ..lineTo(r.left + r.width * 0.1, r.bottom)
    ..lineTo(r.left - r.width * 0.08, r.bottom)
    ..close(), fill(const Color(0x10FFFFFF)));
  c.restore();
}

/// A train window in [r]: a rounded aluminium frame, the night outside, and
/// a pleated blind pulled down over the top [blind] fraction of the glass.
void trainWindow(Canvas c, Rect r, double t, {double blind = 0.35, double moonX = 0.72, Color blindColor = const Color(0xFFD8CCAA)}) {
  final frame = RRect.fromRectAndRadius(r.inflate(9), const Radius.circular(16));
  c.drawRRect(frame.shift(const Offset(3, 5)), fill(const Color(0x66000000)));
  c.drawRRect(frame, Paint()..shader = Gradient.linear(frame.outerRect.topLeft, frame.outerRect.bottomRight, const [Color(0xFFC8CCD0), Color(0xFF6A7076), Color(0xFF9AA0A6)], const [0, 0.6, 1]));
  c.drawRRect(RRect.fromRectAndRadius(r.inflate(2), const Radius.circular(11)), fill(const Color(0xFF0A0C10)));
  nightGlass(c, r, t, moonX: moonX);
  windowBlind(c, r, blind, color: blindColor);
  // Sill.
  final sill = Rect.fromLTWH(r.left - 14, r.bottom + 9, r.width + 28, 9);
  c.drawRect(sill.shift(const Offset(0, 5)), fill(const Color(0x55000000)));
  shadedRect(c, sill, kVarnish, light: Alignment.topCenter);
}

/// A pleated blind over the top [blind] fraction of [r].
void windowBlind(Canvas c, Rect r, double blind, {Color color = const Color(0xFFD8CCAA)}) {
  if (blind <= 0) return;
  final b = Rect.fromLTRB(r.left - 2, r.top - 2, r.right + 2, r.top + r.height * blind);
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(r.inflate(2), const Radius.circular(11)));
  c.drawRect(b, Paint()..shader = Gradient.linear(b.centerLeft, b.centerRight, [darken(color, 0.25), color, darken(color, 0.15)], const [0, 0.45, 1]));
  for (var y = b.top + 5; y < b.bottom - 2; y += 6) {
    c.drawLine(Offset(b.left, y), Offset(b.right, y), stroke(darken(color, 0.3).withValues(alpha: 0.6), 1));
  }
  c.restore();
  shadedRect(c, Rect.fromLTRB(b.left, b.bottom - 5, b.right, b.bottom), darken(color, 0.35), light: Alignment.topCenter);
  c.drawLine(Offset(r.center.dx, b.bottom), Offset(r.center.dx, b.bottom + 10), stroke(const Color(0xFF5A4A30), 1.4));
  c.drawCircle(Offset(r.center.dx, b.bottom + 12), 3, fill(const Color(0xFF8A6A33)));
}

/// Moonlight from a train window, drawn above the darkness: the glass glows
/// cold, a passing light sweeps over it, and a pale shaft reaches [floorY].
void windowGlow(Canvas c, Rect r, double t, {double blind = 0.35, double floorY = 120, double lean = 40, double strength = 1}) {
  final open = Rect.fromLTRB(r.left, r.top + r.height * blind, r.right, r.bottom);
  lampGlow(c, open.center, r.longestSide * 0.9, Color.lerp(const Color(0xFF000000), const Color(0xFF34507A), strength)!);
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)));
  c.drawRect(open, fill(Color.fromRGBO(70, 100, 150, 0.22 * strength)));
  c.restore();
  final sweep = passing(t);
  if (sweep > 0) lampGlow(c, open.center, r.width * 0.9, Color.fromRGBO(255, 190, 110, 0.45 * sweep));
  final shaft = Path()
    ..moveTo(open.left + 6, open.bottom + 14)
    ..lineTo(open.right - 6, open.bottom + 14)
    ..lineTo(open.right + lean + 40, floorY + 120)
    ..lineTo(open.left + lean - 30, floorY + 120)
    ..close();
  windowLight(c, shaft, Color.fromRGBO(90, 120, 170, strength));
}

/// 0..1: a passing station or level-crossing lamp lighting the carriage
/// for a moment, on a seven-second cycle.
double passing(double t) {
  final p = (t + 2.2) % 7.0;
  if (p > 1.2) return 0;
  return sin(p / 1.2 * pi);
}

// ------------------------------------------------------------------ light --

/// Light falling off from the room's main source: a faint tint near [at],
/// deepening shadow away from it.
void roomLight(Canvas c, Rect v, Offset at, double radius, {Color tint = kLamp, double strength = 0.55}) {
  c.drawRect(
    v,
    Paint()
      ..shader = Gradient.radial(at, radius, [tint.withValues(alpha: 0.12), const Color(0x00000000), Color.fromRGBO(0, 0, 0, strength)], const [0, 0.5, 1]),
  );
}

/// A small brass wall lamp with a frosted tulip shade, hung at [at].
void wallLamp(Canvas c, Offset at, {bool lit = true}) {
  c.drawRect(Rect.fromCenter(center: at.translate(0, 8), width: 10, height: 4), fill(const Color(0xFF8A6A33)));
  c.drawLine(at.translate(0, 8), at.translate(0, -2), stroke(kBrass, 2));
  final shade = Path()
    ..moveTo(at.dx - 5, at.dy - 2)
    ..lineTo(at.dx + 5, at.dy - 2)
    ..lineTo(at.dx + 9, at.dy - 16)
    ..quadraticBezierTo(at.dx, at.dy - 20, at.dx - 9, at.dy - 16)
    ..close();
  c.drawPath(shade, Paint()..shader = Gradient.linear(at.translate(0, -18), at, lit ? const [Color(0xFFFFF0D0), Color(0xFFE8B070)] : const [Color(0xFFB8AC98), Color(0xFF7A6E5E)]));
  c.drawPath(shade, stroke(const Color(0x668A6A33), 1));
}

/// A wall lamp's light, above the darkness.
void wallLampGlow(Canvas c, Offset at, {double radius = 90, double t = 0}) {
  final k = 0.97 + 0.03 * sin(t * 3.1 + at.dx);
  lampGlow(c, at.translate(0, -10), radius * k, kLamp);
  lampGlow(c, at.translate(0, -10), radius * 0.3, const Color(0xFFFFE8C0));
}

/// A blinking LED (a radio, a card reader), above the darkness.
void led(Canvas c, Offset at, Color color, double t, {double rate = 1.3, double phase = 0, double radius = 26}) {
  final on = (t * rate + phase) % 1.0 < 0.7;
  final a = on ? 1.0 : 0.25;
  lampGlow(c, at, radius, color.withValues(alpha: a));
  c.drawCircle(at, 2.2, fill(Color.lerp(darken(color, 0.6), lighten(color, 0.5), a)!));
}

/// The last coat over every room: corners fall into shadow, a film grain.
void finish(Canvas c, Rect v, {double strength = 0.5}) {
  vignette(c, v, strength: strength);
  grain(c, v, opacity: 0.05);
}

// ----------------------------------------------------------------- pieces --

/// A brass knob or boss with a highlight.
void brass(Canvas c, Offset at, double r) {
  c.drawCircle(at.translate(1, 1.5), r, fill(const Color(0x66000000)));
  c.drawCircle(at, r, Paint()..shader = Gradient.radial(at.translate(-r * 0.4, -r * 0.4), r * 1.4, const [Color(0xFFF6E1A8), kBrass, Color(0xFF6E5228)], const [0, 0.45, 1]));
}

/// A soft drop shadow behind something hung on the wall.
void wallShadow(Canvas c, Rect r, {double dx = 4, double dy = 6}) {
  c.drawRRect(RRect.fromRectAndRadius(r.shift(Offset(dx, dy)).inflate(1), const Radius.circular(3)), fill(const Color(0x55000000)));
}

/// A varnished compartment door in its frame, with a brass handle on the
/// [handleLeft] or right edge and an optional frosted window.
void cabinDoor(Canvas c, Rect r, {bool handleLeft = false, bool glass = true, Color leaf = kVarnish}) {
  shadedRect(c, r.inflate(6), kVarnishDeep, radius: 2);
  c.drawRect(r.inflate(1.5), fill(const Color(0xAA000000)));
  shadedRect(c, r, leaf);
  // Two figured veneer panels, or a frosted pane above one panel.
  final m = r.width * 0.14;
  final upper = Rect.fromLTRB(r.left + m, r.top + r.height * 0.07, r.right - m, r.top + r.height * 0.45);
  final lower = Rect.fromLTRB(r.left + m, r.top + r.height * 0.52, r.right - m, r.bottom - r.height * 0.06);
  if (glass) {
    c.drawRect(upper.inflate(2), fill(darken(leaf, 0.45)));
    c.drawRect(upper, Paint()..shader = Gradient.linear(upper.topLeft, upper.bottomRight, const [Color(0xFF8E9AA4), Color(0xFF55606A)]));
    for (var k = 0; k < 5; k++) {
      c.drawLine(Offset(upper.left + 3, upper.top + 5 + k * upper.height / 5), Offset(upper.right - 3, upper.top + 3 + k * upper.height / 5), stroke(const Color(0x22FFFFFF), 2));
    }
  } else {
    shadedRect(c, upper, darken(leaf, 0.2), light: Alignment.bottomRight);
  }
  shadedRect(c, lower, darken(leaf, 0.2), light: Alignment.bottomRight);
  c.drawRect(lower.deflate(4), stroke(darken(leaf, 0.35), 1));
  final hx = handleLeft ? r.left + 8 : r.right - 8;
  final plate = Rect.fromCenter(center: Offset(hx, r.top + r.height * 0.5), width: 6, height: 26);
  c.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(2)), fill(const Color(0xFF8A6A33)));
  c.drawLine(plate.center.translate(0, -6), plate.center.translate(handleLeft ? 9 : -9, -6), stroke(kBrass, 3.5));
  c.drawCircle(plate.center.translate(0, 6), 1.4, fill(const Color(0xFF1A120A)));
  c.drawRect(Rect.fromLTRB(r.left + 3, r.bottom - 6, r.right - 3, r.bottom), fill(const Color(0xFF8A6A33)));
}

/// A varnished end board of a berth, from [top] to [bottom] at [x], [w]
/// wide, with a rounded cap.
void berthEnd(Canvas c, double x, double w, double top, double bottom) {
  final r = Rect.fromLTRB(x, top, x + w, bottom);
  c.drawRRect(RRect.fromRectAndCorners(r.shift(const Offset(3, 4)), topLeft: const Radius.circular(6), topRight: const Radius.circular(6)), fill(const Color(0x44000000)));
  c.drawRRect(RRect.fromRectAndCorners(r, topLeft: const Radius.circular(6), topRight: const Radius.circular(6)), Paint()..shader = Gradient.linear(r.centerLeft, r.centerRight, [lighten(kVarnish, 0.15), darken(kVarnish, 0.25)]));
  c.drawLine(Offset(x + 2, top + 4), Offset(x + 2, bottom - 4), stroke(const Color(0x55F0D8A0), 1));
  c.drawRect(Rect.fromLTRB(x, top + 10, x + w, top + 13), fill(const Color(0xFF9A7A40)));
}

/// A single engraved digit 0 to 9 centred on [at], drawn with strokes
/// ([scale] 1 is about 8 x 12).
void digit(Canvas c, int n, Offset at, {double scale = 1, Color color = const Color(0xFF3A2A10)}) {
  final p = stroke(color, 1.8 * scale);
  final path = Path();
  final w = 4.0 * scale, h = 6.0 * scale, e = 2.0 * scale;
  final l = at.dx - w, r = at.dx + w, t = at.dy - h, m = at.dy, b = at.dy + h;
  switch (n) {
    case 0:
      path.addOval(Rect.fromLTRB(l, t, r, b));
    case 1:
      path
        ..moveTo(at.dx - e, t + e)
        ..lineTo(at.dx + e * 0.5, t)
        ..lineTo(at.dx + e * 0.5, b);
    case 2:
      path
        ..moveTo(l, t + e)
        ..quadraticBezierTo(at.dx, t - e, r, t + e * 1.5)
        ..quadraticBezierTo(r, m, l, b)
        ..lineTo(r, b);
    case 3:
      path
        ..moveTo(l, t)
        ..lineTo(r, t)
        ..lineTo(at.dx, m)
        ..quadraticBezierTo(r + e, m + e * 0.5, r, b - e)
        ..quadraticBezierTo(at.dx, b + e, l, b - e * 0.5);
    case 4:
      path
        ..moveTo(r - e, b)
        ..lineTo(r - e, t)
        ..lineTo(l, m + e)
        ..lineTo(r + e * 0.5, m + e);
    case 5:
      path
        ..moveTo(r, t)
        ..lineTo(l, t)
        ..lineTo(l, m - e * 0.5)
        ..quadraticBezierTo(r + e, m - e, r, b - e)
        ..quadraticBezierTo(at.dx, b + e, l, b - e * 0.5);
    case 6:
      path
        ..moveTo(r, t)
        ..quadraticBezierTo(l, t, l, m + e)
        ..addOval(Rect.fromLTRB(l, m - e * 0.5, r, b));
    case 7:
      path
        ..moveTo(l, t)
        ..lineTo(r, t)
        ..lineTo(l + e, b);
    case 9:
      path
        ..addOval(Rect.fromLTRB(l, t, r, m + e * 0.5))
        ..moveTo(r, m - e)
        ..quadraticBezierTo(r, b, l, b);
    default:
      path
        ..addOval(Rect.fromLTRB(l + e * 0.5, t, r - e * 0.5, m))
        ..addOval(Rect.fromLTRB(l, m, r, b));
  }
  c.drawPath(path, p);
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

/// A folded green berth curtain hanging in [r], with soft vertical folds
/// that sway a little.
void berthCurtain(Canvas c, Rect r, double t, {Color cloth = kCurtain, double sway = 1, int seed = 0}) {
  final folds = max(3, (r.width / 16).round());
  final fw = r.width / folds;
  for (var i = 0; i < folds; i++) {
    final x = r.left + i * fw;
    final s = sin(t * 0.9 + i + seed) * sway;
    final p = Path()
      ..moveTo(x, r.top)
      ..lineTo(x + fw, r.top)
      ..quadraticBezierTo(x + fw + s, r.center.dy, x + fw + s * 1.5, r.bottom)
      ..lineTo(x + s * 1.5, r.bottom)
      ..quadraticBezierTo(x + s, r.center.dy, x, r.top)
      ..close();
    c.drawPath(p, Paint()..shader = Gradient.linear(Offset(x, 0), Offset(x + fw, 0), [darken(cloth, 0.35), lighten(cloth, 0.12), darken(cloth, 0.15)], const [0, 0.45, 1]));
  }
  // The rail, rings and a hem.
  c.drawRect(Rect.fromLTRB(r.left - 4, r.top - 4, r.right + 4, r.top), fill(const Color(0xFFB0B4B8)));
  for (var x = r.left + 4; x < r.right; x += 14) {
    c.drawCircle(Offset(x, r.top - 2), 2.4, stroke(const Color(0xFF8A8E92), 1));
  }
  c.drawRect(Rect.fromLTRB(r.left, r.bottom - 6, r.right + sway * 1.5, r.bottom), fill(darken(cloth, 0.3)));
}

/// Your fingerprint kit: an aluminium case open with its base at [base],
/// five print cards laid in it, a tin of powder and a brush beside it.
void fingerprintKit(Canvas c, Rect base) {
  contactShadow(c, base, opacity: 0.55);
  final lid = Path()
    ..moveTo(base.left + 2, base.top)
    ..lineTo(base.right - 2, base.top)
    ..lineTo(base.right - 8, base.top - 22)
    ..lineTo(base.left + 8, base.top - 22)
    ..close();
  c.drawPath(lid, Paint()..shader = Gradient.linear(Offset(0, base.top - 22), Offset(0, base.top), const [Color(0xFFB8BEC4), Color(0xFF6A7076)]));
  c.drawPath(lid, stroke(const Color(0xFF4A4E52), 1));
  c.drawRect(Rect.fromLTRB(base.left + 12, base.top - 18, base.right - 12, base.top - 4), fill(const Color(0xFF1A1E2A)));
  shadedRect(c, base, const Color(0xFF9AA0A6), radius: 3);
  c.drawRect(base.deflate(4), fill(const Color(0xFF20242E)));
  for (var k = 0; k < 5; k++) {
    final card = Rect.fromLTWH(base.left + 7 + k * 14.0, base.top + 6, 11, 16);
    c.drawRect(card, fill(const Color(0xFFF4F0E4)));
    for (var f = 0; f < 3; f++) {
      c.drawOval(Rect.fromCenter(center: Offset(card.center.dx, card.top + 4 + f * 4.5), width: 6, height: 3.6), stroke(const Color(0xFF2A2A34), 0.8));
    }
  }
  final tin = Rect.fromLTWH(base.left - 16, base.bottom - 16, 12, 14);
  shadedRect(c, tin, const Color(0xFF2A2A2E), radius: 2);
  c.drawLine(Offset(base.right + 6, base.bottom - 2), Offset(base.right + 20, base.bottom - 14), stroke(const Color(0xFF6A4A2A), 2.4));
  c.drawCircle(Offset(base.right + 21, base.bottom - 15), 3.6, fill(const Color(0xFF1A1A1E)));
  // The handle catches a little light.
  c.drawLine(Offset(base.center.dx - 10, base.top - 24), Offset(base.center.dx + 10, base.top - 24), stroke(kSteel, 3)..strokeCap = StrokeCap.butt);
  c.drawLine(Offset(base.center.dx - 10, base.top - 24), Offset(base.center.dx - 10, base.top - 22), stroke(kSteel, 2));
  c.drawLine(Offset(base.center.dx + 10, base.top - 24), Offset(base.center.dx + 10, base.top - 22), stroke(kSteel, 2));
  c.drawLine(Offset(base.left + 4, base.top + 2), Offset(base.right - 4, base.top + 2), stroke(const Color(0x33FFFFFF), 1));
}

// ----------------------------------------------------------------- people --

/// A person standing in [r] (head at the top, shoes at the bottom), lit
/// from the left. [cap] adds a peaked uniform cap.
void standing(Canvas c, Rect r, {required Color suit, Color shirt = const Color(0xFFE8E4DC), Color skin = kSkin, Color hair = const Color(0xFF1A1412), Color? legs, Color? cap}) {
  final cx = r.center.dx, w = r.width, h = r.height;
  final head = h * 0.1;
  final shoulders = r.top + head * 2.2;
  contactShadow(c, Rect.fromLTRB(r.left - 4, r.bottom - 10, r.right + 4, r.bottom), opacity: 0.5);
  final legCol = legs ?? darken(suit, 0.15);
  for (final s in [-1.0, 1.0]) {
    shadedRect(c, Rect.fromLTRB(cx + s * w * 0.06 - (s < 0 ? w * 0.2 : 0), r.top + h * 0.56, cx + s * w * 0.06 + (s > 0 ? w * 0.2 : 0), r.bottom - 4), legCol, light: Alignment.centerLeft);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(cx + (s < 0 ? -w * 0.32 : w * 0.04), r.bottom - 6, cx + (s < 0 ? -w * 0.04 : w * 0.32), r.bottom), const Radius.circular(3)), fill(const Color(0xFF0E0C0C)));
  }
  final torso = Path()
    ..moveTo(cx - w * 0.42, shoulders + 6)
    ..quadraticBezierTo(cx - w * 0.44, shoulders, cx - w * 0.2, shoulders - 2)
    ..lineTo(cx + w * 0.2, shoulders - 2)
    ..quadraticBezierTo(cx + w * 0.44, shoulders, cx + w * 0.42, shoulders + 6)
    ..lineTo(cx + w * 0.36, r.top + h * 0.6)
    ..lineTo(cx - w * 0.36, r.top + h * 0.6)
    ..close();
  final tb = torso.getBounds();
  c.drawPath(torso, Paint()..shader = Gradient.linear(tb.centerLeft, tb.centerRight, [lighten(suit, 0.18), suit, darken(suit, 0.35)], const [0, 0.5, 1]));
  // Arms at the sides.
  for (final s in [-1.0, 1.0]) {
    c.drawLine(Offset(cx + s * w * 0.4, shoulders + 8), Offset(cx + s * w * 0.42, r.top + h * 0.55), stroke(darken(suit, s < 0 ? 0.05 : 0.3), w * 0.14));
    c.drawCircle(Offset(cx + s * w * 0.42, r.top + h * 0.57), w * 0.07, fill(darken(skin, 0.1)));
  }
  c.drawPath(
    Path()
      ..moveTo(cx - w * 0.12, shoulders - 2)
      ..lineTo(cx, shoulders + h * 0.16)
      ..lineTo(cx + w * 0.12, shoulders - 2)
      ..close(),
    fill(shirt),
  );
  c.drawRect(Rect.fromCenter(center: Offset(cx, shoulders - 4), width: w * 0.2, height: 8), fill(darken(skin, 0.15)));
  final face = Rect.fromCenter(center: Offset(cx, r.top + head), width: head * 1.6, height: head * 2);
  c.drawOval(face, Paint()..shader = Gradient.radial(face.center.translate(-head * 0.4, -head * 0.3), head * 1.6, [lighten(skin, 0.15), darken(skin, 0.25)]));
  if (cap != null) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(face.left - 2, face.top - head * 0.35, face.right + 2, face.top + head * 0.5), Radius.circular(head * 0.3)), fill(cap));
    c.drawRect(Rect.fromLTRB(face.left - 3, face.top + head * 0.38, face.right + 3, face.top + head * 0.58), fill(const Color(0xFF0C0C10)));
    c.drawCircle(Offset(cx, face.top + head * 0.1), head * 0.16, fill(kBrass));
  } else {
    c.drawPath(Path()
      ..addArc(face.inflate(1.5), pi * 1.02, pi * 0.98)
      ..close(), fill(hair));
  }
}

/// A person seated, seen from the front from the waist up: head centre
/// [at], scale [s] (1 is about a 10-unit head).
void seated(Canvas c, Offset at, double s, {required Color top, Color skin = kSkin, Color hair = const Color(0xFF1A1412), bool longHair = false, bool tudung = false}) {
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
  if (tudung) {
    c.drawPath(Path()
      ..moveTo(at.dx - head * 1.1, at.dy - head * 0.2)
      ..quadraticBezierTo(at.dx - head * 1.2, at.dy - head * 1.5, at.dx, at.dy - head * 1.45)
      ..quadraticBezierTo(at.dx + head * 1.2, at.dy - head * 1.5, at.dx + head * 1.1, at.dy - head * 0.2)
      ..lineTo(at.dx + head * 1.6, at.dy + head * 2.2)
      ..lineTo(at.dx - head * 1.6, at.dy + head * 2.2)
      ..close(), fill(hair));
  }
  c.drawOval(face, Paint()..shader = Gradient.radial(face.center.translate(-head * 0.4, -head * 0.3), head * 1.6, [lighten(skin, 0.12), darken(skin, 0.25)]));
  if (!tudung) c.drawPath(Path()..addArc(face.inflate(1.2), pi * 1.05, pi * 0.9), fill(hair));
}
