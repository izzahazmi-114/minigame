import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../services/sound.dart';
import '../art/cook_paint.dart';
import '../art/foods.dart';
import '../engine/grading.dart';
import 'cook_move.dart';

/// Circles drawn in a pot. With [heat], the bottom gets hotter unless you
/// keep stirring, and burns if it stays too hot.
class StirLogic {
  StirLogic({required double seconds, required this.heat, this.heatRise = 0.25}) : turnsNeeded = max(4, (seconds / 2.5).round());

  static const double coolPerTurn = 0.6;
  static const double burnAfter = 3;

  /// Full turns to finish: longer steps need more.
  final int turnsNeeded;
  final bool heat;

  /// How fast the heat meter fills, per second.
  final double heatRise;

  double turns = 0;
  double heatLevel = 0;

  /// Total seconds the meter has been in the red.
  double redTime = 0;

  double get progress => min(1, turns / turnsNeeded);
  bool get done => turns >= turnsNeeded;
  bool get failed => heat && redTime > burnAfter;

  /// A finger moved from [from] to [to], both relative to the pot centre.
  void stroke(Offset from, Offset to) {
    if (from.distance < 8 || to.distance < 8) return;
    var d = to.direction - from.direction;
    while (d > pi) {
      d -= 2 * pi;
    }
    while (d < -pi) {
      d += 2 * pi;
    }
    final t = d.abs() / (2 * pi);
    turns += t;
    if (heat) heatLevel = max(0, heatLevel - coolPerTurn * t);
  }

  void tick(double dt) {
    if (!heat || done) return;
    heatLevel = min(1, heatLevel + heatRise * dt);
    if (heatLevel >= 1) redTime += dt;
  }

  int get grade {
    if (!heat || redTime <= 0.5) return 3;
    if (redTime <= 2) return 2;
    return 1;
  }
}

/// Stir: draw circles in the pot. Watch the heat meter when it's on the fire.
class StirGame extends CookMove {
  StirGame(super.spec, {super.guided}) : logic = StirLogic(seconds: spec.seconds, heat: spec.heat, heatRise: guided ? 0.12 : 0.25);

  static const Offset potCenter = Offset(0, -30);
  static const double potRadius = 160;

  final StirLogic logic;
  Offset? _last;
  Offset _spoon = potCenter + const Offset(80, 0);

  /// The finger moved from [from] to [to] in world coordinates.
  void stir(Offset from, Offset to) {
    if (isDone) return;
    logic.stroke(from - potCenter, to - potCenter);
    _spoon = to;
    if (logic.done) finish(Graded(logic.grade));
  }

  @override
  void onStrokeStart(Vector2 p) => _last = p.toOffset();

  @override
  void onStroke(Vector2 p) {
    final at = p.toOffset();
    final last = _last;
    if (last != null) stir(last, at);
    _last = at;
  }

  @override
  void onStrokeEnd() => _last = null;

  @override
  void update(double dt) {
    super.update(dt);
    if (isDone) return;
    logic.tick(dt);
    if (spec.heat) sfxEvery(Sfx.bubble, 1.4, dt, volume: 0.35);
    if (logic.failed) finish(const Failed());
  }

  @override
  void paint(Canvas c) {
    drawRound(c, potCenter, potRadius + 16, const Color(0xFF5E6B73), rim: const Color(0xFF3E474D));
    // The food darkens as it cooks and shows scorch when it's too hot.
    final base = foodColor(spec.food);
    final cooked = Color.lerp(base, const Color(0xFF3B1E0E), logic.progress * (spec.heat ? 0.35 : 0))!;
    c.drawCircle(potCenter, potRadius, Paint()..color = cooked);
    // Swirl marks follow the stirring.
    final swirl = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0x33FFFFFF);
    for (var i = 0; i < 3; i++) {
      c.drawArc(Rect.fromCircle(center: potCenter, radius: 40.0 + i * 38), logic.turns * 2 * pi + i, 2.2, false, swirl);
    }
    if (spec.heat && logic.heatLevel > 0.5) drawSteam(c, potCenter.translate(0, -potRadius + 30), time, alpha: logic.heatLevel);
    if (guided) {
      c.drawCircle(
        potCenter,
        95,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xCCFFFFFF),
      );
      drawLabel(c, 'Follow the circle', potCenter.translate(0, potRadius + 40), size: 15);
    }
    // The wooden spoon.
    c.drawLine(_spoon, _spoon.translate(40, -110), Paint()
      ..color = const Color(0xFFA9713F)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round);
    c.drawOval(Rect.fromCenter(center: _spoon, width: 34, height: 48), Paint()..color = const Color(0xFFC08A55));

    // Progress, and the heat meter when it matters.
    final bar = Rect.fromLTWH(-150, 230, 300, 16);
    c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(8)), Paint()..color = const Color(0x33000000));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * logic.progress, bar.height), const Radius.circular(8)), Paint()..color = const Color(0xFF4E9A4B));
    if (spec.heat) {
      final heatBar = Rect.fromLTWH(-150, 268, 300, 16);
      c.drawRRect(RRect.fromRectAndRadius(heatBar, const Radius.circular(8)), Paint()..color = const Color(0x33000000));
      final hot = Color.lerp(const Color(0xFFF2B33D), const Color(0xFFD93B30), logic.heatLevel)!;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(heatBar.left, heatBar.top, heatBar.width * logic.heatLevel, heatBar.height), const Radius.circular(8)), Paint()..color = hot);
      drawLabel(c, logic.heatLevel >= 1 ? 'Too hot! Stir!' : 'Heat', Offset(0, heatBar.bottom + 18), size: 14, color: logic.heatLevel >= 1 ? const Color(0xFFD93B30) : const Color(0xFF4A3426));
    }
  }
}
