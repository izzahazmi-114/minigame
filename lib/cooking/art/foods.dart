import 'dart:math';
import 'dart:ui';

import '../engine/cook_data.dart';

/// The main colour of each food, for fills, pastes and liquids.
Color foodColor(FoodId f) => switch (f) {
  FoodId.milo || FoodId.miloAis => const Color(0xFF6B3E26),
  FoodId.hotWater => const Color(0xFFBFE3F2),
  FoodId.condensedMilk || FoodId.santan || FoodId.coconut || FoodId.rice => const Color(0xFFFFF8EC),
  FoodId.ice || FoodId.glass => const Color(0xFFE6F6FF),
  FoodId.pandanDough || FoodId.pandanLeaf || FoodId.ondeOnde => const Color(0xFF6DBE5A),
  FoodId.gulaMelaka => const Color(0xFF8B4A1C),
  FoodId.rotiDough || FoodId.roti => const Color(0xFFF3D9A4),
  FoodId.dhal => const Color(0xFFE9A93A),
  FoodId.shallot => const Color(0xFFC9668A),
  FoodId.chilli || FoodId.sambal => const Color(0xFFD93B30),
  FoodId.ikanBilis => const Color(0xFFD9B26B),
  FoodId.cucumber => const Color(0xFF7DBE61),
  FoodId.egg => const Color(0xFFFFFFFF),
  FoodId.bananaLeaf => const Color(0xFF3F8F3A),
  FoodId.nasiLemak => const Color(0xFFFFF8EC),
  FoodId.lemongrass => const Color(0xFFD7E3A0),
  FoodId.ginger => const Color(0xFFE5C27C),
  FoodId.rempah => const Color(0xFFC4572E),
  FoodId.rendang => const Color(0xFF6E3219),
  FoodId.feast => const Color(0xFFF2B33D),
};

/// Draws [f] to fill [r]: drinks in a glass, dishes on a plate, vegetables,
/// leaves, dough and so on. [cooked] (0–1) browns food that gets cooked.
void drawFood(Canvas c, FoodId f, Rect r, {double cooked = 0}) {
  final base = foodColor(f);
  final color = cooked > 0 ? Color.lerp(base, const Color(0xFFB5762E), cooked.clamp(0.0, 1.0) * 0.5)! : base;
  final s = r.shortestSide;
  final ctr = r.center;
  final shadow = Paint()..color = const Color(0x33000000);
  switch (f) {
    case FoodId.miloAis || FoodId.hotWater || FoodId.glass || FoodId.condensedMilk:
      final glass = Rect.fromCenter(center: ctr, width: s * 0.5, height: s * 0.8);
      c.drawRRect(RRect.fromRectAndRadius(glass.shift(Offset(0, s * 0.03)), Radius.circular(s * 0.08)), shadow);
      c.drawRRect(RRect.fromRectAndRadius(glass, Radius.circular(s * 0.08)), Paint()..color = const Color(0x88FFFFFF));
      final fill = Rect.fromLTRB(glass.left + s * 0.03, glass.top + s * 0.18, glass.right - s * 0.03, glass.bottom - s * 0.03);
      c.drawRRect(RRect.fromRectAndRadius(fill, Radius.circular(s * 0.06)), Paint()..color = color);
      if (f == FoodId.miloAis) {
        for (var i = 0; i < 3; i++) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: fill.topCenter.translate((i - 1) * s * 0.12, s * 0.12 + i * s * 0.05), width: s * 0.12, height: s * 0.12), Radius.circular(s * 0.02)), Paint()..color = const Color(0xCCE6F6FF));
        }
        c.drawLine(glass.topCenter.translate(s * 0.08, -s * 0.12), fill.center, Paint()
          ..color = const Color(0xFF4E9A4B)
          ..strokeWidth = s * 0.04);
      }
    case FoodId.nasiLemak || FoodId.rendang || FoodId.feast || FoodId.dhal || FoodId.sambal || FoodId.rempah:
      c.drawCircle(ctr.translate(0, s * 0.03), s * 0.46, shadow);
      c.drawCircle(ctr, s * 0.46, Paint()..color = const Color(0xFFFFFFFF));
      if (f == FoodId.nasiLemak) {
        c.drawCircle(ctr, s * 0.4, Paint()..color = const Color(0xFF3F8F3A));
        c.drawCircle(ctr.translate(-s * 0.05, 0), s * 0.2, Paint()..color = const Color(0xFFFFF8EC));
        c.drawCircle(ctr.translate(s * 0.2, -s * 0.12), s * 0.09, Paint()..color = const Color(0xFFD93B30));
        c.drawCircle(ctr.translate(s * 0.2, s * 0.12), s * 0.08, Paint()..color = const Color(0xFFFFFFFF));
        c.drawCircle(ctr.translate(s * 0.2, s * 0.12), s * 0.04, Paint()..color = const Color(0xFFF2B33D));
        c.drawRect(Rect.fromCenter(center: ctr.translate(-s * 0.05, s * 0.27), width: s * 0.22, height: s * 0.06), Paint()..color = const Color(0xFF7DBE61));
      } else if (f == FoodId.feast) {
        for (var i = 0; i < 5; i++) {
          final a = i / 5 * 6.283;
          c.drawCircle(ctr + Offset(cos(a), sin(a)) * s * 0.24, s * 0.12, Paint()..color = [const Color(0xFF6E3219), const Color(0xFF6DBE5A), const Color(0xFFF3D9A4), const Color(0xFF6B3E26), const Color(0xFFD93B30)][i]);
        }
      } else {
        c.drawCircle(ctr, s * 0.34, Paint()..color = color);
        for (var i = 0; i < 6; i++) {
          c.drawCircle(ctr + Offset(cos(i * 1.1), sin(i * 1.1)) * s * 0.18, s * 0.05, Paint()..color = Color.lerp(color, const Color(0xFF000000), 0.2)!);
        }
      }
    case FoodId.ondeOnde || FoodId.gulaMelaka || FoodId.egg || FoodId.shallot:
      final n = f == FoodId.ondeOnde ? 5 : 1;
      for (var i = 0; i < n; i++) {
        final at = n == 1 ? ctr : ctr + Offset(cos(i * 1.26), sin(i * 1.26)) * s * 0.22;
        final rad = n == 1 ? s * 0.32 : s * 0.15;
        c.drawCircle(at.translate(0, s * 0.02), rad, shadow);
        c.drawCircle(at, rad, Paint()..color = color);
        if (f == FoodId.ondeOnde) {
          for (var k = 0; k < 5; k++) {
            c.drawCircle(at + Offset(cos(k * 1.3), sin(k * 1.3)) * rad * 0.6, rad * 0.12, Paint()..color = const Color(0xFFFFF8EC));
          }
        }
        if (f == FoodId.egg) c.drawCircle(at, rad * 0.45, Paint()..color = const Color(0xFFF2B33D));
      }
    case FoodId.chilli || FoodId.cucumber || FoodId.lemongrass || FoodId.ginger || FoodId.pandanLeaf || FoodId.bananaLeaf:
      final long = Rect.fromCenter(center: ctr, width: s * 0.9, height: f == FoodId.bananaLeaf ? s * 0.6 : s * 0.24);
      c.save();
      c.translate(ctr.dx, ctr.dy);
      c.rotate(-0.4);
      c.translate(-ctr.dx, -ctr.dy);
      c.drawRRect(RRect.fromRectAndRadius(long.shift(Offset(0, s * 0.03)), Radius.circular(long.height / 2)), shadow);
      c.drawRRect(RRect.fromRectAndRadius(long, Radius.circular(long.height / 2)), Paint()..color = color);
      if (f == FoodId.chilli) c.drawRect(Rect.fromLTWH(long.left - s * 0.05, ctr.dy - s * 0.03, s * 0.1, s * 0.06), Paint()..color = const Color(0xFF4E9A4B));
      if (f == FoodId.bananaLeaf || f == FoodId.pandanLeaf) {
        c.drawLine(long.centerLeft, long.centerRight, Paint()
          ..color = const Color(0x55FFFFFF)
          ..strokeWidth = s * 0.02);
      }
      c.restore();
    case FoodId.roti || FoodId.rotiDough || FoodId.pandanDough:
      c.drawOval(Rect.fromCenter(center: ctr.translate(0, s * 0.03), width: s * 0.9, height: s * 0.7), shadow);
      c.drawOval(Rect.fromCenter(center: ctr, width: s * 0.9, height: s * 0.7), Paint()..color = color);
      if (f == FoodId.roti) {
        final flake = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.02
          ..color = const Color(0x66B5762E);
        for (var i = 1; i <= 3; i++) {
          c.drawOval(Rect.fromCenter(center: ctr, width: s * 0.25 * i, height: s * 0.19 * i), flake);
        }
      }
    case FoodId.milo || FoodId.rice || FoodId.ikanBilis || FoodId.coconut || FoodId.santan || FoodId.ice:
      c.drawCircle(ctr.translate(0, s * 0.03), s * 0.42, shadow);
      c.drawCircle(ctr, s * 0.42, Paint()..color = const Color(0xFFF4E6D0));
      for (var i = 0; i < 24; i++) {
        final a = i * 2.4, d = (i % 6 + 1) / 7 * s * 0.32;
        final at = ctr + Offset(cos(a), sin(a)) * d;
        if (f == FoodId.ikanBilis) {
          c.drawOval(Rect.fromCenter(center: at, width: s * 0.1, height: s * 0.035), Paint()..color = color);
        } else {
          c.drawCircle(at, s * (f == FoodId.ice ? 0.06 : 0.035), Paint()..color = f == FoodId.santan ? const Color(0xFFFFFFFF) : color);
        }
      }
  }
}
