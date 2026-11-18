import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/painting.dart';

/// A label like "+5" that pops up, drifts upward and fades. Sizes are in the
/// world's own units.
class FloatingText extends Component {
  FloatingText(
    this.text, {
    required Vector2 at,
    this.color = const Color(0xFFFFFFFF),
    this.fontSize = 22,
    this.rise = 50,
    this.life = 0.9,
  }) : _start = at.clone();

  final String text;
  final Color color;
  final double fontSize;
  final double rise;
  final double life;
  final Vector2 _start;
  double _t = 0;
  TextPainter? _painter;

  @override
  void update(double dt) {
    _t += dt;
    if (_t >= life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final p = (_t / life).clamp(0.0, 1.0);
    // Overshoot then settle, so it "pops" in.
    final pop = p < 0.2 ? 0.6 + sin(p / 0.2 * pi / 2) * 0.6 : 1.2 - min(0.2, (p - 0.2) * 0.8);
    final alpha = p < 0.6 ? 1.0 : 1 - (p - 0.6) / 0.4;
    final painter = _painter ??= TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Color(0x88000000), blurRadius: 4, offset: Offset(0, 2))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(_start.x, _start.y - rise * Curves.easeOut.transform(p));
    canvas.scale(pop);
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
    canvas.restore();
  }
}
