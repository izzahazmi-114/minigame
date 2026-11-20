import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'duel_logic.dart';

enum DuelPhase { menu, ready, waiting, trick, signal, result }

/// Reaction Duel: wait for green, then tap faster than your opponent.
/// Tap too soon, or on the orange trick, and the point goes the other way.
/// Two players share the phone (top half is turned for the player opposite),
/// or play the computer.
class ReactionDuelGame extends FlameGame with TapCallbacks, MiniGame<World> {
  ReactionDuelGame({Random? rng})
      : _rng = rng ?? Random(),
        match = DuelMatch(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const Color p1Color = Color(0xFFFF6B6B);
  static const Color p2Color = Color(0xFF4FC3F7);
  static const Color go = Color(0xFF2ECC71);
  static const Color trickColor = Color(0xFFFF9F1C);

  final Random _rng;
  final DuelMatch match;
  final ValueNotifier<String> status = ValueNotifier('');

  DuelPhase phase = DuelPhase.menu;
  double phaseTime = 0;
  double time = 0;

  /// Null in two-player mode.
  DuelBot? bot;
  bool get vsComputer => bot != null;

  double _waitLeft = 0;
  double? _trickAt;
  bool _trickShown = false;
  double _signalAt = 0;
  int _botMs = 0;
  bool _botFallsForTrick = false;

  /// The last round: who won it, how, who tapped, and the time.
  int? roundWinner;
  int? tapper;
  RoundEnd? roundEnd;
  int? roundMs;
  bool tooSlow = false;

  @override
  String get scoreKey => 'reaction_duel';

  @override
  Color backgroundColor() => const Color(0xFF1C2230);

  String nameOf(int p) => vsComputer ? (p == 0 ? 'You' : 'Computer') : (p == 0 ? 'Red' : 'Blue');

  static Offset menuButton(int i) => Offset(0, -40 + i * 72.0);
  static const List<String> menuLabels = ['2 Players', 'vs Computer · Easy', 'vs Computer · Normal', 'vs Computer · Hard'];

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(DuelView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    match.reset();
    bot = null;
    _clearRound();
    _setPhase(DuelPhase.menu);
  }

  void start({DuelLevel? level}) {
    bot = level == null ? null : DuelBot(level, rng: _rng);
    match.reset();
    _newRound();
  }

  void _clearRound() {
    roundWinner = null;
    tapper = null;
    roundEnd = null;
    roundMs = null;
    tooSlow = false;
  }

  void _newRound() {
    _clearRound();
    _waitLeft = match.nextWait();
    _trickAt = null;
    _trickShown = false;
    if (match.nextHasTrick()) {
      // Show the trick partway through, with time left after it.
      _waitLeft = max(_waitLeft, 2.6);
      _trickAt = 0.6 + _rng.nextDouble() * (_waitLeft - 1.9);
      _botFallsForTrick = bot?.fallsForTrick() ?? false;
    }
    _setPhase(DuelPhase.ready);
  }

  void _setPhase(DuelPhase p) {
    phase = p;
    phaseTime = 0;
    status.value = switch (p) {
      DuelPhase.menu => 'Choose how to play',
      DuelPhase.ready => 'Round ${match.round} · Get ready',
      DuelPhase.waiting || DuelPhase.trick => 'Wait for GREEN…',
      DuelPhase.signal => 'TAP!',
      DuelPhase.result => _resultText(),
    };
  }

  String _resultText() {
    if (tooSlow) return 'Too slow! Nobody tapped';
    final w = roundWinner;
    if (w == null) return '';
    return switch (roundEnd!) {
      RoundEnd.fastest => '${nameOf(w)} ${vsComputer && w == 0 ? 'win' : 'wins'} the round · $roundMs ms',
      RoundEnd.falseStart => '${nameOf(tapper!)} tapped too soon! Point to ${nameOf(w)}',
      RoundEnd.trick => '${nameOf(tapper!)} fell for the trick! Point to ${nameOf(w)}',
    };
  }

  // ---- Input ----

  @override
  void onTapDown(TapDownEvent event) {
    if (paused) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final p = Offset(v.x, v.y);
    if (phase == DuelPhase.menu) {
      for (var i = 0; i < menuLabels.length; i++) {
        final b = menuButton(i);
        if ((p.dx - b.dx).abs() < 140 && (p.dy - b.dy).abs() < 28) {
          sfx(Sfx.select);
          buzz();
          start(level: i == 0 ? null : DuelLevel.values[i - 1]);
          return;
        }
      }
      return;
    }
    // Against the computer the whole screen is yours; otherwise the bottom
    // half is player 1 (red) and the top half player 2 (blue).
    tap(vsComputer || p.dy >= 0 ? 0 : 1);
  }

  /// Player [p] taps.
  void tap(int p) {
    switch (phase) {
      case DuelPhase.waiting:
        _endRound(p, RoundEnd.falseStart);
      case DuelPhase.trick:
        _endRound(p, RoundEnd.trick);
      case DuelPhase.signal:
        _endRound(p, RoundEnd.fastest, ms: ((time - _signalAt) * 1000).round());
      default:
        break;
    }
  }

  void _endRound(int p, RoundEnd how, {int? ms}) {
    tapper = p;
    roundEnd = how;
    roundMs = ms;
    final w = match.record(p, how, ms: ms);
    roundWinner = w;
    buzz(heavy: true);
    if (how == RoundEnd.fastest) {
      sfx(Sfx.hit);
      world.add(Burst(at: Vector2(0, vsComputer ? 190 : (w == 0 ? 190 : -190)), color: w == 0 ? p1Color : p2Color, count: 24, speed: 220));
    } else {
      sfx(Sfx.error);
      shake(8);
    }
    if (vsComputer && w == 0) {
      addScore(how == RoundEnd.fastest ? max(5, (600 - ms!) ~/ 10) : 5);
    }
    if (match.over) {
      if (vsComputer && match.winner == 0) {
        addScore(switch (bot!.level) { DuelLevel.easy => 50, DuelLevel.normal => 100, DuelLevel.hard => 200 });
        sfx(Sfx.win);
      } else if (vsComputer) {
        sfx(Sfx.lose);
      } else {
        sfx(Sfx.cheer);
      }
    }
    _setPhase(DuelPhase.result);
  }

  // ---- Clock ----

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    phaseTime += dt;

    switch (phase) {
      case DuelPhase.menu:
        break;
      case DuelPhase.ready:
        if (phaseTime > 1.2) _setPhase(DuelPhase.waiting);
      case DuelPhase.waiting:
        _waitLeft -= dt;
        final t = _trickAt;
        if (t != null && !_trickShown && phaseTime >= t) {
          _trickShown = true;
          _setPhase(DuelPhase.trick);
          sfx(Sfx.pop, volume: 0.6);
        } else if (_waitLeft <= 0) {
          _signal();
        }
      case DuelPhase.trick:
        _waitLeft -= dt;
        if (vsComputer && _botFallsForTrick && phaseTime > 0.3) {
          tap(1);
          return;
        }
        if (phaseTime > 0.75) {
          phase = DuelPhase.waiting; // Keep counting down to the real signal.
          phaseTime = _trickAt! + 1; // Past the trick, so it won't show again.
          status.value = 'Wait for GREEN…';
        }
      case DuelPhase.signal:
        if (vsComputer && (time - _signalAt) * 1000 >= _botMs) {
          tap(1);
          return;
        }
        if (phaseTime > 3) {
          tooSlow = true;
          _setPhase(DuelPhase.result);
        }
      case DuelPhase.result:
        if (phaseTime > 2.0) {
          if (match.over) {
            endGame();
          } else {
            _newRound();
          }
        }
    }
  }

  void _signal() {
    _signalAt = time;
    _botMs = bot?.reactionMs() ?? 0;
    sfx(Sfx.ding);
    _setPhase(DuelPhase.signal);
  }
}

class DuelView extends Component with HasGameReference<ReactionDuelGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    if (g.phase == DuelPhase.menu) {
      _menu(canvas);
      return;
    }
    if (g.vsComputer) {
      _half(canvas, 1, const Rect.fromLTRB(-210, -380, 210, -150), flipped: false, compact: true);
      _half(canvas, 0, const Rect.fromLTRB(-210, -150, 210, 380), flipped: false);
    } else {
      _half(canvas, 1, const Rect.fromLTRB(-210, -380, 210, 0), flipped: true);
      _half(canvas, 0, const Rect.fromLTRB(-210, 0, 210, 380), flipped: false);
      canvas.drawRect(const Rect.fromLTRB(-210, -3, 210, 3), Paint()..color = const Color(0xFF0E121A));
    }
  }

  /// One player's half of the screen. [flipped] turns it to face the
  /// player sitting opposite.
  void _half(Canvas canvas, int p, Rect r, {required bool flipped, bool compact = false}) {
    final g = game;
    final m = g.match;
    final color = p == 0 ? ReactionDuelGame.p1Color : ReactionDuelGame.p2Color;

    // Background by phase.
    var bg = const Color(0xFF263040);
    if (g.phase == DuelPhase.signal) bg = ReactionDuelGame.go;
    if (g.phase == DuelPhase.result && !g.tooSlow) {
      bg = g.roundWinner == p ? Color.lerp(color, const Color(0xFF000000), 0.15)! : const Color(0xFF1B202B);
    }
    canvas.drawRect(r, Paint()..color = bg);

    canvas.save();
    final c = r.center;
    canvas.translate(c.dx, c.dy);
    if (flipped) canvas.rotate(pi);

    if (compact) {
      // The computer's strip: name and score.
      drawCenteredText(canvas, 'COMPUTER', const Offset(0, -40), size: 16, color: color);
      drawCenteredText(canvas, '${m.points[1]}', const Offset(0, 0), size: 40);
      _pips(canvas, m.points[1], const Offset(0, 40), color);
      if (g.phase == DuelPhase.result && g.roundEnd == RoundEnd.fastest && g.roundWinner == 1) {
        drawCenteredText(canvas, '${g.roundMs} ms', const Offset(0, 75), size: 18, color: const Color(0xFFFFFFFF));
      }
      canvas.restore();
      return;
    }

    // Score at the edge nearest this player.
    final h = r.height;
    drawCenteredText(canvas, '${g.nameOf(p)} ${m.points[p]}  ·  ${m.points[1 - p]} ${g.nameOf(1 - p)}', Offset(0, h / 2 - 40), size: 16, color: color);
    _pips(canvas, m.points[p], Offset(0, h / 2 - 70), color);

    final (big, small) = switch (g.phase) {
      DuelPhase.ready => ('Round ${m.round}', 'Get ready…'),
      DuelPhase.waiting => ('Wait…', 'Tap only on GREEN'),
      DuelPhase.trick => ('', 'Orange is a trick!'),
      DuelPhase.signal => ('TAP!', ''),
      DuelPhase.result => _result(p),
      DuelPhase.menu => ('', ''),
    };

    // The signal circle (or the trick circle).
    if (g.phase == DuelPhase.waiting || g.phase == DuelPhase.ready) {
      canvas.drawCircle(const Offset(0, -20), 70, Paint()
        ..color = const Color(0x33FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6);
    } else if (g.phase == DuelPhase.trick) {
      canvas.drawCircle(const Offset(0, -20), 70, Paint()..color = ReactionDuelGame.trickColor);
    } else if (g.phase == DuelPhase.signal) {
      final s = 1 + 0.06 * sin(g.time * 30);
      canvas.drawCircle(const Offset(0, -20), 80 * s, Paint()..color = const Color(0xFFFFFFFF));
    }
    final onCircle = g.phase == DuelPhase.signal;
    drawCenteredText(canvas, big, const Offset(0, -20), size: big.length > 6 ? 34 : 46, color: onCircle ? ReactionDuelGame.go : const Color(0xFFFFFFFF));
    drawCenteredText(canvas, small, const Offset(0, 80), size: 16, color: const Color(0xCCFFFFFF), weight: FontWeight.w700);
    canvas.restore();
  }

  (String, String) _result(int p) {
    final g = game;
    if (g.tooSlow) return ('Too slow', 'Nobody tapped');
    final won = g.roundWinner == p;
    final best = g.match.bestMs[p];
    final over = g.match.over;
    final title = over ? (g.match.winner == p ? 'CHAMPION!' : 'Beaten') : (won ? 'Point!' : 'Missed');
    final why = switch (g.roundEnd!) {
      RoundEnd.fastest => won ? '${g.roundMs} ms${best != null ? ' · best $best' : ''}' : '${g.nameOf(g.roundWinner!)} was faster: ${g.roundMs} ms',
      RoundEnd.falseStart => g.tapper == p ? 'You tapped too soon!' : '${g.nameOf(g.tapper!)} jumped early',
      RoundEnd.trick => g.tapper == p ? 'You hit the trick!' : '${g.nameOf(g.tapper!)} hit the trick',
    };
    return (title, why);
  }

  void _pips(Canvas canvas, int n, Offset at, Color color) {
    for (var i = 0; i < DuelMatch.target; i++) {
      final c = at.translate((i - (DuelMatch.target - 1) / 2) * 22, 0);
      canvas.drawCircle(c, 7, Paint()..color = i < n ? color : const Color(0x33FFFFFF));
    }
  }

  void _menu(Canvas canvas) {
    final g = game;
    drawCenteredText(canvas, 'Reaction Duel', const Offset(0, -250), size: 34);
    final pulse = 0.5 + 0.5 * sin(g.time * 3);
    canvas.drawCircle(const Offset(0, -165), 34, Paint()..color = Color.lerp(const Color(0xFF263040), ReactionDuelGame.go, pulse)!);
    for (var i = 0; i < ReactionDuelGame.menuLabels.length; i++) {
      final at = ReactionDuelGame.menuButton(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 280, height: 54), const Radius.circular(27));
      canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = const Color(0x44000000));
      canvas.drawRRect(r, Paint()..color = i == 0 ? const Color(0xFFFFC93C) : const Color(0xFF3A4660));
      drawCenteredText(canvas, ReactionDuelGame.menuLabels[i], at, size: 18, color: i == 0 ? const Color(0xFF3E2723) : const Color(0xFFFFFFFF));
    }
    drawCenteredText(canvas, 'Tap the moment it turns GREEN.', const Offset(0, 270), size: 14, color: const Color(0xAAFFFFFF), weight: FontWeight.w700);
    drawCenteredText(canvas, 'Too soon, or on ORANGE, and you lose the point.', const Offset(0, 294), size: 13, color: const Color(0xAAFFFFFF), weight: FontWeight.w600);
    drawCenteredText(canvas, 'First to ${DuelMatch.target} wins.', const Offset(0, 318), size: 13, color: const Color(0xAAFFFFFF), weight: FontWeight.w600);
  }
}
