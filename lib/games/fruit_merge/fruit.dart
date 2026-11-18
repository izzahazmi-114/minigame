import 'dart:math';
import 'dart:ui';

import 'package:flame_forge2d/flame_forge2d.dart';

/// One step of the merge chain. Two fruits of the same type become the next.
class FruitType {
  const FruitType(this.name, this.radius, this.color, this.points);

  final String name;

  /// Radius in meters (the physics world unit).
  final double radius;
  final Color color;

  /// Points earned when this fruit is made by a merge.
  final int points;
}

const List<FruitType> fruitTypes = [
  FruitType('Blueberry', 0.32, Color(0xFF5B6FE8), 1),
  FruitType('Cherry', 0.42, Color(0xFFE0313F), 3),
  FruitType('Strawberry', 0.54, Color(0xFFFF6B8A), 6),
  FruitType('Lemon', 0.64, Color(0xFFF7D83A), 10),
  FruitType('Orange', 0.78, Color(0xFFFF9A2E), 15),
  FruitType('Apple', 0.92, Color(0xFF7BC74D), 21),
  FruitType('Peach', 1.06, Color(0xFFFFB38A), 28),
  FruitType('Coconut', 1.20, Color(0xFF9A6A4A), 36),
  FruitType('Pineapple', 1.36, Color(0xFFF2B630), 45),
  FruitType('Melon', 1.55, Color(0xFFB7E08A), 55),
  FruitType('Watermelon', 1.78, Color(0xFF2E9E4F), 66),
];

/// Draws a cute fruit centered on (0, 0). Used both for physics fruits and
/// for the preview of the next drop.
void paintFruit(Canvas canvas, int tier, {double opacity = 1}) {
  final type = fruitTypes[tier];
  final r = type.radius;
  final body = Paint()..color = type.color.withValues(alpha: opacity);
  final rim = Paint()
    ..color = const Color(0xFF3A2A1A).withValues(alpha: 0.35 * opacity)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.05;
  final shine = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.4 * opacity);
  final dark = Paint()..color = const Color(0xFF2B1D14).withValues(alpha: opacity);
  final leaf = Paint()..color = const Color(0xFF3FA34D).withValues(alpha: opacity);

  // Leaf on top.
  canvas.save();
  canvas.translate(r * 0.15, -r * 0.95);
  canvas.rotate(-0.5);
  canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 0.55, height: r * 0.25), leaf);
  canvas.restore();

  canvas.drawCircle(Offset.zero, r, body);
  canvas.drawCircle(Offset.zero, r, rim);
  canvas.drawCircle(Offset(-r * 0.38, -r * 0.38), r * 0.22, shine);

  // Face: eyes and a small smile.
  final eye = r * 0.09;
  canvas.drawCircle(Offset(-r * 0.3, 0), eye, dark);
  canvas.drawCircle(Offset(r * 0.3, 0), eye, dark);
  final smile = Paint()
    ..color = dark.color
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.03, r * 0.07)
    ..strokeCap = StrokeCap.round;
  canvas.drawArc(
    Rect.fromCenter(center: Offset(0, r * 0.12), width: r * 0.4, height: r * 0.3),
    0.3,
    pi - 0.6,
    false,
    smile,
  );
}

class Fruit extends BodyComponent {
  Fruit(this.tier, Vector2 position, {Vector2? velocity})
    : super(
        bodyDef: BodyDef(
          type: BodyType.dynamic,
          position: position,
          linearVelocity: velocity,
          angularDamping: 0.6,
        ),
        shapeSpecs: [
          ShapeSpec(
            Circle(radius: fruitTypes[tier].radius),
            ShapeDef(
              density: 1,
              material: SurfaceMaterial(friction: 0.5, restitution: 0.12),
            ),
          ),
        ],
      );

  final int tier;

  double get radius => fruitTypes[tier].radius;

  /// Seconds since this fruit was added.
  double age = 0;

  /// Set once the fruit has been merged and is about to be removed.
  bool merged = false;

  @override
  void update(double dt) {
    super.update(dt);
    age += dt;
  }

  @override
  void render(Canvas canvas) {
    // Pop in slightly when created.
    final grow = min(1.0, 0.6 + age * 4);
    if (grow < 1) {
      canvas.save();
      canvas.scale(grow);
      paintFruit(canvas, tier);
      canvas.restore();
    } else {
      paintFruit(canvas, tier);
    }
  }
}
