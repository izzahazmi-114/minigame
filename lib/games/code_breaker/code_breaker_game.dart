import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'code_logic.dart';

/// Code Breaker: crack the hidden colour code using the clues.
class CodeBreakerGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  CodeBreakerGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double rowStep = 42;
  static const double boardTop = -330;
  static const double pegStep = 46;
  static const double revealTime = 2.4;

  /// Peg colours, each with its own symbol so they're easy to tell apart.
  static const List<Color> colors = [
    Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFF43A047), Color(0xFFFDD835),
    Color(0xFF8E24AA), Color(0xFFFB8C00), Color(0xFF00ACC1),
  ];
  static const List<String> symbols = ['●', '▲', '■', '★', '◆', '♥', '✚'];

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late CodeBreaker cb;
  double time = 0;

  /// Time since a code was cracked or failed, while it's shown.
  double? _revealTimer;
  double? _endTimer;
  double _shake = 0;

  @override
  String get scoreKey => 'code_breaker';

  @override
  Color backgroundColor() => const Color(0xFF3E2723);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(CodeBreakerView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    cb = CodeBreaker(rng: rng);
    _revealTimer = null;
    _endTimer = null;
  }

  double rowY(int row) => boardTop + row * rowStep + rowStep / 2;
  double slotX(int i) => -40 + (i - (cb.rules.pegs - 1) / 2) * pegStep;
  Offset paletteButton(int c) => Offset((c - (cb.rules.colors - 1) / 2) * 52, 175);
  static const Offset backButton = Offset(-90, 245);
  static const Offset checkButton = Offset(70, 245);

  bool get canPlay => _revealTimer == null && _endTimer == null && !isGameOver.value;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || !canPlay) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    for (var c = 0; c < cb.rules.colors; c++) {
      if ((p - paletteButton(c)).distance < 26) {
        pickColor(c);
        return;
      }
    }
    final y = rowY(cb.guesses.length);
    for (var i = 0; i < cb.rules.pegs; i++) {
      if ((p - Offset(slotX(i), y)).distance < 22) {
        cb.clearSlot(i);
        sfx(Sfx.click, volume: 0.4);
        return;
      }
    }
    if ((p.dx - backButton.dx).abs() < 60 && (p.dy - backButton.dy).abs() < 26) {
      cb.backspace();
      sfx(Sfx.click, volume: 0.4);
    } else if ((p.dx - checkButton.dx).abs() < 80 && (p.dy - checkButton.dy).abs() < 26) {
      check();
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      if (canPlay) check();
    } else if (k == LogicalKeyboardKey.backspace) {
      if (canPlay) cb.backspace();
    } else {
      final n = int.tryParse(event.character ?? '');
      if (n == null || n < 1 || n > cb.rules.colors) return KeyEventResult.ignored;
      if (canPlay) pickColor(n - 1);
    }
    return KeyEventResult.handled;
  }

  void pickColor(int c) {
    if (!canPlay) return;
    cb.addColor(c);
    sfx(Sfx.place, volume: 0.5);
  }

  void check() {
    if (!canPlay) return;
    switch (cb.check()) {
      case CheckResult.notFull:
        _shake = 0.35;
        sfx(Sfx.error, volume: 0.5);
      case CheckResult.ok:
        final s = cb.scores.last;
        sfx(s.exact + s.near == 0 ? Sfx.thud : Sfx.flip, volume: 0.6);
      case CheckResult.cracked:
        final pts = cb.points;
        addScore(pts);
        sfx(Sfx.success);
        buzz();
        world.add(FloatingText('Cracked! +$pts', at: Vector2(0, 110), color: const Color(0xFFFFE066), fontSize: 28, rise: 40, life: 1.4));
        world.add(Burst(at: Vector2(-40, rowY(cb.guesses.length - 1)), color: const Color(0xFFFFE066), count: 30, speed: 220, size: 4));
        _revealTimer = 0;
      case CheckResult.failed:
        sfx(cb.over ? Sfx.lose : Sfx.error);
        shake(8);
        _revealTimer = 0;
    }
  }

  double get rowShake => _shake > 0 ? sin(_shake * 60) * 8 * (_shake / 0.35) : 0;

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (_shake > 0) _shake = max(0, _shake - dt);
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 0.6) endGame();
      return;
    }
    final r = _revealTimer;
    if (r != null) {
      _revealTimer = r + dt;
      if (_revealTimer! > revealTime) {
        _revealTimer = null;
        if (cb.over) {
          _endTimer = 0;
        } else {
          final up = cb.scores.last.exact == cb.rules.pegs;
          final before = cb.rules;
          cb.nextCode();
          if (up && (cb.rules.pegs != before.pegs || cb.rules.repeats != before.repeats || cb.rules.tries != before.tries)) {
            sfx(Sfx.levelup, volume: 0.6);
            final what = cb.rules.tries != before.tries
                ? 'Only ${cb.rules.tries} tries now!'
                : (cb.rules.pegs != before.pegs ? '${cb.rules.pegs} pegs, ${cb.rules.colors} colours!' : 'Colours can repeat now!');
            world.add(FloatingText(what, at: Vector2(0, 110), color: const Color(0xFF80DEEA), fontSize: 22, rise: 30, life: 2.0));
          }
        }
      }
    }
    status.value = 'Level ${cb.level} · try ${min(cb.guesses.length + 1, cb.rules.tries)}/${cb.rules.tries}';
  }
}

class CodeBreakerView extends Component with HasGameReference<CodeBreakerGame> {
  static const Color ink = Color(0xFFFFFFFF);

  @override
  void render(Canvas canvas) {
    final g = game;
    final cb = g.cb;
    final rules = cb.rules;

    // Wooden board.
    final board = RRect.fromRectAndRadius(
      Rect.fromLTRB(-195, CodeBreakerGame.boardTop - 12, 195, CodeBreakerGame.boardTop + rules.tries * CodeBreakerGame.rowStep + 12),
      const Radius.circular(18),
    );
    canvas.drawRRect(board, Paint()..color = const Color(0xFF6D4C41));

    for (var row = 0; row < rules.tries; row++) {
      final y = g.rowY(row);
      final isCurrent = row == cb.guesses.length && !cb.finished;
      if (isCurrent) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, y), width: 374, height: CodeBreakerGame.rowStep - 4), const Radius.circular(12)),
            Paint()..color = const Color(0x33FFFFFF));
      }
      drawCenteredText(canvas, '${row + 1}', Offset(-178, y), size: 12, color: ink.withValues(alpha: 0.4));
      for (var i = 0; i < rules.pegs; i++) {
        final x = g.slotX(i) + (isCurrent ? g.rowShake : 0);
        int? c;
        if (row < cb.guesses.length) {
          c = cb.guesses[row][i];
        } else if (isCurrent) {
          c = cb.current[i];
        }
        _peg(canvas, Offset(x, y), c, 16);
      }
      if (row < cb.scores.length) _clues(canvas, cb.scores[row], Offset(145, y));
    }

    // Palette, or the secret code when a round is over.
    final reveal = g._revealTimer != null;
    if (reveal) {
      final cracked = cb.scores.last.exact == rules.pegs;
      drawCenteredText(canvas, cracked ? 'You cracked it!' : 'Out of tries! The code was:', const Offset(0, 140), size: 16, color: cracked ? const Color(0xFFFFE066) : const Color(0xFFFF8A80));
      for (var i = 0; i < rules.pegs; i++) {
        _peg(canvas, Offset((i - (rules.pegs - 1) / 2) * 52.0, 180), cb.code[i], 20);
      }
    } else {
      for (var c = 0; c < rules.colors; c++) {
        final at = g.paletteButton(c);
        _peg(canvas, at, c, 22);
      }
    }

    // Buttons.
    _button(canvas, CodeBreakerGame.backButton, 110, '⌫ Undo', const Color(0x33FFFFFF));
    final full = !cb.current.contains(null);
    _button(canvas, CodeBreakerGame.checkButton, 150, 'Check ✓', full ? const Color(0xFF43A047) : const Color(0x33FFFFFF));

    // Hearts, rules and the key.
    final hearts = List.generate(CodeBreaker.startHearts, (i) => i < cb.hearts ? '❤️' : '🖤').join(' ');
    drawCenteredText(canvas, hearts, const Offset(0, 295), size: 16);
    drawCenteredText(canvas, '${rules.pegs} pegs · ${rules.colors} colours${rules.repeats ? ' · repeats allowed' : ' · no repeats'}', const Offset(0, 322), size: 13, color: ink.withValues(alpha: 0.7), weight: FontWeight.w600);
    _keyHelp(canvas);
  }

  void _keyHelp(Canvas canvas) {
    const y = 350.0;
    canvas.drawCircle(const Offset(-100, y), 6, Paint()..color = const Color(0xFF212121));
    canvas.drawCircle(const Offset(-100, y), 6, Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
    drawCenteredText(canvas, 'right spot', const Offset(-56, y), size: 12, color: ink.withValues(alpha: 0.7), weight: FontWeight.w600);
    canvas.drawCircle(const Offset(20, y), 6, Paint()..color = ink);
    drawCenteredText(canvas, 'right colour, wrong spot', const Offset(98, y), size: 12, color: ink.withValues(alpha: 0.7), weight: FontWeight.w600);
  }

  void _peg(Canvas canvas, Offset at, int? c, double r) {
    if (c == null) {
      canvas.drawCircle(at, r * 0.45, Paint()..color = const Color(0xFF3E2723));
      return;
    }
    final color = CodeBreakerGame.colors[c];
    canvas.drawCircle(at.translate(0, 2), r, Paint()..color = const Color(0x66000000));
    canvas.drawCircle(at, r, Paint()..color = color);
    canvas.drawCircle(at.translate(-r * 0.3, -r * 0.35), r * 0.28, Paint()..color = const Color(0x55FFFFFF));
    drawCenteredText(canvas, CodeBreakerGame.symbols[c], at, size: r * 0.85, color: const Color(0xCC000000));
  }

  /// Small pins: dark ones for exact, white for near.
  void _clues(Canvas canvas, CodeScore s, Offset at) {
    final pins = [for (var i = 0; i < s.exact; i++) 2, for (var i = 0; i < s.near; i++) 1];
    final n = game.cb.rules.pegs;
    for (var i = 0; i < n; i++) {
      final col = i % 3;
      final row = i ~/ 3;
      final p = at.translate((col - 1) * 14.0, (row - 0.5) * 14.0);
      if (i >= pins.length) {
        canvas.drawCircle(p, 3, Paint()..color = const Color(0xFF4E342E));
      } else if (pins[i] == 2) {
        canvas.drawCircle(p, 5.5, Paint()..color = const Color(0xFF212121));
        canvas.drawCircle(p, 5.5, Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
      } else {
        canvas.drawCircle(p, 5.5, Paint()..color = ink);
      }
    }
  }

  void _button(Canvas canvas, Offset at, double w, String label, Color fill) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: w, height: 48), const Radius.circular(24));
    canvas.drawRRect(r, Paint()..color = fill);
    canvas.drawRRect(r, Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    drawCenteredText(canvas, label, at, size: 17, color: ink);
  }
}
