import 'dart:math';

import 'package:flutter/material.dart';

import 'werewolf_logic.dart';

/// Colours and shared pieces for the Werewolf screens.
class WColors {
  static const Color night = Color(0xFF0D1030);
  static const Color nightLight = Color(0xFF1F2560);
  static const Color moon = Color(0xFFFFF1C1);
  static const Color day = Color(0xFFFFE0A3);
  static const Color dayDeep = Color(0xFFE08A3C);
  static const Color blood = Color(0xFFE53935);
  static const Color village = Color(0xFF43A047);
  static const Color wolves = Color(0xFFC62828);
  static const Color tanner = Color(0xFF8D6E63);
  static const Color card = Color(0x22FFFFFF);
}

String roleEmoji(Role r) => switch (r) {
  Role.werewolf => '🐺',
  Role.seer => '🔮',
  Role.doctor => '🩺',
  Role.hunter => '🏹',
  Role.villager => '🧑‍🌾',
  Role.tanner => '😵',
  Role.godfather => '🎩',
  Role.silencer => '🤐',
  Role.vigilante => '🔫',
  Role.bodyguard => '🛡️',
};

/// The role's card art (it has the role name printed on it).
String roleArt(Role r) => 'assets/werewolf/${r.name}.png';

/// A role's picture at [height], rounded like a card.
class RolePicture extends StatelessWidget {
  const RolePicture({
    super.key,
    required this.role,
    this.height = 300,
    this.imageKey,
  });

  final Role role;
  final double height;
  final Key? imageKey;

  /// The art's width over its height.
  static const double aspect = 210 / 374;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height * 0.05),
    child: Image.asset(
      roleArt(role),
      key: imageKey,
      height: height,
      width: height * aspect,
      fit: BoxFit.cover,
      semanticLabel: role.title,
      filterQuality: FilterQuality.medium,
      // Falls back to the emoji if the picture can't be loaded.
      errorBuilder: (_, _, _) => SizedBox(
        height: height,
        width: height * aspect,
        child: Center(
          child: Text(
            roleEmoji(role),
            style: TextStyle(fontSize: height * 0.3),
          ),
        ),
      ),
    ),
  );
}

Color teamColor(Team t) => switch (t) {
  Team.village => WColors.village,
  Team.wolves => WColors.wolves,
  Team.tanner => WColors.tanner,
};

String teamName(Team t) => switch (t) {
  Team.village => 'Village team',
  Team.wolves => 'Werewolf team',
  Team.tanner => 'On your own',
};

/// A moonlit night sky (or a warm day sky when [day]) behind [child].
class WSky extends StatelessWidget {
  const WSky({super.key, required this.child, this.day = false});

  final Widget child;
  final bool day;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 900),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: day
              ? const [Color(0xFFFFC371), Color(0xFFE07A3C), Color(0xFF6D3A1F)]
              : const [Color(0xFF05061A), WColors.night, WColors.nightLight],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _SkyPainter(day: day)),
          ),
          child,
        ],
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({required this.day});

  final bool day;

  @override
  void paint(Canvas canvas, Size size) {
    if (day) {
      // Tucked into the corner, behind the app bar, so it never covers text.
      final sun = Offset(size.width - 34, 34);
      canvas.drawCircle(sun, 44, Paint()..color = const Color(0x33FFF59D));
      canvas.drawCircle(sun, 22, Paint()..color = const Color(0xFFFFF59D));
      return;
    }
    final rng = Random(11);
    for (var i = 0; i < 70; i++) {
      final p = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height * 0.6,
      );
      canvas.drawCircle(
        p,
        0.5 + rng.nextDouble() * 1.2,
        Paint()
          ..color = Colors.white.withValues(
            alpha: 0.25 + rng.nextDouble() * 0.5,
          ),
      );
    }
    // Tucked into the corner, behind the app bar, so it never covers text.
    final moon = Offset(size.width - 34, 34);
    canvas.drawCircle(moon, 40, Paint()..color = const Color(0x22FFF1C1));
    canvas.drawCircle(moon, 22, Paint()..color = WColors.moon);
    canvas.drawCircle(
      moon.translate(-6, -4),
      4,
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawCircle(
      moon.translate(7, 6),
      3,
      Paint()..color = const Color(0x22000000),
    );
    // Pine trees along the bottom.
    final tree = Paint()..color = const Color(0xFF070918);
    for (var x = -20.0; x < size.width + 40; x += 46) {
      final h = 70 + (x * 7 % 50);
      final base = size.height;
      canvas.drawPath(
        Path()
          ..moveTo(x, base)
          ..lineTo(x + 24, base - h)
          ..lineTo(x + 48, base)
          ..close(),
        tree,
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.day != day;
}

/// A big role card: picture, name, team and what the role does.
class RoleCard extends StatelessWidget {
  const RoleCard({super.key, required this.role, this.extra});

  final Role role;

  /// An extra line, like the Werewolf pack.
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final c = teamColor(role.team);
    return Container(
      width: 280,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            c.withValues(alpha: 0.95),
            Color.lerp(c, Colors.black, 0.55)!,
          ],
        ),
        border: Border.all(
          color: WColors.moon.withValues(alpha: 0.8),
          width: 3,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RolePicture(
            role: role,
            height: 300,
            imageKey: Key('ww_role_${role.name}'),
          ),
          const SizedBox(height: 12),
          Text(
            teamName(role.team),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            role.power,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.35,
            ),
          ),
          if (extra != null) ...[
            const SizedBox(height: 12),
            Text(
              extra!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: WColors.moon,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A big rounded button used across the Werewolf screens.
class WButton extends StatelessWidget {
  const WButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = const Color(0xFF5C6BC0),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.arrow_forward, size: 22),
        label: Text(label),
      ),
    );
  }
}
