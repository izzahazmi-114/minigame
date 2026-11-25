import 'dart:math' as math;
import 'dart:ui';

/// A place the player can stand. [exposed] spots are lit even when standing still.
class HideSpot {
  const HideSpot({required this.id, required this.pos, this.exposed = false});
  final String id;
  final Offset pos;
  final bool exposed;
}

/// One leg of the patrol: walk to [to] in [walk] seconds, then stand for [pause] seconds.
/// [lookDeg] is the heading during the pause; when null the walking heading is kept.
class PatrolStep {
  const PatrolStep({required this.to, required this.walk, this.pause = 0, this.lookDeg});
  final Offset to;
  final double walk, pause;
  final double? lookDeg;
}

class HideConfig {
  const HideConfig({
    required this.spots,
    required this.edges,
    required this.patrol,
    required this.start,
    required this.exit,
    this.coneDeg = 60,
    this.coneLength = 180,
    this.moveTime = 0.8,
    this.patrolStart = Offset.zero,
  });
  final List<HideSpot> spots;

  /// Undirected links between spot ids.
  final List<(String, String)> edges;

  /// The patrol loops: it starts at [patrolStart], runs every step, then jumps back to [patrolStart].
  final List<PatrolStep> patrol;
  final String start, exit;
  final double coneDeg, coneLength, moveTime;
  final Offset patrolStart;
}

enum HideState { playing, caught, escaped }

class HideLogic {
  HideLogic(this.config) {
    reset();
  }
  final HideConfig config;

  HideState _state = HideState.playing;
  String _spotId = '';
  String? _target;
  double _moveElapsed = 0;
  double _time = 0;

  HideState get state => _state;

  /// The last spot reached.
  String get spotId => _spotId;
  bool get moving => _target != null;
  double get time => _time;

  HideSpot _spot(String id) => config.spots.firstWhere((s) => s.id == id);

  Offset get playerPos {
    final from = _spot(_spotId).pos;
    final t = _target;
    if (t == null) return from;
    final to = _spot(t).pos;
    final f = config.moveTime <= 0 ? 1.0 : (_moveElapsed / config.moveTime).clamp(0.0, 1.0);
    return Offset.lerp(from, to, f)!;
  }

  bool _linked(String a, String b) => config.edges.any((e) => (e.$1 == a && e.$2 == b) || (e.$1 == b && e.$2 == a));

  bool canMoveTo(String id) => _state == HideState.playing && !moving && _linked(_spotId, id);

  bool moveTo(String id) {
    if (!canMoveTo(id)) return false;
    _target = id;
    _moveElapsed = 0;
    return true;
  }

  void reset() {
    _state = HideState.playing;
    _spotId = config.start;
    _target = null;
    _moveElapsed = 0;
    _time = 0;
  }

  void tick(double dt) {
    if (_state != HideState.playing) return;
    _time += dt;
    final t = _target;
    if (t != null) {
      _moveElapsed += dt;
      if (_moveElapsed >= config.moveTime) {
        _spotId = t;
        _target = null;
        _moveElapsed = 0;
        if (_spotId == config.exit) {
          _state = HideState.escaped;
          return;
        }
      }
    }
    final exposed = moving || _spot(_spotId).exposed;
    if (exposed) {
      final (pos, heading) = patrolAt(_time);
      if (inCone(playerPos, pos, heading)) _state = HideState.caught;
    }
  }

  /// Patrol position and heading (radians, 0 = +x) [t] seconds after reset. Loops forever.
  (Offset pos, double headingRad) patrolAt(double t) {
    final steps = config.patrol;
    final cycle = steps.fold<double>(0, (s, p) => s + p.walk + p.pause);
    if (steps.isEmpty || cycle <= 0) return (config.patrolStart, 0);
    var tt = t % cycle;
    var from = config.patrolStart;
    var heading = 0.0;
    for (final s in steps) {
      final walkHeading = s.to == from ? heading : math.atan2(s.to.dy - from.dy, s.to.dx - from.dx);
      if (tt < s.walk) return (Offset.lerp(from, s.to, tt / s.walk)!, walkHeading);
      tt -= s.walk;
      final look = s.lookDeg == null ? walkHeading : s.lookDeg! * math.pi / 180;
      if (tt < s.pause) return (s.to, look);
      tt -= s.pause;
      from = s.to;
      heading = look;
    }
    return (from, heading);
  }

  bool inCone(Offset p, Offset at, double heading) {
    final d = p - at;
    if (d.distance > config.coneLength) return false;
    if (d.distance == 0) return true;
    final diff = math.atan2(math.sin(math.atan2(d.dy, d.dx) - heading), math.cos(math.atan2(d.dy, d.dx) - heading));
    return diff.abs() <= config.coneDeg / 2 * math.pi / 180;
  }
}

/// Mistakes in [c]; empty means valid.
List<String> hideProblems(HideConfig c) {
  final problems = <String>[];
  final ids = {for (final s in c.spots) s.id};
  for (final e in c.edges) {
    if (!ids.contains(e.$1)) problems.add('Edge uses unknown spot "${e.$1}"');
    if (!ids.contains(e.$2)) problems.add('Edge uses unknown spot "${e.$2}"');
  }
  if (!ids.contains(c.start)) problems.add('Unknown start "${c.start}"');
  if (!ids.contains(c.exit)) problems.add('Unknown exit "${c.exit}"');
  final seen = <String>{c.start};
  final queue = [c.start];
  while (queue.isNotEmpty) {
    final cur = queue.removeLast();
    for (final e in c.edges) {
      final next = e.$1 == cur ? e.$2 : (e.$2 == cur ? e.$1 : null);
      if (next != null && seen.add(next)) queue.add(next);
    }
  }
  if (!seen.contains(c.exit)) problems.add('No path from "${c.start}" to "${c.exit}"');
  return problems;
}
