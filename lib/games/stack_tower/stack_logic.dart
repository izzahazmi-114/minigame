import 'dart:math';

/// A placed block, described by its center and width.
class Block {
  const Block(this.x, this.width);

  final double x;
  final double width;

  double get left => x - width / 2;
  double get right => x + width / 2;
}

class DropResult {
  const DropResult({required this.placed, this.perfect = false, this.cutLeft, this.cutRight});

  /// The new top block, or null if the drop missed the tower.
  final Block? placed;
  final bool perfect;

  /// The piece that was sliced off and falls away, if any.
  final double? cutLeft;
  final double? cutRight;

  bool get missed => placed == null;
}

/// The rules of Stack Tower, with no drawing code.
class StackTower {
  StackTower() {
    reset();
  }

  static const double startWidth = 220;

  /// Drops within this distance of the block below snap into place.
  static const double perfectTolerance = 6;

  /// Width regained after [growAfter] perfect drops in a row.
  static const double growAmount = 14;
  static const int growAfter = 3;

  final List<Block> blocks = [];
  int perfectStreak = 0;

  Block get top => blocks.last;
  int get height => blocks.length - 1;

  void reset() {
    blocks
      ..clear()
      ..add(const Block(0, startWidth));
    perfectStreak = 0;
  }

  /// Drops a block of the current top's width centered at [x].
  DropResult drop(double x) {
    final below = top;
    final width = below.width;

    if ((x - below.x).abs() <= perfectTolerance) {
      perfectStreak++;
      var newWidth = width;
      if (perfectStreak % growAfter == 0) newWidth = min(startWidth, width + growAmount);
      final block = Block(below.x, newWidth);
      blocks.add(block);
      return DropResult(placed: block, perfect: true);
    }

    perfectStreak = 0;
    final left = max(x - width / 2, below.left);
    final right = min(x + width / 2, below.right);
    if (right <= left) return const DropResult(placed: null);

    final block = Block((left + right) / 2, right - left);
    blocks.add(block);
    final cutOnRight = x > below.x;
    return DropResult(
      placed: block,
      cutLeft: cutOnRight ? right : x - width / 2,
      cutRight: cutOnRight ? x + width / 2 : left,
    );
  }

  /// Sliding speed in pixels per second for the next block.
  double get speed => min(150 + height * 7, 430).toDouble();
}
