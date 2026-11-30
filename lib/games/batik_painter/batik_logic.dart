import 'dart:math';
import 'dart:ui';

enum SectionResult { weak, good, perfect, bleed }

enum Motif { flower, leaf, wau }

/// Batik dye colours: indigo, maroon, ochre, teal, soga brown and friends.
const List<Color> batikPalette = [
  Color(0xFF2E3A8C),
  Color(0xFF8E2B3C),
  Color(0xFFD99A2B),
  Color(0xFF1F8A82),
  Color(0xFF8B5A2B),
  Color(0xFFC2185B),
  Color(0xFF4E7D32),
  Color(0xFF5E35B1),
];

/// One wax-outlined area of the cloth.
class BatikSection {
  BatikSection(this.outline, this.center, this.color);

  final List<Offset> outline;

  /// A point well inside the section.
  final Offset center;
  final Color color;
  double fill = 0;
  SectionResult? result;

  /// Where the dye was dropped.
  Offset? dropAt;

  bool get done => result != null;

  /// Point-in-polygon by ray casting.
  bool contains(Offset p) {
    var inside = false;
    for (var i = 0, j = outline.length - 1; i < outline.length; j = i++) {
      final a = outline[i], b = outline[j];
      if ((a.dy > p.dy) != (b.dy > p.dy) && p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
        inside = !inside;
      }
    }
    return inside;
  }
}

Motif motifFor(int number) => Motif.values[(number - 1) % Motif.values.length];

/// The sections of cloth [number] (1-based). All fit in the square -180..180.
List<BatikSection> buildCloth(int number, Random rng) {
  final count = min(4 + number, 10);
  final colors = [...batikPalette]..shuffle(rng);
  Color colorAt(int i) => colors[i % colors.length];
  return switch (motifFor(number)) {
    Motif.flower => _flower(count, colorAt),
    Motif.leaf => _leaf(count, colorAt),
    Motif.wau => _wau(count, colorAt),
  };
}

/// A round centre with petals around it.
List<BatikSection> _flower(int count, Color Function(int) colorAt) {
  final petals = count - 1;
  final out = <BatikSection>[
    BatikSection([for (var i = 0; i < 24; i++) Offset.fromDirection(i / 24 * pi * 2, 44)], Offset.zero, colorAt(0)),
  ];
  const rIn = 56.0, rOut = 172.0;
  final half = pi / petals * 0.86;
  for (var k = 0; k < petals; k++) {
    final a = k / petals * pi * 2 - pi / 2;
    final pts = <Offset>[];
    // Petal: widest two thirds of the way out, rounded at the tip.
    for (var i = 0; i <= 12; i++) {
      final t = i / 12;
      final r = rIn + (rOut - rIn) * t;
      final w = half * sin(pi * min(1.0, t * 0.75 + 0.1));
      pts.add(Offset.fromDirection(a - w, r));
    }
    for (var i = 12; i >= 0; i--) {
      final t = i / 12;
      final r = rIn + (rOut - rIn) * t;
      final w = half * sin(pi * min(1.0, t * 0.75 + 0.1));
      pts.add(Offset.fromDirection(a + w, r));
    }
    out.add(BatikSection(pts, Offset.fromDirection(a, (rIn + rOut) / 2), colorAt(k + 1)));
  }
  return out;
}

/// A leaf split into bands across its spine.
List<BatikSection> _leaf(int count, Color Function(int) colorAt) {
  const top = -172.0, bottom = 172.0, maxHalf = 118.0;
  double halfWidth(double y) => maxHalf * sin(pi * (y - top) / (bottom - top)) + 2;
  final out = <BatikSection>[];
  for (var k = 0; k < count; k++) {
    final y0 = top + (bottom - top) * k / count;
    final y1 = top + (bottom - top) * (k + 1) / count;
    final pts = <Offset>[];
    for (var i = 0; i <= 6; i++) {
      final y = y0 + (y1 - y0) * i / 6;
      pts.add(Offset(halfWidth(y), y));
    }
    for (var i = 6; i >= 0; i--) {
      final y = y0 + (y1 - y0) * i / 6;
      pts.add(Offset(-halfWidth(y), y));
    }
    out.add(BatikSection(pts, Offset(0, (y0 + y1) / 2), colorAt(k)));
  }
  return out;
}

/// A wau kite, cut into slices fanning out from its middle.
List<BatikSection> _wau(int count, Color Function(int) colorAt) {
  const corners = [Offset(0, -176), Offset(150, -40), Offset(0, 176), Offset(-150, -40)];
  const hub = Offset(0, -30);
  // Walk the outline at even angles round the hub.
  Offset edgeAt(double angle) {
    final dir = Offset(cos(angle), sin(angle));
    var best = double.infinity;
    for (var i = 0; i < corners.length; i++) {
      final a = corners[i], b = corners[(i + 1) % corners.length];
      final e = b - a;
      final denom = dir.dx * e.dy - dir.dy * e.dx;
      if (denom.abs() < 1e-9) continue;
      final w = a - hub;
      final t = (w.dx * e.dy - w.dy * e.dx) / denom;
      final u = (w.dx * dir.dy - w.dy * dir.dx) / denom;
      if (t > 0 && u >= 0 && u <= 1) best = min(best, t);
    }
    return hub + dir * best;
  }

  final out = <BatikSection>[];
  for (var k = 0; k < count; k++) {
    final a0 = k / count * pi * 2 - pi / 2;
    final a1 = (k + 1) / count * pi * 2 - pi / 2;
    final pts = <Offset>[hub, for (var i = 0; i <= 8; i++) edgeAt(a0 + (a1 - a0) * i / 8)];
    final mid = (a0 + a1) / 2;
    final center = hub + (edgeAt(mid) - hub) * 0.5;
    out.add(BatikSection(pts, center, colorAt(k)));
  }
  return out;
}

enum BatikEvent { bleed, clothDone, timeUp, gameOver }

/// The rules of Batik Painter, with no drawing code. Hold on a section to
/// spread the dye; let go when it's full. Hold too long and it bleeds.
class BatikPainter {
  BatikPainter({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  static const double goodAt = 0.85;
  static const double perfectAt = 0.95;
  static const int weakPoints = 20;
  static const int goodPoints = 50;
  static const int perfectPoints = 100;
  static const int startLives = 3;

  final Random _rng;
  int lives = startLives;
  int cloth = 1;
  List<BatikSection> sections = [];
  double timeLeft = 0;

  /// Index of the section being dyed.
  int? active;
  int perfects = 0;
  int clothsDone = 0;
  int points = 0;

  double get spreadRate => min(0.55 + 0.08 * (cloth - 1), 1.3);
  bool get over => lives <= 0;
  double get clothTime => 4.0 + 1.8 * sections.length;

  void reset() {
    lives = startLives;
    cloth = 1;
    perfects = 0;
    clothsDone = 0;
    points = 0;
    _startCloth();
  }

  void _startCloth() {
    sections = buildCloth(cloth, _rng);
    timeLeft = clothTime;
    active = null;
  }

  /// Starts dyeing the unfinished section under [p]. False if there is none.
  bool press(Offset p) {
    if (over || active != null) return false;
    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      if (!s.done && s.contains(p)) {
        active = i;
        s.dropAt = p;
        return true;
      }
    }
    return false;
  }

  /// Stops the dye and grades the section. Null if nothing was being dyed.
  SectionResult? release() {
    final i = active;
    if (i == null) return null;
    active = null;
    final s = sections[i];
    final r = s.fill < goodAt
        ? SectionResult.weak
        : s.fill < perfectAt
        ? SectionResult.good
        : SectionResult.perfect;
    s.result = r;
    points += switch (r) {
      SectionResult.weak => weakPoints,
      SectionResult.good => goodPoints,
      _ => perfectPoints,
    };
    if (r == SectionResult.perfect) perfects++;
    return r;
  }

  List<BatikEvent> step(double dt) {
    final events = <BatikEvent>[];
    if (over) return events;
    timeLeft -= dt;

    final i = active;
    if (i != null) {
      final s = sections[i];
      s.fill += spreadRate * dt;
      if (s.fill > 1.0) {
        s.result = SectionResult.bleed;
        active = null;
        lives--;
        events.add(BatikEvent.bleed);
        if (over) return events..add(BatikEvent.gameOver);
      }
    }

    if (sections.every((s) => s.done)) {
      points += max(0, timeLeft.ceil()) * 5;
      clothsDone++;
      cloth++;
      _startCloth();
      events.add(BatikEvent.clothDone);
    } else if (timeLeft <= 0) {
      lives--;
      active = null;
      events.add(BatikEvent.timeUp);
      if (over) return events..add(BatikEvent.gameOver);
      cloth++;
      _startCloth();
    }
    return events;
  }
}
