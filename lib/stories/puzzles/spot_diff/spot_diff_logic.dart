import 'dart:ui';

class SpotDiffConfig {
  const SpotDiffConfig({required this.differences, this.radius = 22, this.topLabel = 'Real', this.bottomLabel = 'Copy'});

  /// Where the copy differs, relative to the centre of the copy.
  final List<Offset> differences;
  final double radius;
  final String topLabel;
  final String bottomLabel;
}

enum TapResult { found, miss, repeat }

/// Compare two images and tap where the copy is different.
class SpotDiff {
  SpotDiff(this.config);

  final SpotDiffConfig config;
  final Set<int> foundIndexes = {};

  /// A tap at [p], relative to the copy's centre.
  TapResult tap(Offset p) {
    for (var i = 0; i < config.differences.length; i++) {
      if ((p - config.differences[i]).distance <= config.radius) {
        return foundIndexes.add(i) ? TapResult.found : TapResult.repeat;
      }
    }
    return TapResult.miss;
  }

  int get found => foundIndexes.length;
  bool get solved => found == config.differences.length;
}
