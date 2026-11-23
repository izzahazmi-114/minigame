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
import 'spell_logic.dart';
import 'spell_words.dart';

/// Spell It: a picture shows a word. Type it before the clock runs out.
class SpellItGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  SpellItGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double roundTime = 90;
  static const double wordBonus = 2;
  static const double skipCost = 5;

  static const List<String> rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  static const Size keySize = Size(36, 54);
  static const double keyGap = 4;

  /// Centre of the on-screen key for [letter], or null.
  static Offset? keyPos(String letter) {
    for (var r = 0; r < rows.length; r++) {
      final c = rows[r].indexOf(letter);
      if (c < 0) continue;
      final n = rows[r].length;
      final x = (c - (n - 1) / 2) * (keySize.width + keyGap);
      return Offset(x, 170 + r * (keySize.height + 8));
    }
    return null;
  }

  static const List<String> buttons = ['Hint', 'Skip −5s'];
  static Offset buttonPos(int i) => Offset((i == 0 ? -1 : 1) * 80.0, 80);

  static Offset languagePos(SpellLanguage l) => Offset(0, l == SpellLanguage.english ? -20 : 80);

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Null while choosing a language.
  SpellIt? spell;
  double timeLeft = roundTime;
  double time = 0;

  /// Briefly set when a wrong letter is typed, to flash it.
  String? wrongLetter;
  double _wrongTimer = 0;
  double? _doneTimer;
  double? _endTimer;

  @override
  String get scoreKey => 'spell_it';

  @override
  Color backgroundColor() => const Color(0xFF2B1B4A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(SpellItView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    spell = null;
    timeLeft = roundTime;
    wrongLetter = null;
    _doneTimer = null;
    _endTimer = null;
    status.value = 'Pick a language';
    // Play again keeps the language picked last time.
    final last = _lastLanguage;
    if (last != null) spell = SpellIt(last, rng: rng);
  }

  SpellLanguage? _lastLanguage;

  /// Starts a game in [language].
  void start(SpellLanguage language) {
    _lastLanguage = language;
    spell = SpellIt(language, rng: rng);
    timeLeft = roundTime;
    sfx(Sfx.select);
  }

  bool get canType => spell != null && _doneTimer == null && _endTimer == null && !isGameOver.value;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    if (spell == null) {
      for (final l in SpellLanguage.values) {
        final b = languagePos(l);
        if ((p.dx - b.dx).abs() < 140 && (p.dy - b.dy).abs() < 36) {
          start(l);
          return;
        }
      }
      return;
    }
    for (final row in rows) {
      for (final ch in row.split('')) {
        final k = keyPos(ch)!;
        if ((p.dx - k.dx).abs() <= (keySize.width + keyGap) / 2 && (p.dy - k.dy).abs() <= (keySize.height + 8) / 2) {
          typeLetter(ch);
          return;
        }
      }
    }
    for (var i = 0; i < buttons.length; i++) {
      final b = buttonPos(i);
      if ((p.dx - b.dx).abs() < 70 && (p.dy - b.dy).abs() < 24) {
        i == 0 ? hint() : skip();
        return;
      }
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final c = event.character?.toLowerCase();
    if (c == null || !RegExp(r'^[a-z]$').hasMatch(c)) return KeyEventResult.ignored;
    typeLetter(c);
    return KeyEventResult.handled;
  }

  void typeLetter(String letter) {
    if (!canType) return;
    final s = spell!;
    switch (s.round.type(letter)) {
      case SpellResult.right:
        sfx(Sfx.tap, volume: 0.6);
      case SpellResult.wrong:
        wrongLetter = letter;
        _wrongTimer = 0;
        sfx(Sfx.error, volume: 0.5);
        shake(3);
      case SpellResult.done:
        _finishWord();
    }
  }

  void hint() {
    if (!canType) return;
    sfx(Sfx.powerup, volume: 0.6);
    if (spell!.round.hint()) _finishWord();
  }

  void skip() {
    if (!canType) return;
    timeLeft = max(0, timeLeft - skipCost);
    final word = spell!.round.answer;
    world.add(FloatingText(word.toUpperCase(), at: Vector2(0, -40), color: const Color(0xFFFFFFFF), fontSize: 22, rise: 40, life: 1.4));
    sfx(Sfx.whoosh);
    spell!.next();
  }

  void _finishWord() {
    final s = spell!;
    final clean = s.round.mistakes == 0 && s.round.hints == 0;
    final pts = s.finish();
    addScore(pts);
    timeLeft += wordBonus;
    sfx(clean ? Sfx.star : Sfx.success);
    buzz();
    world.add(FloatingText(clean ? 'Perfect! +$pts' : '+$pts', at: Vector2(0, -120), color: const Color(0xFFFFE066), fontSize: 30, rise: 50, life: 1.0));
    world.add(Burst(at: Vector2(0, -40), color: const Color(0xFFFFE066), count: clean ? 30 : 16, speed: 200, size: 4));
    _doneTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    final s = spell;
    if (s == null) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 0.8) endGame();
      return;
    }
    if (wrongLetter != null) {
      _wrongTimer += dt;
      if (_wrongTimer > 0.35) wrongLetter = null;
    }
    final done = _doneTimer;
    if (done != null) {
      _doneTimer = done + dt;
      if (_doneTimer! > 0.8) {
        _doneTimer = null;
        s.next();
      }
      return; // The clock stops while the finished word is shown.
    }
    final before = timeLeft.ceil();
    timeLeft = max(0, timeLeft - dt);
    if (timeLeft <= 5 && timeLeft.ceil() != before) sfx(Sfx.tick);
    status.value = '${s.wordsDone} words · ${timeLeft.ceil()}s';
    if (timeLeft <= 0) {
      status.value = 'Time! ${s.wordsDone} words';
      _endTimer = 0;
    }
  }
}

class SpellItView extends Component with HasGameReference<SpellItGame> {
  static const Color ink = Color(0xFFF7F1FF);
  static const Color gold = Color(0xFFFFE066);

  @override
  void render(Canvas canvas) {
    final g = game;
    final s = g.spell;
    if (s == null) {
      _menu(canvas);
      return;
    }
    final view = g.camera.visibleWorldRect;

    // Timer bar (bonus seconds can push it past full).
    final bar = Rect.fromLTWH(view.left + 30, -330, view.width - 60, 10);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33FFFFFF));
    final frac = min(1.0, g.timeLeft / SpellItGame.roundTime);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height), const Radius.circular(5)),
      Paint()..color = g.timeLeft < 10 ? const Color(0xFFFF6B6B) : gold,
    );
    drawCenteredText(canvas, '${g.timeLeft.ceil()}s · ${s.language.label}', const Offset(0, -302), size: 15, color: ink.withValues(alpha: 0.7), weight: FontWeight.w700);

    // The picture.
    canvas.drawCircle(const Offset(0, -190), 88, Paint()..color = const Color(0xFF3E2A66));
    drawCenteredText(canvas, s.round.word.emoji, const Offset(0, -190), size: 100);

    // Letter tiles.
    final answer = s.round.answer;
    final n = answer.length;
    final step = min(46.0, 392 / n);
    final w = step - 6;
    for (var i = 0; i < n; i++) {
      if (answer[i] == ' ') continue;
      final at = Offset((i - (n - 1) / 2) * step, -40);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: w, height: 58), const Radius.circular(10));
      final filled = i < s.round.filled;
      final current = i == s.round.filled && g.canType;
      final hinted = s.round.hinted.contains(i);
      canvas.drawRRect(r, Paint()..color = filled ? (hinted ? const Color(0xFFB39DDB) : ink) : const Color(0x22FFFFFF));
      if (current) {
        final pulse = 0.5 + 0.5 * sin(g.time * 6);
        canvas.drawRRect(r.inflate(2), Paint()
          ..color = gold.withValues(alpha: 0.5 + 0.5 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
        final wrong = g.wrongLetter;
        if (wrong != null) drawCenteredText(canvas, wrong.toUpperCase(), at, size: w > 34 ? 30 : 22, color: const Color(0xFFFF6B6B));
      }
      if (filled) drawCenteredText(canvas, answer[i].toUpperCase(), at, size: w > 34 ? 30 : 22, color: const Color(0xFF2B1B4A));
    }
    final letters = answer.replaceAll(' ', '').length;
    drawCenteredText(canvas, '$letters letters', const Offset(0, 14), size: 14, color: ink.withValues(alpha: 0.6), weight: FontWeight.w600);

    // Hint and Skip.
    for (var i = 0; i < SpellItGame.buttons.length; i++) {
      final at = SpellItGame.buttonPos(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 132, height: 44), const Radius.circular(22));
      canvas.drawRRect(r, Paint()
        ..color = ink.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      drawCenteredText(canvas, i == 0 ? '💡 Hint' : SpellItGame.buttons[i], at, size: 15, color: ink);
    }

    // Keyboard.
    for (final row in SpellItGame.rows) {
      for (final ch in row.split('')) {
        final at = SpellItGame.keyPos(ch)!;
        final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: SpellItGame.keySize.width, height: SpellItGame.keySize.height), const Radius.circular(8));
        final wrong = g.wrongLetter == ch;
        canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x55000000));
        canvas.drawRRect(r, Paint()..color = wrong ? const Color(0xFFC0392B) : const Color(0xFF4B3480));
        drawCenteredText(canvas, ch.toUpperCase(), at, size: 20, color: ink);
      }
    }
  }

  void _menu(Canvas canvas) {
    drawCenteredText(canvas, '🐝', const Offset(0, -230), size: 80);
    drawCenteredText(canvas, 'Spell It', const Offset(0, -150), size: 40, color: gold);
    drawCenteredText(canvas, 'Which language?', const Offset(0, -100), size: 18, color: ink.withValues(alpha: 0.8), weight: FontWeight.w600);
    for (final l in SpellLanguage.values) {
      final at = SpellItGame.languagePos(l);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 280, height: 72), const Radius.circular(36));
      canvas.drawRRect(r.shift(const Offset(0, 5)), Paint()..color = const Color(0x55000000));
      canvas.drawRRect(r, Paint()..color = l == SpellLanguage.english ? const Color(0xFF5C6BC0) : const Color(0xFFE65100));
      drawCenteredText(canvas, l == SpellLanguage.english ? '🇬🇧  English' : '🇲🇾  Bahasa Melayu', at, size: 22, color: ink);
    }
  }
}
