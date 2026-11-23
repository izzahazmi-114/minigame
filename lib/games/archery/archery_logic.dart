import 'dart:math';
import 'dart:ui' show Offset;

/// One arrow in the target. [at] is in centimetres from the centre
/// (+y is down).
class ArrowHit {
  const ArrowHit(this.at, this.points, {this.x = false});
  final Offset at;
  final int points;

  /// Inside the small inner ring: a 10, and the tie-breaker "X".
  final bool x;
}

/// The rules of Archery, with no drawing code.
///
/// Ten arrows. The target moves back every few arrows. While you aim, your
/// sight sways a little (more the longer you hold), and the wind pushes the
/// arrow sideways on the way.
class Archery {
  Archery({Random? rng}) : _rng = rng ?? Random() {
    _newWind();
  }

  /// Target face radius in cm (a 122 cm face). Each ring is 6.1 cm.
  static const double faceR = 61;
  static const double ringW = 6.1;
  static const int arrows = 10;

  /// Distance in metres for each arrow.
  static const List<int> distances = [20, 20, 20, 40, 40, 40, 60, 60, 70, 70];

  final Random _rng;
  final List<ArrowHit> hits = [];

  /// Wind across the range in m/s: + blows to the right.
  double wind = 0;

  /// Your aim point on the target in cm, before sway.
  Offset aim = Offset.zero;

  /// How long you've been holding the bow drawn, or null.
  double? holding;
  double _swayPhase = 0;

  int get shot => hits.length;
  bool get over => shot >= arrows;
  int get distance => distances[min(shot, arrows - 1)];
  int get total => hits.fold(0, (s, h) => s + h.points);
  int get xCount => hits.where((h) => h.x).length;

  /// Hits at the current distance (shown on the target).
  List<ArrowHit> get hitsHere {
    final out = <ArrowHit>[];
    for (var i = hits.length - 1; i >= 0 && distances[i] == distance; i--) {
      out.add(hits[i]);
    }
    return out;
  }

  void _newWind() {
    final strength = switch (distance) { 20 => 2.0, 40 => 3.5, _ => 5.0 };
    wind = ((_rng.nextDouble() * 2 - 1) * strength * 10).roundToDouble() / 10;
  }

  /// Points for an arrow landing [r] cm from the centre.
  static int pointsAt(double r) => r > faceR ? 0 : max(1, 10 - (r / ringW).floor());

  /// How far the sight sways, in cm. It settles for the first second and a
  /// half, then your arm tires after four.
  double get swayAmount {
    final t = holding ?? 0;
    final base = 3 + distance * 0.08;
    final settle = t < 1.5 ? 1.8 - 0.8 * (t / 1.5) : 1.0;
    final tired = t > 4 ? (t - 4) * 3 : 0.0;
    return base * settle + tired;
  }

  /// The sway right now: a slow wobble, never quite repeating.
  Offset get sway {
    final a = swayAmount;
    final p = _swayPhase;
    return Offset(a * (sin(p * 1.3) * 0.7 + sin(p * 3.1) * 0.3), a * (cos(p * 1.7) * 0.7 + sin(p * 2.3 + 1) * 0.3));
  }

  /// Where an arrow would go if you let go right now (before wind).
  Offset get sightPoint => aim + sway;

  /// How far the wind will push an arrow, in cm (ignoring gusts).
  double get windDrift => wind * distance * 0.15;

  void startDraw(Offset startAim) {
    if (over) return;
    aim = startAim;
    holding = 0;
  }

  void moveAim(Offset delta) {
    if (holding == null) return;
    final next = aim + delta;
    // Don't let the sight wander off the edge of the world.
    aim = Offset(next.dx.clamp(-150, 150).toDouble(), next.dy.clamp(-150, 150).toDouble());
  }

  void update(double dt) {
    final h = holding;
    _swayPhase += dt * (h == null ? 0.5 : 1.0);
    if (h != null) holding = h + dt;
  }

  /// Lets the arrow go. The wind gusts a little, so even a perfect allowance
  /// isn't a sure 10.
  ArrowHit release() {
    final gust = 1 + (_rng.nextDouble() - 0.5) * 0.3;
    final at = sightPoint + Offset(windDrift * gust, 0);
    final r = at.distance;
    final hit = ArrowHit(at, pointsAt(r), x: r <= ringW / 2);
    hits.add(hit);
    holding = null;
    if (!over) _newWind();
    return hit;
  }
}
