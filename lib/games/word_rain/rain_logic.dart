import 'dart:math';

import '../../shared/common_words.dart';
import '../../shared/target_typer.dart';

/// Normal drops just fall. Typing an ice drop freezes the rain for a few
/// seconds; typing a sun drop clears every drop on screen.
enum DropKind { rain, ice, sun }

class RainDrop with Typeable {
  RainDrop(this.word, this.kind, this.x, this.speed);

  @override
  final String word;
  final DropKind kind;

  /// Across the sky, -1 to 1.
  final double x;

  /// 0 at the top, 1 on the ground.
  double fall = 0;
  final double speed;
}

/// The rules of Word Rain, with no drawing code.
///
/// Words fall like raindrops. Type a word to pop it before it lands. Each
/// one that lands fills your bucket a bit; when it's full, it's over. The
/// rain gets faster and heavier the longer you last.
class WordRain {
  WordRain({Random? rng}) : _rng = rng ?? Random();

  static const int bucketSize = 5;
  static const double freezeTime = 3;

  final Random _rng;
  final List<RainDrop> drops = [];
  late final TargetTyper<RainDrop> typer = TargetTyper(urgency: (d) => d.fall);

  double time = 0;
  int landed = 0;
  int popped = 0;
  double frozen = 0;
  double _spawnTimer = 1.0;

  bool get over => landed >= bucketSize;

  double get spawnGap => max(0.75, 2.4 - time * 0.02);
  double get baseSpeed => 1 / (10 - min(6.0, time / 20));

  (int, int) get lengths => time < 30 ? (3, 4) : (time < 60 ? (3, 5) : (time < 100 ? (4, 6) : (4, 8)));

  RainDrop spawn({DropKind? kind}) {
    final roll = _rng.nextDouble();
    final k = kind ?? (time > 15 && roll < 0.04 ? DropKind.sun : (time > 15 && roll < 0.10 ? DropKind.ice : DropKind.rain));
    final (lo, hi) = lengths;
    final pool = commonWords.where((w) => w.length >= lo && w.length <= hi).toList();
    final word = TargetTyper.pickWord(pool, drops, _rng.nextInt);
    // Pick the spot farthest from the drops still near the top.
    var best = 0.0;
    var bestGap = -1.0;
    for (var i = 0; i < 6; i++) {
      final x = _rng.nextDouble() * 1.6 - 0.8;
      final gap = drops.where((d) => d.fall < 0.3).fold(9.0, (m, d) => min(m, (d.x - x).abs()));
      if (gap > bestGap) {
        bestGap = gap;
        best = x;
      }
    }
    final d = RainDrop(word, k, best, baseSpeed * (0.85 + _rng.nextDouble() * 0.3));
    drops.add(d);
    return d;
  }

  /// Types a letter. Returns what happened, the drop hit, and every drop
  /// popped by it (more than one when a sun drop clears the sky).
  (TypeHit, RainDrop?, List<RainDrop>) type(String letter) {
    if (over) return (TypeHit.miss, null, const []);
    final (hit, d) = typer.type(drops, letter);
    if (hit != TypeHit.done) return (hit, d, const []);
    final gone = <RainDrop>[d!];
    drops.remove(d);
    if (d.kind == DropKind.ice) frozen = freezeTime;
    if (d.kind == DropKind.sun) {
      gone.addAll(drops);
      drops.clear();
      typer.locked = null;
    }
    popped += gone.length;
    return (hit, d, gone);
  }

  /// Points for popping [d]. Words still high up are worth a bit more.
  static int pointsFor(RainDrop d) => 10 * d.word.length + (d.fall < 0.4 ? 5 : 0);

  /// Moves time on. Returns the drops that landed.
  List<RainDrop> update(double dt) {
    if (over) return const [];
    time += dt;
    if (frozen > 0) {
      frozen = max(0, frozen - dt);
      return const [];
    }
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      spawn();
      _spawnTimer = spawnGap * (0.7 + _rng.nextDouble() * 0.6);
    }
    final hit = <RainDrop>[];
    for (final d in drops) {
      d.fall += d.speed * dt;
      if (d.fall >= 1) hit.add(d);
    }
    for (final d in hit) {
      drops.remove(d);
      typer.forget(d);
      landed++;
    }
    return hit;
  }
}
