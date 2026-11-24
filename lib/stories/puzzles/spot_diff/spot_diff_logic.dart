import 'dart:ui';

class SpotDiffConfig {
  /// Two drawings (signatures) with marks at [differences].
  const SpotDiffConfig({required List<Offset> differences, this.radius = 22, this.topLabel = 'Real', this.bottomLabel = 'Copy'})
    // A private field can't be a named initialising formal.
    // ignore: prefer_initializing_formals
    : _differences = differences,
      topLines = null,
      bottomLines = null;

  /// Two documents, line by line. The differences are the lines that
  /// changed, and tapping anywhere on a changed line finds it.
  const SpotDiffConfig.lines({required List<String> this.topLines, required List<String> this.bottomLines, this.radius = 11, this.topLabel = 'Original', this.bottomLabel = 'Copy'})
    : _differences = const [];

  final List<Offset> _differences;
  final double radius;
  final String topLabel;
  final String bottomLabel;
  final List<String>? topLines;
  final List<String>? bottomLines;

  /// Where line [i] of a document sits, relative to the card's centre.
  static Offset lineOffset(int i) => Offset(0, -78 + i * 22.0);

  /// Where the copy differs, relative to the centre of the copy.
  List<Offset> get differences {
    final a = topLines;
    final b = bottomLines;
    if (a == null || b == null) return _differences;
    return [for (var i = 0; i < a.length && i < b.length; i++) if (a[i] != b[i]) lineOffset(i)];
  }
}

enum TapResult { found, miss, repeat }

/// Compare two images and tap where the copy is different.
class SpotDiff {
  SpotDiff(this.config);

  final SpotDiffConfig config;
  final Set<int> foundIndexes = {};

  /// A tap at [p], relative to the copy's centre.
  TapResult tap(Offset p) {
    final diffs = config.differences;
    for (var i = 0; i < diffs.length; i++) {
      if ((p - diffs[i]).distance <= config.radius) {
        return foundIndexes.add(i) ? TapResult.found : TapResult.repeat;
      }
    }
    return TapResult.miss;
  }

  int get found => foundIndexes.length;
  bool get solved => found == config.differences.length;
}
