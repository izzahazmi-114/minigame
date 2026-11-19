import 'dart:math';
import 'dart:ui' show Offset;

/// A fold line through [a] and [b]. Paper on the [moving] side of the line
/// flips over onto the other side.
class FoldLine {
  const FoldLine(this.a, this.b, this.movingSign);

  final Offset a;
  final Offset b;

  /// Which side moves: the sign of [side] for points that flip.
  final int movingSign;

  /// Which side of the line [p] is on (+1, -1, or 0 on it).
  int side(Offset p) {
    final d = b - a;
    final cross = d.dx * (p.dy - a.dy) - d.dy * (p.dx - a.dx);
    return cross.abs() < 1e-9 ? 0 : cross.sign.toInt();
  }

  /// Mirrors [p] across the line.
  Offset reflect(Offset p) {
    final d = b - a;
    final len2 = d.dx * d.dx + d.dy * d.dy;
    final t = ((p.dx - a.dx) * d.dx + (p.dy - a.dy) * d.dy) / len2;
    final foot = a + d * t;
    return foot * 2 - p;
  }
}

/// One puzzle: how the paper folds, where it was punched, the right
/// answer, and the four choices.
class FoldPuzzle {
  FoldPuzzle({required this.shapes, required this.folds, required this.punches, required this.answer, required this.options, required this.correct});

  /// The paper's outline before each fold, and after the last one.
  final List<List<Offset>> shapes;
  final List<FoldLine> folds;

  /// Where the punch went through the folded paper.
  final List<Offset> punches;

  /// Every hole in the unfolded paper.
  final List<Offset> answer;

  /// Four hole patterns; [correct] is the right one.
  final List<List<Offset>> options;
  final int correct;
}

/// Makes Fold & Punch puzzles. The paper is the unit square with y down.
class FoldPuzzles {
  FoldPuzzles({Random? rng}) : _rng = rng ?? Random();

  final Random _rng;

  static const List<Offset> square = [Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)];
  static const double holeGap = 0.11;

  /// How many folds and punches for [round] (1-based).
  static int foldsFor(int round) => round <= 3 ? 1 : (round <= 7 ? 2 : 3);
  static int punchesFor(int round) => round >= 6 && round % 2 == 0 ? 2 : 1;

  FoldPuzzle make(int round) {
    for (var attempt = 0; attempt < 200; attempt++) {
      final p = _try(foldsFor(round), punchesFor(round));
      if (p != null) return p;
    }
    throw StateError('Could not build a puzzle');
  }

  FoldPuzzle? _try(int foldCount, int punchCount) {
    var shape = square;
    final shapes = [shape];
    final folds = <FoldLine>[];
    for (var i = 0; i < foldCount; i++) {
      final lines = symmetryLines(shape);
      if (lines.isEmpty) return null;
      final (a, b) = lines[_rng.nextInt(lines.length)];
      final fold = FoldLine(a, b, _rng.nextBool() ? 1 : -1);
      folds.add(fold);
      shape = clipKeep(shape, fold);
      shapes.add(shape);
    }

    final punches = <Offset>[];
    for (var tries = 0; punches.length < punchCount && tries < 100; tries++) {
      final p = _pointInside(shape, folds);
      if (p == null) continue;
      if (punches.any((q) => (q - p).distance < holeGap * 1.6)) continue;
      punches.add(p);
    }
    if (punches.length < punchCount) return null;

    final answer = unfold(punches, folds);
    // Holes must not merge into each other.
    for (var i = 0; i < answer.length; i++) {
      for (var j = i + 1; j < answer.length; j++) {
        if ((answer[i] - answer[j]).distance < holeGap) return null;
      }
    }

    final wrong = _distractors(answer, folds, punches);
    if (wrong.length < 3) return null;
    final options = [answer, ...wrong.take(3)]..shuffle(_rng);
    final correct = options.indexWhere((o) => samePattern(o, answer));
    return FoldPuzzle(shapes: shapes, folds: folds, punches: punches, answer: answer, options: options, correct: correct);
  }

  /// Lines the shape is mirror-symmetric about, from the four candidates
  /// through the centre of its bounding box.
  static List<(Offset, Offset)> symmetryLines(List<Offset> shape) {
    final xs = shape.map((p) => p.dx), ys = shape.map((p) => p.dy);
    final c = Offset((xs.reduce(min) + xs.reduce(max)) / 2, (ys.reduce(min) + ys.reduce(max)) / 2);
    final candidates = [
      (c, c + const Offset(0, 1)),
      (c, c + const Offset(1, 0)),
      (c, c + const Offset(1, 1)),
      (c, c + const Offset(1, -1)),
    ];
    return [
      for (final (a, b) in candidates)
        if (_symmetric(shape, FoldLine(a, b, 1))) (a, b),
    ];
  }

  static bool _symmetric(List<Offset> shape, FoldLine line) {
    for (final v in shape) {
      final r = line.reflect(v);
      if (!shape.any((w) => (w - r).distance < 1e-6)) return false;
    }
    return true;
  }

  /// The part of [shape] that stays put during [fold].
  static List<Offset> clipKeep(List<Offset> shape, FoldLine fold) {
    bool keep(Offset p) => fold.side(p) != fold.movingSign;
    final out = <Offset>[];
    for (var i = 0; i < shape.length; i++) {
      final a = shape[i], b = shape[(i + 1) % shape.length];
      final ka = keep(a), kb = keep(b);
      if (ka) out.add(a);
      if (ka != kb && fold.side(a) != 0 && fold.side(b) != 0) out.add(_intersect(a, b, fold));
    }
    // Drop repeats where a vertex sat exactly on the line.
    final clean = <Offset>[];
    for (final p in out) {
      if (clean.isEmpty || (clean.last - p).distance > 1e-9) clean.add(p);
    }
    if (clean.length > 1 && (clean.first - clean.last).distance < 1e-9) clean.removeLast();
    return clean;
  }

  static Offset _intersect(Offset a, Offset b, FoldLine l) {
    final d = l.b - l.a;
    double f(Offset p) => d.dx * (p.dy - l.a.dy) - d.dy * (p.dx - l.a.dx);
    final fa = f(a), fb = f(b);
    return a + (b - a) * (fa / (fa - fb));
  }

  /// Where holes punched at [punches] end up once every fold is undone.
  static List<Offset> unfold(List<Offset> punches, List<FoldLine> folds) {
    var holes = [...punches];
    for (final fold in folds.reversed) {
      holes = [...holes, for (final h in holes) fold.reflect(h)];
    }
    return holes;
  }

  static bool contains(List<Offset> poly, Offset p) {
    var inside = false;
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final a = poly[i], b = poly[j];
      if ((a.dy > p.dy) != (b.dy > p.dy) && p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) inside = !inside;
    }
    return inside;
  }

  static double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / (ab.dx * ab.dx + ab.dy * ab.dy)).clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }

  /// A random point well inside [shape] and away from every fold line.
  Offset? _pointInside(List<Offset> shape, List<FoldLine> folds) {
    final xs = shape.map((p) => p.dx), ys = shape.map((p) => p.dy);
    final x0 = xs.reduce(min), x1 = xs.reduce(max), y0 = ys.reduce(min), y1 = ys.reduce(max);
    for (var i = 0; i < 60; i++) {
      final p = Offset(x0 + _rng.nextDouble() * (x1 - x0), y0 + _rng.nextDouble() * (y1 - y0));
      if (!contains(shape, p)) continue;
      var ok = true;
      for (var k = 0; k < shape.length && ok; k++) {
        if (_distToSegment(p, shape[k], shape[(k + 1) % shape.length]) < holeGap * 0.7) ok = false;
      }
      for (final f in folds) {
        if (_distToSegment(p, f.a - (f.b - f.a) * 3, f.b + (f.b - f.a) * 3) < holeGap * 0.6) ok = false;
      }
      if (ok) return p;
    }
    return null;
  }

  /// Plausible wrong answers: mirrored, turned, a fold forgotten, or a
  /// hole out of place.
  List<List<Offset>> _distractors(List<Offset> answer, List<FoldLine> folds, List<Offset> punches) {
    final out = <List<Offset>>[];
    void offer(List<Offset> o) {
      if (o.isEmpty) return;
      if (o.any((h) => h.dx < 0.05 || h.dx > 0.95 || h.dy < 0.05 || h.dy > 0.95)) return;
      if (samePattern(o, answer) || out.any((x) => samePattern(x, o))) return;
      out.add(o);
    }

    final flips = <Offset Function(Offset)>[
      (p) => Offset(1 - p.dx, p.dy),
      (p) => Offset(p.dx, 1 - p.dy),
      (p) => Offset(p.dy, p.dx),
      (p) => Offset(1 - p.dy, 1 - p.dx),
      (p) => Offset(1 - p.dy, p.dx),
    ];
    final candidates = <List<Offset>>[
      for (final f in flips) answer.map(f).toList(),
      // The punch in a different spot of the folded paper.
      for (final f in flips) unfold(punches.map(f).toList(), folds),
      // Forgetting to undo one fold, but keeping the hole count.
      if (folds.length > 1) [...unfold(punches, folds.sublist(1)), ...unfold(punches, folds.sublist(1)).map(flips[0])],
      // One hole nudged.
      [for (var i = 0; i < answer.length; i++) i == 0 ? Offset(answer[i].dx, 1 - answer[i].dy) : answer[i]],
      [for (var i = 0; i < answer.length; i++) i == answer.length - 1 ? Offset(1 - answer[i].dx, answer[i].dy) : answer[i]],
    ]..shuffle(_rng);
    for (final c in candidates) {
      offer(c);
      if (out.length >= 3) break;
    }
    return out;
  }

  /// Whether two hole patterns are the same set of holes.
  static bool samePattern(List<Offset> a, List<Offset> b) {
    if (a.length != b.length) return false;
    final used = List.filled(b.length, false);
    for (final p in a) {
      var found = false;
      for (var i = 0; i < b.length; i++) {
        if (!used[i] && (b[i] - p).distance < 0.03) {
          used[i] = true;
          found = true;
          break;
        }
      }
      if (!found) return false;
    }
    return true;
  }
}
