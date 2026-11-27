import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../art/foods.dart';
import '../engine/cook_data.dart';
import 'cook_theme.dart';

/// The finished dish, its stars and Nenek's note, before it goes into the
/// recipe book.
class PlateUpView extends StatefulWidget {
  const PlateUpView({super.key, required this.dish, required this.stars, required this.note, required this.onDone});

  final FoodId dish;
  final int stars;
  final String note;
  final VoidCallback onDone;

  @override
  State<PlateUpView> createState() => _PlateUpViewState();
}

class _PlateUpViewState extends State<PlateUpView> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();

  @override
  void initState() {
    super.initState();
    Sound.play(Sfx.star);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CookColors.cream,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final dishSize = (box.maxHeight * 0.36).clamp(120.0, 300.0);
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ScaleTransition(
                      scale: CurvedAnimation(parent: _pop, curve: Curves.easeOutBack),
                      child: SizedBox(width: dishSize, height: dishSize, child: CustomPaint(painter: _DishPainter(widget.dish))),
                    ),
                    const SizedBox(height: 16),
                    Text('★' * widget.stars, style: const TextStyle(color: CookColors.gold, fontSize: 40, letterSpacing: 4)),
                    if (widget.stars < 3) Text('☆' * (3 - widget.stars), style: TextStyle(color: CookColors.gold.withValues(alpha: 0.4), fontSize: 24)),
                    const SizedBox(height: 16),
                    Text(
                      widget.note,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: CookColors.ink, fontSize: 18, fontStyle: FontStyle.italic, height: 1.4),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      key: const Key('plate_done'),
                      onPressed: widget.onDone,
                      style: FilledButton.styleFrom(backgroundColor: CookColors.leaf, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14)),
                      icon: const Icon(Icons.menu_book_rounded),
                      label: const Text('Add to the recipe book', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DishPainter extends CustomPainter {
  _DishPainter(this.dish);

  final FoodId dish;

  @override
  void paint(Canvas canvas, Size size) => drawFood(canvas, dish, Offset.zero & size);

  @override
  bool shouldRepaint(_DishPainter old) => old.dish != dish;
}
