import 'dart:math';

enum GetahMode { solo, duo }

enum JumpResult { cleared, tooLow, tooEarly, tooLate }

const List<String> _levelNames = ['Ankle', 'Knee', 'Waist', 'Chest', 'Shoulder', 'Head', 'Hands up'];

/// The name of the band height at [level] (0-based).
String levelName(int level) => level < _levelNames.length ? _levelNames[level] : 'Hands up +${level - 6}';

/// How much charged power a jump at [level] needs (0 to 1).
double requiredPower(int level) => min(0.3 + 0.09 * level, 0.97);

/// How far from the takeoff mark, in pixels, you can still jump from.
double takeoffWindow(int level) => max(18, 60 - 5 * level).toDouble();

/// The rules of Lompat Getah, with no drawing code. The runner runs at the
/// rubber band; hold to charge, let go at the mark to jump.
class LompatGetah {
  LompatGetah({this.mode = GetahMode.solo}) {
    reset();
  }

  static const double startX = -220;
  static const double takeoffX = 0;
  static const double runSpeed = 180;
  static const double chargeSpeed = 1.4;
  static const int triesPerLevel = 2;

  GetahMode mode;
  int level = 0;

  /// Whose turn it is: 0 or 1.
  int player = 0;

  /// Misses so far at this level, per player.
  final List<int> tries = [0, 0];
  final Set<int> out = {};
  int? winner;
  bool over = false;

  double runnerX = startX;
  double power = 0;
  bool charging = false;
  int firstTryClears = 0;
  int levelsCleared = 0;

  double _chargeDir = 1;
  final Set<int> _clearedHere = {};
  final Set<int> _failedHere = {};

  int get players => mode == GetahMode.duo ? 2 : 1;

  void reset([GetahMode? newMode]) {
    if (newMode != null) mode = newMode;
    level = 0;
    player = 0;
    out.clear();
    winner = null;
    over = false;
    firstTryClears = 0;
    levelsCleared = 0;
    _startLevel();
  }

  void _startLevel() {
    tries
      ..[0] = 0
      ..[1] = 0;
    _clearedHere.clear();
    _failedHere.clear();
    _newAttempt();
  }

  void _newAttempt() {
    runnerX = startX;
    power = 0;
    charging = false;
    _chargeDir = 1;
  }

  /// Starts charging the jump.
  void press() {
    if (over || charging) return;
    charging = true;
    _chargeDir = 1;
  }

  /// Jumps with the power charged so far. Null if not charging.
  JumpResult? release() {
    if (over || !charging) return null;
    final window = takeoffWindow(level);
    final result = runnerX < takeoffX - window
        ? JumpResult.tooEarly
        : power < requiredPower(level)
        ? JumpResult.tooLow
        : JumpResult.cleared;
    _resolve(result);
    return result;
  }

  /// Moves the runner and swings the power. Returns [JumpResult.tooLate] if
  /// the runner reaches the band without jumping.
  JumpResult? step(double dt) {
    if (over) return null;
    runnerX += runSpeed * dt;
    if (charging) {
      power += _chargeDir * chargeSpeed * dt;
      if (power >= 1) {
        power = 2 - power;
        _chargeDir = -1;
      } else if (power <= 0) {
        power = -power;
        _chargeDir = 1;
      }
    }
    if (runnerX > takeoffX + takeoffWindow(level)) {
      _resolve(JumpResult.tooLate);
      return JumpResult.tooLate;
    }
    return null;
  }

  void _resolve(JumpResult result) {
    final ok = result == JumpResult.cleared;
    final p = player;
    _newAttempt();
    if (ok && tries[p] == 0) firstTryClears++;

    if (mode == GetahMode.solo) {
      if (ok) {
        levelsCleared++;
        level++;
        _startLevel();
      } else if (++tries[p] >= triesPerLevel) {
        over = true;
      }
      return;
    }

    if (ok) {
      _clearedHere.add(p);
    } else if (++tries[p] >= triesPerLevel) {
      _failedHere.add(p);
    } else {
      return; // Same player tries again.
    }
    _nextTurn();
  }

  void _nextTurn() {
    final inPlay = [for (var i = 0; i < players; i++) if (!out.contains(i)) i];
    final waiting = inPlay.where((i) => !_clearedHere.contains(i) && !_failedHere.contains(i)).toList();
    if (waiting.isNotEmpty) {
      player = waiting.firstWhere((i) => i > player, orElse: () => waiting.first);
      return;
    }
    // Everyone has gone at this level.
    if (_failedHere.length == inPlay.length) {
      // All missed: nobody is out, replay the level.
      player = inPlay.first;
      _startLevel();
      return;
    }
    out.addAll(_failedHere);
    final left = inPlay.where((i) => !_failedHere.contains(i)).toList();
    levelsCleared++;
    if (left.length == 1) {
      winner = left.first;
      over = true;
      return;
    }
    level++;
    player = left.first;
    _startLevel();
  }
}
