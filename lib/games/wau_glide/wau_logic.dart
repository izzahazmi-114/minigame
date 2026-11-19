import 'dart:math';

/// A pair of trees with a gap to fly through.
class TreeGap {
  TreeGap(this.x, this.gapY, this.gapSize);

  double x;

  /// Centre of the opening.
  final double gapY;
  final double gapSize;
  bool passed = false;

  /// A ketupat floating in the gap, until collected.
  bool hasTreat = false;
}

/// The rules of Wau Glide, with no drawing code.
///
/// The kite stays at [kiteX] while trees scroll left. Gravity pulls it
/// down; each tap gives it a lift. Touching a tree or the ground ends the
/// flight. Positions are screen units with y growing downward.
class WauGlide {
  WauGlide({Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  final Random _rng;

  static const double kiteX = -90;
  static const double kiteRadius = 15;
  static const double gravity = 1500;
  static const double lift = -470;
  static const double groundY = 300;
  static const double ceilingY = -360;
  static const double treeWidth = 62;
  static const double spacing = 230;

  final List<TreeGap> trees = [];
  double y = -40;
  double vy = 0;
  double distance = 0;
  int passed = 0;
  int treats = 0;
  bool crashed = false;
  bool started = false;

  void reset() {
    trees.clear();
    y = -40;
    vy = 0;
    distance = 0;
    passed = 0;
    treats = 0;
    crashed = false;
    started = false;
    for (var i = 0; i < 4; i++) {
      _addTree(260 + i * spacing);
    }
  }

  double get speed => min(260, 150 + passed * 3.0);
  double get gapSize => max(150, 210 - passed * 2.0);

  void _addTree(double x) {
    final gap = gapSize;
    final margin = gap / 2 + 40;
    final gy = ceilingY + margin + _rng.nextDouble() * (groundY - ceilingY - 2 * margin);
    trees.add(TreeGap(x, gy, gap)..hasTreat = _rng.nextDouble() < 0.3);
  }

  void flap() {
    if (crashed) return;
    started = true;
    vy = lift;
  }

  /// The kite's tilt in radians, nose up when rising.
  double get tilt => (vy / 900).clamp(-0.5, 0.7);

  /// Advances [dt] seconds. Returns how many gaps were passed this step.
  int step(double dt) {
    if (crashed) return 0;
    if (!started) {
      // Bob gently until the first tap.
      y = -40 + sin(distance * 0.02) * 8;
      distance += 60 * dt;
      return 0;
    }
    vy += gravity * dt;
    y += vy * dt;
    if (y < ceilingY + kiteRadius) {
      y = ceilingY + kiteRadius;
      vy = 0;
    }
    final dx = speed * dt;
    distance += dx;
    var gained = 0;
    for (final t in trees) {
      t.x -= dx;
      if (!t.passed && t.x + treeWidth / 2 < kiteX - kiteRadius) {
        t.passed = true;
        passed++;
        gained++;
      }
      if (t.hasTreat && (t.x - kiteX).abs() < kiteRadius + 10 && (t.gapY - y).abs() < kiteRadius + 12) {
        t.hasTreat = false;
        treats++;
      }
    }
    trees.removeWhere((t) => t.x < -320);
    while (trees.last.x < 420) {
      _addTree(trees.last.x + spacing);
    }

    if (y + kiteRadius >= groundY) {
      y = groundY - kiteRadius;
      crashed = true;
    }
    for (final t in trees) {
      if (_hits(t)) crashed = true;
    }
    return gained;
  }

  bool _hits(TreeGap t) {
    // Circle against the two trunks, with a little forgiveness.
    final r = kiteRadius - 3;
    final left = t.x - treeWidth / 2, right = t.x + treeWidth / 2;
    final cx = kiteX.clamp(left, right);
    final top = t.gapY - t.gapSize / 2, bottom = t.gapY + t.gapSize / 2;
    for (final (y0, y1) in [(ceilingY - 400, top), (bottom, groundY + 400)]) {
      final cy = y.clamp(y0, y1);
      if ((kiteX - cx) * (kiteX - cx) + (y - cy) * (y - cy) < r * r) return true;
    }
    return false;
  }
}
