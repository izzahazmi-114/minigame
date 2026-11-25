import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'hide_logic.dart';

/// A dark carriage seen from above. Tap a linked berth to creep to it; stand
/// still in a safe one while the torch sweeps past.
class HideGame extends StoryPuzzleGame {
  HideGame(this.config, {required this.shocksOn}) : logic = HideLogic(config);

  final HideConfig config;
  final HideLogic logic;
  final bool shocksOn;

  /// Seconds since the catch, or null while playing.
  double? _caughtFor;

  static const double tapRadius = 30;
  static const double resetAfter = 1.2;
  static const double flashFor = 0.5;
  static const double _maxStep = 1 / 30;

  @visibleForTesting
  String? get banner => _caughtFor != null && !shocksOn ? 'He found you.' : null;

  @visibleForTesting
  double get flashAlpha {
    final c = _caughtFor;
    if (c == null || !shocksOn) return 0;
    return (1 - c / flashFor).clamp(0.0, 1.0);
  }

  HideSpot? _spotAt(Offset p) {
    HideSpot? best;
    var bestD = tapRadius;
    for (final s in config.spots) {
      final d = (s.pos - p).distance;
      if (d <= bestD) {
        best = s;
        bestD = d;
      }
    }
    return best;
  }

  @override
  void tapAt(Offset p) {
    if (_caughtFor != null) return;
    final s = _spotAt(p);
    if (s != null && logic.moveTo(s.id)) Sound.play(Sfx.click, volume: 0.4);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (solved.value) return;
    final c = _caughtFor;
    if (c != null) {
      _caughtFor = c + dt;
      if (_caughtFor! >= resetAfter) {
        _caughtFor = null;
        logic.reset();
      }
      return;
    }
    // Small steps, so a long frame gap can't carry the player through a lit stretch.
    var left = dt;
    while (left > 0 && logic.state == HideState.playing) {
      final step = math.min(left, _maxStep);
      logic.tick(step);
      left -= step;
    }
    if (logic.state == HideState.caught) {
      _caughtFor = 0;
      if (shocksOn) Sound.play(Sfx.caught);
    } else if (logic.state == HideState.escaped) {
      Sound.play(Sfx.success);
      solved.value = true;
    }
  }

  @override
  void paint(Canvas canvas) {
    final car = RRect.fromRectAndRadius(const Rect.fromLTWH(-205, -290, 410, 580), const Radius.circular(18));
    canvas.drawRRect(car, Paint()..color = const Color(0xFF14100F));
    canvas.drawRRect(car, Paint()..color = const Color(0xFF2A211E)..style = PaintingStyle.stroke..strokeWidth = 3);
    // The aisle runs through the middle.
    canvas.drawRect(const Rect.fromLTWH(-205, -22, 410, 44), Paint()..color = const Color(0xFF191312));

    final ring = Paint()..color = const Color(0x66C9A15B)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    for (final s in config.spots) {
      final here = s.id == logic.spotId && !logic.moving;
      if (s.exposed) {
        canvas.drawCircle(s.pos, 15, Paint()..color = const Color(0x22E05A47));
        canvas.drawCircle(s.pos, 15, Paint()..color = const Color(0x44E05A47)..style = PaintingStyle.stroke..strokeWidth = 1);
      } else {
        final r = RRect.fromRectAndRadius(Rect.fromCenter(center: s.pos, width: 46, height: 30), const Radius.circular(6));
        canvas.drawRRect(r, Paint()..color = const Color(0xFF2B2220));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: s.pos.translate(0, -9), width: 40, height: 8), const Radius.circular(3)), Paint()..color = const Color(0xFF3A2D29));
      }
      if (s.id == config.exit) canvas.drawCircle(s.pos, 22, Paint()..color = pGood.withValues(alpha: 0.5)..style = PaintingStyle.stroke..strokeWidth = 2);
      if (!here && logic.canMoveTo(s.id)) canvas.drawCircle(s.pos, 24, ring);
    }

    final (pos, heading) = logic.patrolAt(logic.time);
    _drawCone(canvas, pos, heading);
    canvas.drawCircle(pos, 9, Paint()..color = const Color(0xFF5A4A3E));
    canvas.drawCircle(pos, 5, Paint()..color = const Color(0xFFE8B96A));

    canvas.drawCircle(logic.playerPos, 7, Paint()..color = pBone);

    final b = banner;
    if (b != null) {
      canvas.drawRect(const Rect.fromLTWH(-210, -300, 420, 600), Paint()..color = const Color(0x99000000));
      drawTextIn(canvas, b, const Rect.fromLTWH(-180, -30, 360, 60), size: 28, weight: FontWeight.w800, color: pEmber);
    }
    final f = flashAlpha;
    if (f > 0) canvas.drawRect(const Rect.fromLTWH(-210, -300, 420, 600), Paint()..color = Color.fromRGBO(255, 255, 255, f));
  }

  void _drawCone(Canvas canvas, Offset at, double heading) {
    final half = config.coneDeg / 2 * math.pi / 180;
    final len = config.coneLength;
    final path = Path()
      ..moveTo(at.dx, at.dy)
      ..arcTo(Rect.fromCircle(center: at, radius: len), heading - half, half * 2, false)
      ..close();
    canvas.drawPath(
      path,
      Paint()..shader = Gradient.radial(at, len, const [Color(0x88FFD58A), Color(0x00FFD58A)]),
    );
  }
}
