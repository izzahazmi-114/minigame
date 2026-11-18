import 'package:flutter/material.dart';

import '../games/fruit_merge/fruit.dart';
import '../games/fruit_merge/fruit_merge_game.dart';
import '../games/orbit_hop/orbit_hop_game.dart';
import 'game_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14152B),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SizedBox(height: 24),
                const Text(
                  'Mini Games',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pick a game',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 32),
                _GameCard(
                  title: 'Orbit Hop',
                  subtitle: 'Tap to jump between spinning planets. Time it right or drift into space.',
                  icon: Icons.public,
                  colors: const [Color(0xFF7C5CFF), Color(0xFFFF4FD8)],
                  onTap: () => _open(context, _orbitHop()),
                ),
                const SizedBox(height: 16),
                _GameCard(
                  title: 'Fruit Merge Garden',
                  subtitle: 'Drop fruits in the crate. Two of a kind merge into a bigger one. Don\'t overflow!',
                  icon: Icons.local_florist,
                  colors: const [Color(0xFF3FA34D), Color(0xFFFFB347)],
                  onTap: () => _open(context, _fruitMerge()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Widget _orbitHop() => GameScreen(
    game: OrbitHopGame(),
    title: 'Orbit Hop',
    accent: const Color(0xFF7C5CFF),
    howToPlay: 'Tap anywhere to jump',
  );

  Widget _fruitMerge() {
    final game = FruitMergeGame();
    return GameScreen(
      game: game,
      title: 'Fruit Merge Garden',
      accent: const Color(0xFF3FA34D),
      howToPlay: 'Drag to aim, release to drop',
      extraHud: _NextFruit(next: game.nextTier),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(gradient: LinearGradient(colors: colors)),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, size: 56, color: Colors.white),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: Colors.white, fontSize: 14)),
                  ],
                ),
              ),
              const Icon(Icons.play_circle_fill, color: Colors.white, size: 36),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small "next fruit" bubble shown under the score bar.
class _NextFruit extends StatelessWidget {
  const _NextFruit({required this.next});

  final ValueNotifier<int> next;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          ValueListenableBuilder<int>(
            valueListenable: next,
            builder: (_, tier, _) => CustomPaint(size: const Size(32, 32), painter: _FruitPainter(tier)),
          ),
        ],
      ),
    );
  }
}

class _FruitPainter extends CustomPainter {
  _FruitPainter(this.tier);

  final int tier;

  @override
  void paint(Canvas canvas, Size size) {
    // Fruits are drawn in meters; scale so the biggest starting fruit fills the bubble.
    final scale = size.width / 2 / (fruitTypes[4].radius * 1.15);
    canvas.translate(size.width / 2, size.height / 2 + 1);
    canvas.scale(scale);
    paintFruit(canvas, tier);
  }

  @override
  bool shouldRepaint(_FruitPainter old) => old.tier != tier;
}
