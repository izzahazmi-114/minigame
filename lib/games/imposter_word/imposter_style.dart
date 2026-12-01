import 'dart:async';

import 'package:flutter/material.dart';

import 'imposter_logic.dart';

/// Colours and shared pieces for the Imposter Word screens.
class IColors {
  static const Color deep = Color(0xFF0F2A2E);
  static const Color teal = Color(0xFF00897B);
  static const Color tealLight = Color(0xFF4DB6AC);
  static const Color coral = Color(0xFFFF7043);
  static const Color cream = Color(0xFFFFF3E0);
  static const Color card = Color(0x22FFFFFF);
  static const Color problem = Color(0xFFFF8A80);
  static const Color civilian = Color(0xFF43A047);
  static const Color imposter = Color(0xFFE53935);
  static const Color blank = Color(0xFF78909C);
}

IconData roleIcon(IRole r) => switch (r) {
  IRole.civilian => Icons.person,
  IRole.imposter => Icons.theater_comedy,
  IRole.blank => Icons.help_outline,
};

Color roleColor(IRole r) => switch (r) {
  IRole.civilian => IColors.civilian,
  IRole.imposter => IColors.imposter,
  IRole.blank => IColors.blank,
};

/// The character art for a role; the Blank has none and shows its icon.
class RoleArt extends StatelessWidget {
  const RoleArt({super.key, required this.role, this.height = 280, this.imageKey});

  final IRole role;
  final double height;
  final Key? imageKey;

  /// The art's width over its height.
  static const double aspect = 420 / 643;

  @override
  Widget build(BuildContext context) {
    final fallback = SizedBox(
      height: height,
      width: height * aspect,
      child: Icon(roleIcon(role), size: height * 0.5, color: roleColor(role)),
    );
    if (role == IRole.blank) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height * 0.06),
      child: Image.asset(
        'assets/imposter_word/${role.name}.png',
        key: imageKey,
        height: height,
        width: height * aspect,
        fit: BoxFit.cover,
        semanticLabel: role.title,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// A teal background with soft speech bubbles behind [child].
class IBackground extends StatelessWidget {
  const IBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF00695C), IColors.deep, Color(0xFF081719)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _BubblePainter())),
          child,
        ],
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x12FFFFFF);
    const spots = [(0.12, 0.18, 46.0), (0.86, 0.30, 60.0), (0.20, 0.72, 54.0), (0.80, 0.86, 40.0)];
    for (final (x, y, r) in spots) {
      final c = Offset(size.width * x, size.height * y);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: r * 2, height: r * 1.4), Radius.circular(r * 0.5)),
        paint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - r * 0.3, c.dy + r * 0.6)
          ..lineTo(c.dx - r * 0.5, c.dy + r * 1.0)
          ..lineTo(c.dx, c.dy + r * 0.6)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BubblePainter old) => false;
}

/// A big rounded button used across the Imposter Word screens.
class IButton extends StatelessWidget {
  const IButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = IColors.teal,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.arrow_forward, size: 22),
        label: Text(label),
      ),
    );
  }
}

/// Ignores taps for a moment after each one, so a quick double tap can't
/// skip a step or land on the next screen's button.
class TapGuard {
  Timer? _cool;

  /// Runs [action] unless a tap was taken in the last 400 ms.
  void run(VoidCallback action) {
    if (_cool?.isActive ?? false) return;
    _cool = Timer(const Duration(milliseconds: 400), () {});
    action();
  }

  void dispose() => _cool?.cancel();
}

/// Big centred white heading.
Widget iTitle(String text, {double size = 28, Key? key}) => Text(
  text,
  key: key,
  textAlign: TextAlign.center,
  style: TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w900),
);

/// Smaller centred hint under a heading.
Widget iHint(String text) => Text(
  text,
  textAlign: TextAlign.center,
  style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.35),
);
