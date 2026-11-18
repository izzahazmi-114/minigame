import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart' hide World;

import 'fruit.dart';
import 'fruit_merge_game.dart';

/// The wooden crate the fruits fall into: a floor and two walls.
class Jar extends BodyComponent {
  Jar()
    : super(
        priority: -1,
        bodyDef: BodyDef(),
        shapeSpecs: [
          // Floor: its top edge is at y = 0.
          ShapeSpec(
            Polygon.offsetBox(halfW + wall, wall, center: Vector2(0, wall)),
            _def(),
          ),
          // Left and right walls, from the floor up to wallTop.
          ShapeSpec(
            Polygon.offsetBox(wall / 2, height / 2, center: Vector2(-halfW - wall / 2, -height / 2)),
            _def(),
          ),
          ShapeSpec(
            Polygon.offsetBox(wall / 2, height / 2, center: Vector2(halfW + wall / 2, -height / 2)),
            _def(),
          ),
        ],
      );

  static const double halfW = FruitMergeGame.halfWidth;
  static const double height = -FruitMergeGame.wallTop;
  static const double wall = 0.3;

  static ShapeDef _def() => ShapeDef(material: SurfaceMaterial(friction: 0.6, restitution: 0.05));

  final Paint _inside = Paint()..color = const Color(0x66FFFFFF);
  final Paint _wood = Paint()..color = const Color(0xFFB07A4A);
  final Paint _woodDark = Paint()..color = const Color(0xFF8A5A33);

  @override
  void render(Canvas canvas) {
    canvas.drawRect(Rect.fromLTRB(-halfW, -height, halfW, 0), _inside);
    final floor = Rect.fromLTRB(-halfW - wall, 0, halfW + wall, wall * 2);
    final left = Rect.fromLTRB(-halfW - wall, -height, -halfW, 0);
    final right = Rect.fromLTRB(halfW, -height, halfW + wall, 0);
    for (final r in [floor, left, right]) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(0.08)), _wood);
    }
    // Plank lines on the floor.
    for (var x = -halfW; x < halfW; x += 1.2) {
      canvas.drawRect(Rect.fromLTWH(x, wall * 0.9, 0.04, wall * 0.5), _woodDark);
    }
  }
}

/// Draws the aim line, the fruit waiting to drop, and the danger line.
class DropGuide extends Component with HasGameReference<FruitMergeGame> {
  DropGuide() : super(priority: 5);

  final Paint _line = Paint()
    ..color = const Color(0x553A2A1A)
    ..strokeWidth = 0.04;
  final Paint _danger = Paint()..strokeWidth = 0.06;

  @override
  void render(Canvas canvas) {
    final g = game;
    final x = g.clampedAimX;

    if (!g.isGameOver.value) {
      for (var y = FruitMergeGame.spawnY; y < 0; y += 0.4) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 0.2), _line);
      }
      canvas.save();
      canvas.translate(x, FruitMergeGame.spawnY);
      paintFruit(canvas, g.currentTier, opacity: g.canDrop ? 1 : 0.4);
      canvas.restore();
    }

    // The danger line turns red and blinks while fruit is above it.
    final warn = g.dangerTime > 0;
    final blink = warn && (g.elapsed * 6).floor().isEven;
    _danger.color = warn
        ? (blink ? const Color(0xFFE53935) : const Color(0x88E53935))
        : const Color(0x44E53935);
    const halfW = FruitMergeGame.halfWidth;
    for (var dx = -halfW; dx < halfW; dx += 0.5) {
      canvas.drawLine(
        Offset(dx, FruitMergeGame.dangerY),
        Offset(dx + 0.3, FruitMergeGame.dangerY),
        _danger,
      );
    }
  }
}
