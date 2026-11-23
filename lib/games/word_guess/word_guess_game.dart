import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/dictionary.dart';
import '../../shared/floating_text.dart';
import '../../shared/letter_keyboard.dart';
import '../../shared/mini_game.dart';
import 'guess_logic.dart';

/// Word Guess: find the hidden 5-letter word in 6 tries. Keep solving to
/// build a streak; miss three words and the game ends.
class WordGuessGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  WordGuessGame({this.rng, this.dictionary});

  static final Vector2 viewSize = Vector2(420, 760);
  static const LetterKeyboard keyboard = LetterKeyboard(top: 160, actionKeys: true);
  static const double tile = 56;
  static const double tileGap = 6;
  static const int startHearts = 3;

  static Offset tilePos(int row, int col) => Offset((col - 2) * (tile + tileGap), -320 + row * (tile + tileGap));

  final Random? rng;

  /// Pass one in tests; otherwise the bundled word list is loaded.
  Dictionary? dictionary;
  final ValueNotifier<String> status = ValueNotifier('');

  late WordGuess wg;
  int hearts = startHearts;
  double time = 0;

  /// Message under the grid, and how long it has shown.
  String message = '';
  double _messageAge = 0;

  /// Seconds since the last guess was submitted, for the flip animation.
  double reveal = 99;

  /// Time before the next word appears after a solve or a miss.
  double? _nextTimer;
  double _shakeRow = 0;

  @override
  String get scoreKey => 'word_guess';

  @override
  Color backgroundColor() => const Color(0xFF121826);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    dictionary ??= await Dictionary.load();
    world.add(WordGuessView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    wg = WordGuess(isWord: dictionary!.contains, rng: rng);
    hearts = startHearts;
    message = 'Guess the 5-letter word';
    _messageAge = 0;
    reveal = 99;
    _nextTimer = null;
  }

  bool get canType => _nextTimer == null && !isGameOver.value && reveal > 0.7;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final k = keyboard.hit(camera.globalToLocal(event.canvasPosition).toOffset());
    if (k != null) press(k);
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      press(enterKey);
    } else if (key == LogicalKeyboardKey.backspace) {
      press(backKey);
    } else {
      final c = event.character?.toLowerCase();
      if (c == null || !RegExp(r'^[a-z]$').hasMatch(c)) return KeyEventResult.ignored;
      press(c);
    }
    return KeyEventResult.handled;
  }

  void _say(String text) {
    message = text;
    _messageAge = 0;
  }

  /// Presses a key: a letter, [enterKey] or [backKey].
  void press(String key) {
    if (!canType) return;
    if (key == backKey) {
      wg.backspace();
      sfx(Sfx.click, volume: 0.4);
      return;
    }
    if (key != enterKey) {
      wg.typeLetter(key);
      sfx(Sfx.tap, volume: 0.4);
      return;
    }
    switch (wg.submit()) {
      case GuessResult.tooShort:
        _bad('Not enough letters');
      case GuessResult.notAWord:
        _bad('Not in the word list');
      case GuessResult.ok:
        reveal = 0;
        sfx(Sfx.flip, volume: 0.6);
        _say('${WordGuess.tries - wg.guesses.length} tries left');
      case GuessResult.solved:
        reveal = 0;
        final pts = wg.points;
        addScore(pts);
        sfx(Sfx.success);
        _say(const ['Genius!', 'Brilliant!', 'Great!', 'Nice!', 'Good!', 'Phew!'][wg.guesses.length - 1]);
        world.add(FloatingText('+$pts', at: Vector2(0, 40), color: const Color(0xFFFFE066), fontSize: 30, rise: 40, life: 1.2));
        world.add(Burst(at: Vector2(0, tilePos(wg.guesses.length - 1, 2).dy), color: const Color(0xFF66BB6A), count: 30, speed: 220, size: 4));
        _nextTimer = 0;
      case GuessResult.failed:
        reveal = 0;
        hearts--;
        sfx(hearts > 0 ? Sfx.error : Sfx.lose);
        shake(8);
        _say('The word was ${wg.answer.toUpperCase()}');
        _nextTimer = 0;
    }
  }

  void _bad(String text) {
    _say(text);
    _shakeRow = 0.4;
    sfx(Sfx.error, volume: 0.5);
  }

  /// Sideways wobble of the row being typed, after a rejected guess.
  double get rowShake => _shakeRow > 0 ? sin(_shakeRow * 60) * 8 * (_shakeRow / 0.4) : 0;

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    reveal += dt;
    _messageAge += dt;
    if (_shakeRow > 0) _shakeRow = max(0, _shakeRow - dt);
    if (isGameOver.value) return;
    final next = _nextTimer;
    if (next != null) {
      _nextTimer = next + dt;
      if (_nextTimer! > 2.4) {
        if (hearts <= 0) {
          endGame();
          return;
        }
        _nextTimer = null;
        wg.newWord();
        reveal = 99;
        _say('New word!');
      }
    }
    status.value = '${wg.solved} solved · streak ${wg.streak}';
  }
}

class WordGuessView extends Component with HasGameReference<WordGuessGame> {
  static const Color ink = Color(0xFFFFFFFF);
  static const Color green = Color(0xFF43A047);
  static const Color orange = Color(0xFFF59E0B);
  static const Color grey = Color(0xFF4B5563);

  static Color colorOf(Mark m) => switch (m) { Mark.correct => green, Mark.present => orange, Mark.absent => grey };

  @override
  void render(Canvas canvas) {
    final g = game;
    final wg = g.wg;
    for (var row = 0; row < WordGuess.tries; row++) {
      final isLast = row == wg.guesses.length - 1;
      final isCurrent = row == wg.guesses.length && !wg.finished;
      for (var col = 0; col < WordGuess.length; col++) {
        var at = WordGuessGame.tilePos(row, col);
        if (isCurrent) at = at.translate(g.rowShake, 0);
        String letter = '';
        Color? fill;
        var squash = 1.0;
        if (row < wg.guesses.length) {
          letter = wg.guesses[row][col];
          // Each tile flips in turn after a guess.
          final t = isLast ? g.reveal - col * 0.12 : 9.0;
          if (t < 0) {
            fill = null;
          } else if (t < 0.2) {
            squash = (1 - t / 0.1).abs();
            fill = t < 0.1 ? null : colorOf(wg.marks[row][col]);
          } else {
            fill = colorOf(wg.marks[row][col]);
          }
        } else if (isCurrent && col < wg.current.length) {
          letter = wg.current[col];
        }
        final rect = Rect.fromCenter(center: at, width: WordGuessGame.tile, height: WordGuessGame.tile * max(0.05, squash));
        final r = RRect.fromRectAndRadius(rect, const Radius.circular(8));
        if (fill != null) {
          canvas.drawRRect(r, Paint()..color = fill);
        } else {
          canvas.drawRRect(r, Paint()..color = const Color(0xFF1F2937));
          canvas.drawRRect(r, Paint()
            ..color = letter.isEmpty ? const Color(0xFF374151) : const Color(0xFF9CA3AF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
        }
        if (letter.isNotEmpty && squash > 0.3) drawCenteredText(canvas, letter.toUpperCase(), at, size: 30, color: ink);
      }
    }

    drawCenteredText(canvas, g.message, const Offset(0, 75), size: 18, color: ink.withValues(alpha: g._messageAge < 3 ? 1 : 0.6), weight: FontWeight.w800);
    for (var i = 0; i < WordGuessGame.startHearts; i++) {
      drawCenteredText(canvas, i < g.hearts ? '❤️' : '🖤', Offset(-30.0 + i * 30, 115), size: 18);
    }

    WordGuessGame.keyboard.render(canvas, base: const Color(0xFF6B7280), fill: (k) {
      if (k.length != 1 || k == enterKey || k == backKey) return k == enterKey ? const Color(0xFF2563EB) : null;
      final m = wg.keyMark(k);
      if (m == null) return null;
      // Only colour keys once the newest guess has finished flipping.
      if (g.reveal < 0.7 && wg.guesses.isNotEmpty && wg.guesses.last.contains(k) && _onlyInLast(wg, k)) return null;
      return m == Mark.absent ? const Color(0xFF2B2F36) : colorOf(m);
    });
  }

  bool _onlyInLast(WordGuess wg, String k) {
    for (var i = 0; i < wg.guesses.length - 1; i++) {
      if (wg.guesses[i].contains(k)) return false;
    }
    return true;
  }
}
