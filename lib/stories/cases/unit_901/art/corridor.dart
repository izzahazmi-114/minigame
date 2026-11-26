import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment;

import '../../../scene/paint_kit.dart';
import 'common.dart';

/// Floor 9's corridor, looking towards the stairwell end: grey tiles under
/// a run of fluorescent tubes, the laundry door at the far end, flat doors
/// down both walls with shoe racks outside them, the noticeboard, and the
/// neighbours coming and going.

/// The far end wall, and where the floor meets the walls at the bottom.
const Rect _end = Rect.fromLTRB(-52, -336, 52, -226);
const double _floorHalfBottom = 112;

void paintCorridor(Canvas c, Rect v, double t) {
  final vb = v.bottom;
  Offset lFloor(double y) => Offset(-_edge(y, vb), y);
  Offset rFloor(double y) => Offset(_edge(y, vb), y);
  // Ceiling, walls, floor.
  final ceiling = Path()
    ..moveTo(v.left, v.top)
    ..lineTo(v.right, v.top)
    ..lineTo(_end.right, _end.top)
    ..lineTo(_end.left, _end.top)
    ..close();
  c.drawPath(ceiling, Paint()..shader = Gradient.linear(Offset(0, v.top), const Offset(0, -336), const [Color(0xFFB8B4AA), Color(0xFFD8D4CA)]));
  final left = Path()
    ..moveTo(v.left, v.top)
    ..lineTo(_end.left, _end.top)
    ..lineTo(_end.left, _end.bottom)
    ..lineTo(lFloor(vb).dx, vb)
    ..lineTo(v.left, vb)
    ..close();
  c.drawPath(left, Paint()..shader = Gradient.linear(Offset(v.left, 0), const Offset(-52, 0), const [Color(0xFFD8D2C4), Color(0xFFC0BAAC)]));
  final right = Path()
    ..moveTo(v.right, v.top)
    ..lineTo(_end.right, _end.top)
    ..lineTo(_end.right, _end.bottom)
    ..lineTo(rFloor(vb).dx, vb)
    ..lineTo(v.right, vb)
    ..close();
  c.drawPath(right, Paint()..shader = Gradient.linear(Offset(v.right, 0), const Offset(52, 0), const [Color(0xFFCCC6B8), Color(0xFFB8B2A4)]));
  final floor = Path()
    ..moveTo(_end.left, _end.bottom)
    ..lineTo(_end.right, _end.bottom)
    ..lineTo(rFloor(vb).dx, vb)
    ..lineTo(lFloor(vb).dx, vb)
    ..close();
  c.save();
  c.clipPath(floor);
  onQuad(c, [_end.bottomLeft, _end.bottomRight, rFloor(vb), lFloor(vb)], 320, 900, (c) {
    cachedDrawing(c, const Rect.fromLTWH(0, 0, 320, 900), tiles(size: 80, base: const Color(0xFFA8A49A)), cacheKey: 'u9_corridor_floor');
  });
  c.restore();
  c.drawPath(floor, Paint()..shader = Gradient.linear(const Offset(0, -226), Offset(0, vb), const [Color(0x55000000), Color(0x00000000)], const [0, 0.5]));
  // Skirting along both walls.
  c.drawLine(_end.bottomLeft, lFloor(vb), stroke(const Color(0xFF7A766C), 5));
  c.drawLine(_end.bottomRight, rFloor(vb), stroke(const Color(0xFF7A766C), 5));
  // The far end: the laundry-room door and a fire-exit sign.
  c.drawRect(_end, fill(const Color(0xFFCEC8BA)));
  door(c, const Rect.fromLTRB(-22, -306, 22, -228), leaf: const Color(0xFF8A9AA0));
  c.drawRect(const Rect.fromLTRB(-14, -326, 14, -316), fill(const Color(0xFF2AA05A)));
  // Tubes running away down the ceiling.
  for (final (y, w) in const [(-330.0, 40.0), (-350.0, 60.0), (-385.0, 90.0)]) {
    tube(c, Rect.fromCenter(center: Offset(0, y), width: w, height: w / 14));
  }
  // Doors down the walls (drawn on the wall slants) with shoe racks.
  _sideDoor(c, left: true, near: -236, far: -170, top: -300, bottom: -150, leaf: const Color(0xFF8A6448), vb: vb);
  _sideDoor(c, left: false, near: 186, far: 120, top: -330, bottom: -214, leaf: const Color(0xFF7A5A40), vb: vb);
  _sideDoor(c, left: false, near: 164, far: 84, top: -168, bottom: -66, leaf: const Color(0xFF6A4A38), vb: vb);
  // 9-03's stream poster on the near side of its door.
  shadedRect(c, const Rect.fromLTRB(68, -296, 140, -246), const Color(0xFF2A1A3A));
  c.drawRect(const Rect.fromLTRB(74, -290, 134, -276), fill(const Color(0xFFE84AC8)));
  typeLines(c, const Rect.fromLTRB(74, -272, 130, -250), color: const Color(0xFF6AE8E8), step: 6, weight: 2);
  // The noticeboard, and Uncle Teoh's notice lower down.
  shadedRect(c, const Rect.fromLTRB(-198, -146, -104, -76), const Color(0xFFB0845A));
  c.drawRect(const Rect.fromLTRB(-192, -140, -110, -82), fill(const Color(0xFFC8A070)));
  for (var k = 0; k < 4; k++) {
    paper(c, Rect.fromLTWH(-188 + (k % 2) * 40.0, -136 + (k ~/ 2) * 28.0, 32, 22), turn: (hash(k) - 0.5) * 0.2, seed: k);
  }
  paper(c, const Rect.fromLTRB(-194, 46, -116, 106), color: const Color(0xFFF8F4E8), seed: 21, ink: const Color(0xFF2A2A2A));
  c.drawRect(const Rect.fromLTRB(-194, 46, -116, 56), fill(const Color(0xFFC8302A)));
  // Shoe rack outside 9-03, and Danish's gym bag.
  _shoeRack(c, const Rect.fromLTRB(-74, -40, 14, -4));
  _gymBag(c, const Rect.fromLTRB(-74, 50, 4, 92));
  // The parcel on the mat.
  shadedRect(c, const Rect.fromLTRB(-74, -120, -10, -92), const Color(0xFF8A7458));
  shadedRect(c, const Rect.fromLTRB(-66, -116, -26, -90), const Color(0xFFC8A06A));
  c.drawLine(const Offset(-46, -116), const Offset(-46, -90), stroke(const Color(0xFF6A5030), 2));
  paper(c, const Rect.fromLTRB(-62, -112, -50, -104), color: const Color(0xFFFFFFFF), seed: 2);
  // Neighbours: Kak Mira hurrying for the lift, Zafran with groceries,
  // Aleya peeking round her door.
  standing(c, const Rect.fromLTRB(70, 14, 140, 132), top: const Color(0xFFF2F2F0), legs: const Color(0xFFF2F2F0), tudung: const Color(0xFF6A9AC8), skirt: true);
  standing(c, const Rect.fromLTRB(-34, 140, 34, 252), top: const Color(0xFF3A5A8A));
  for (final x in [-46.0, 34.0]) {
    shadedRect(c, Rect.fromLTWH(x, 196, 14, 22), const Color(0xFFE8E2D4), radius: 3);
    c.drawRect(Rect.fromLTWH(x + 2, 190, 4, 8), fill(const Color(0xFF3A8A3A)));
  }
  // 9-05, close on the right: the door ajar, and Aleya peeking out.
  door(c, Rect.fromLTRB(164, 96, v.right + 20, v.bottom + 10), leaf: const Color(0xFF8A6448), handleLeft: true);
  c.drawRect(const Rect.fromLTRB(150, 96, 166, 330), fill(const Color(0xFF2A221C)));
  const peek = Offset(144, 248);
  c.drawCircle(peek, 11, fill(kSkin));
  c.drawArc(Rect.fromCircle(center: peek.translate(0, -2), radius: 12), 3.3, 3.0, true, fill(const Color(0xFF1A1412)));
  c.drawRect(Rect.fromLTWH(peek.dx - 9, peek.dy + 10, 18, 24), fill(const Color(0xFFE88AA8)));
  roomLight(c, v, const Offset(0, -330), 760, tint: const Color(0xFFE8F4FF), strength: 0.35);
  finish(c, v, strength: 0.42);
}

/// Half the floor's width at [y]: the floor widens from the far end to
/// [_floorHalfBottom] at the bottom of the view [vb].
double _edge(double y, double vb) => _end.width / 2 + (y - _end.bottom) / (vb - _end.bottom) * (_floorHalfBottom - _end.width / 2);

/// A door on a side wall, its near and far edges at x [near] and [far],
/// [top] and [bottom] its height on the near edge; it narrows towards the
/// far end.
void _sideDoor(Canvas c, {required bool left, required double near, required double far, required double top, required double bottom, required Color leaf, required double vb}) {
  final k = (far.abs() - _end.width / 2) / (near.abs() - _end.width / 2);
  const vy = -281.0;
  final farTop = vy + (top - vy) * k, farBottom = vy + (bottom - vy) * k;
  final p = Path()
    ..moveTo(near, top)
    ..lineTo(far, farTop)
    ..lineTo(far, farBottom)
    ..lineTo(near, bottom)
    ..close();
  c.drawPath(p, Paint()..shader = Gradient.linear(Offset(near, 0), Offset(far, 0), [lighten(leaf, 0.08), darken(leaf, 0.2)]));
  c.drawPath(p, stroke(const Color(0xFFCFC8BA), 4));
  final hx = near + (far - near) * 0.82;
  final hy = top + (bottom - top) * 0.52 * (0.6 + 0.4 * k);
  c.drawLine(Offset(hx, hy), Offset(hx + (left ? -6 : 6), hy), stroke(const Color(0xFFD8DCDE), 3));
  final plateY = top + (bottom - top) * 0.15;
  c.drawRect(Rect.fromCenter(center: Offset(near + (far - near) * 0.4, plateY), width: (far - near).abs() * 0.35, height: 7), fill(const Color(0xFFE8E4D8)));
}

void _shoeRack(Canvas c, Rect r) {
  contactShadow(c, r, opacity: 0.35);
  for (var k = 0; k < 2; k++) {
    shelf(c, Rect.fromLTRB(r.left, r.top + k * 18.0 + 12, r.right, r.top + k * 18.0 + 16), color: const Color(0xFF6A6E72));
  }
  for (var k = 0; k < 4; k++) {
    final x = r.left + 4 + k * 21.0;
    final col = const [Color(0xFFE8E8E4), Color(0xFF2A2A2E), Color(0xFFC84A3A), Color(0xFF4A6A9A)][k];
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, r.top + 2, 18, 10), const Radius.circular(4)), fill(col));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 1, r.top + 22, 16, 8), const Radius.circular(3)), fill(darken(col, 0.2)));
  }
}

void _gymBag(Canvas c, Rect r) {
  contactShadow(c, r, opacity: 0.45);
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF3A3E46), Color(0xFF1E2026)]));
  c.drawLine(Offset(r.left + 8, r.top + 8), Offset(r.right - 8, r.top + 8), stroke(const Color(0xFF8A8E96), 2));
  c.drawPath(Path()
    ..moveTo(r.left + 18, r.top + 4)
    ..quadraticBezierTo(r.center.dx, r.top - 22, r.right - 18, r.top + 4), stroke(const Color(0xFF1A1A1E), 4));
  shadedRect(c, Rect.fromLTWH(r.center.dx - 10, r.center.dy - 2, 20, 10), const Color(0xFFE8E8E4), light: Alignment.topCenter, radius: 2);
}
