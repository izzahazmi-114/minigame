import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Alignment;

/// Shared painting helpers for room art: shaded surfaces, soft shadows,
/// cached wood and wall textures, light and vignette. Room painters run every
/// frame, so the heavy detail is recorded once into a [Picture] and replayed.

enum WallPattern { plaster, stripes, damask, panels }

/// Counts cached builds per key (tests only).
@visibleForTesting
final Map<String, int> paintKitBuilds = {};

class _Cached {
  _Cached(this.size, this.picture);
  final Size size;
  final Picture picture;
}

final Map<String, _Cached> _pictures = {};
Image? _grainTile;
ImageShader? _grainShader;

final Float64List _identity =
    Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

/// Deterministic FNV-1a 32-bit hash of the key, for stable seeds.
int _seed(String key) {
  var h = 0x811c9dc5;
  for (final u in key.codeUnits) {
    h = ((h ^ u) * 0x01000193) & 0xffffffff;
  }
  return h;
}

@visibleForTesting
void resetPaintKitCache() {
  for (final e in _pictures.values) {
    e.picture.dispose();
  }
  _pictures.clear();
  paintKitBuilds.clear();
  _grainShader?.dispose();
  _grainShader = null;
  _grainTile?.dispose();
  _grainTile = null;
}

Color _lighten(Color c, double t) => Color.lerp(c, const Color(0xFFFFFFFF), t)!;
Color _darken(Color c, double t) => Color.lerp(c, const Color(0xFF000000), t)!;

/// Records [draw] once per key + size (drawing in a rect at the origin) and
/// replays it at [r].
void _cached(Canvas c, Rect r, String key, void Function(Canvas, Rect) draw) {
  final size = Size(r.width.roundToDouble(), r.height.roundToDouble());
  var entry = _pictures[key];
  if (entry == null || entry.size != size) {
    entry?.picture.dispose();
    final rec = PictureRecorder();
    final local = Rect.fromLTWH(0, 0, r.width, r.height);
    draw(Canvas(rec, local), local);
    entry = _Cached(size, rec.endRecording());
    _pictures[key] = entry;
    paintKitBuilds[key] = (paintKitBuilds[key] ?? 0) + 1;
  }
  c.save();
  c.translate(r.left, r.top);
  c.drawPicture(entry.picture);
  c.restore();
}

/// Records [draw] once per [cacheKey] (in a rect of [r]'s size at the
/// origin) and replays it at [r]: for detail that never changes, such as a
/// random city skyline. A size change rebuilds it.
void cachedDrawing(Canvas c, Rect r, void Function(Canvas c, Rect local) draw, {required String cacheKey}) =>
    _cached(c, r, cacheKey, draw);

/// A surface with a soft light-to-shadow gradient and light/dark edge lines.
void shadedRect(Canvas c, Rect r, Color base,
    {Alignment light = Alignment.topLeft, double radius = 0}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
  c.drawRRect(
    rr,
    Paint()
      ..shader = Gradient.linear(
        light.withinRect(r),
        Alignment(-light.x, -light.y).withinRect(r),
        [_lighten(base, 0.12), _darken(base, 0.18)],
      ),
  );
  final hi = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = _lighten(base, 0.3).withValues(alpha: 0.6);
  final lo = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = const Color(0x55000000);
  final inner = r.deflate(0.5);
  c.drawLine(inner.bottomLeft, inner.topLeft, hi);
  c.drawLine(inner.topLeft, inner.topRight, hi);
  c.drawLine(inner.bottomLeft, inner.bottomRight, lo);
  c.drawLine(inner.topRight, inner.bottomRight, lo);
}

/// A blurred dark ellipse under an object.
void contactShadow(Canvas c, Rect objectRect, {double opacity = 0.45}) {
  final centre = objectRect.bottomCenter;
  c.drawOval(
    Rect.fromCenter(center: centre, width: objectRect.width * 0.9, height: 14),
    Paint()
      ..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
}

/// Planked floor with per-board tone, grain lines, gaps and knots.
void woodFloor(Canvas c, Rect r, Color base, {required String cacheKey}) {
  _cached(c, r, cacheKey, (cv, rect) {
    final rnd = Random(_seed(cacheKey));
    const boardH = 22.0;
    var y = 0.0;
    while (y < rect.height) {
      final h = min(boardH, rect.height - y);
      var x = -rnd.nextDouble() * 120;
      while (x < rect.width) {
        final w = 90 + rnd.nextDouble() * 70;
        final tone = (rnd.nextDouble() - 0.5) * 0.18;
        final col = tone > 0 ? _lighten(base, tone) : _darken(base, -tone);
        final b = Rect.fromLTWH(x, y, w, h);
        cv.drawRect(b, Paint()..color = col);
        final line = Paint()
          ..strokeWidth = 0.7
          ..color = _darken(col, 0.25).withValues(alpha: 0.35);
        for (var i = 0; i < 3; i++) {
          final ly = y + 3 + rnd.nextDouble() * (h - 6);
          cv.drawLine(Offset(x + 2, ly), Offset(x + w - 2, ly + rnd.nextDouble() * 2 - 1), line);
        }
        if (rnd.nextDouble() < 0.25) {
          cv.drawOval(
            Rect.fromCenter(center: Offset(x + w * rnd.nextDouble(), y + h / 2), width: 7, height: 4),
            Paint()..color = _darken(col, 0.35).withValues(alpha: 0.5),
          );
        }
        cv.drawLine(Offset(x, y), Offset(x, y + h), Paint()..color = const Color(0x66000000));
        x += w;
      }
      cv.drawLine(Offset(0, y), Offset(rect.width, y), Paint()..color = const Color(0x66000000));
      cv.drawLine(Offset(0, y + 1), Offset(rect.width, y + 1),
          Paint()..color = _lighten(base, 0.2).withValues(alpha: 0.18));
      y += h;
    }
    cv.drawRect(
      rect,
      Paint()
        ..shader = Gradient.linear(rect.topCenter, rect.bottomCenter,
            [const Color(0x00000000), const Color(0x44000000)]),
    );
  });
}

/// A wall with a shaded base tone and the chosen pattern.
void wallpaper(Canvas c, Rect r, Color base, WallPattern pattern, {required String cacheKey}) {
  _cached(c, r, cacheKey, (cv, rect) {
    final rnd = Random(_seed(cacheKey));
    cv.drawRect(
      rect,
      Paint()
        ..shader = Gradient.linear(rect.topCenter, rect.bottomCenter,
            [_lighten(base, 0.06), _darken(base, 0.16)]),
    );
    final dark = Paint()..color = _darken(base, 0.25).withValues(alpha: 0.5);
    final light = Paint()..color = _lighten(base, 0.2).withValues(alpha: 0.3);
    switch (pattern) {
      case WallPattern.plaster:
        final plasterDark = Paint()..color = dark.color.withValues(alpha: 0.08);
        final plasterLight = Paint()..color = light.color.withValues(alpha: 0.08);
        for (var i = 0; i < 160; i++) {
          cv.drawCircle(
            Offset(rnd.nextDouble() * rect.width, rnd.nextDouble() * rect.height),
            2 + rnd.nextDouble() * 8,
            i.isEven ? plasterDark : plasterLight,
          );
        }
      case WallPattern.stripes:
        for (var x = 0.0; x < rect.width; x += 28) {
          cv.drawRect(Rect.fromLTWH(x, 0, 14, rect.height), light..color = light.color.withValues(alpha: 0.18));
          cv.drawLine(Offset(x, 0), Offset(x, rect.height), dark);
        }
      case WallPattern.damask:
        for (var y = 14.0; y < rect.height; y += 44) {
          for (var x = 14.0; x < rect.width + 28; x += 36) {
            final cx = x + ((y ~/ 44).isOdd ? 18 : 0);
            final p = Path()
              ..moveTo(cx, y - 10)
              ..quadraticBezierTo(cx + 9, y, cx, y + 10)
              ..quadraticBezierTo(cx - 9, y, cx, y - 10);
            cv.drawPath(p, light..color = light.color.withValues(alpha: 0.22));
            cv.drawCircle(Offset(cx, y + 16), 2, dark..color = dark.color.withValues(alpha: 0.3));
          }
        }
      case WallPattern.panels:
        for (var x = 8.0; x + 70 <= rect.width; x += 80) {
          final p = Rect.fromLTWH(x, 12, 70, rect.height - 24);
          shadedRect(cv, p.deflate(2), base, radius: 3);
          cv.drawRect(p, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0x44000000));
        }
    }
  });
}

/// A soft shaft of light falling through a window.
void windowLight(Canvas c, Path shaft, Color color) {
  final b = shaft.getBounds();
  c.drawPath(
    shaft,
    Paint()
      ..shader = Gradient.linear(b.topCenter, b.bottomCenter,
          [color.withValues(alpha: 0.35), color.withValues(alpha: 0.03)])
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
  );
}

/// A radial pool of warm light.
void lampGlow(Canvas c, Offset center, double radius, Color color) {
  c.drawCircle(
    center,
    radius,
    Paint()
      ..shader = Gradient.radial(center, radius,
          [color.withValues(alpha: 0.5), color.withValues(alpha: 0.15), color.withValues(alpha: 0)],
          [0, 0.45, 1])
      ..blendMode = BlendMode.plus,
  );
}

/// Darkens the corners of the view.
void vignette(Canvas c, Rect view, {double strength = 0.55}) {
  c.drawRect(
    view,
    Paint()
      ..shader = Gradient.radial(
        view.center,
        view.longestSide * 0.62,
        [const Color(0x00000000), Color.fromRGBO(0, 0, 0, strength.clamp(0.0, 1.0))],
        [0.45, 1],
      ),
  );
}

Image _grain() {
  return _grainTile ??= () {
    paintKitBuilds['grain'] = (paintKitBuilds['grain'] ?? 0) + 1;
    final rnd = Random(7);
    final rec = PictureRecorder();
    final cv = Canvas(rec, const Rect.fromLTWH(0, 0, 64, 64));
    for (var i = 0; i < 420; i++) {
      final v = rnd.nextBool() ? 255 : 0;
      cv.drawRect(
        Rect.fromLTWH(rnd.nextInt(64).toDouble(), rnd.nextInt(64).toDouble(), 1, 1),
        Paint()..color = Color.fromARGB(80 + rnd.nextInt(175), v, v, v),
      );
    }
    return rec.endRecording().toImageSync(64, 64);
  }();
}

/// Fine film grain over the view.
void grain(Canvas c, Rect view, {double opacity = 0.06}) {
  c.drawRect(
    view,
    Paint()
      ..shader = (_grainShader ??= ImageShader(_grain(), TileMode.repeated, TileMode.repeated, _identity))
      ..colorFilter = ColorFilter.mode(Color.fromRGBO(255, 255, 255, opacity.clamp(0.0, 1.0)), BlendMode.modulate),
  );
}
