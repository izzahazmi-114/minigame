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
import 'chain_logic.dart';

enum ChainPhase { you, botThinking, botTyping, result }

/// Word Chain: take turns with the computer. Each word starts with the last
/// letter of the one before.
class WordChainGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  WordChainGame({this.rng, this.dictionary});

  static final Vector2 viewSize = Vector2(420, 760);
  static const LetterKeyboard keyboard = LetterKeyboard(top: 160, actionKeys: true);
  static const double botLetterTime = 0.1;
  static const double resultTime = 1.6;

  final Random? rng;
  Dictionary? dictionary;
  final ValueNotifier<String> status = ValueNotifier('');

  late WordChain wc;
  late Random _botRng;
  ChainPhase phase = ChainPhase.you;
  double phaseTime = 0;
  double timeLeft = WordChain.turnTime;
  double time = 0;

  /// What you've typed, starting with the required letter.
  String input = '';

  /// The computer's word and how much of it is showing.
  String? botWord;
  int botShown = 0;
  double _botThink = 1.5;

  String message = '';
  bool messageBad = false;
  double _shake = 0;
  double? _endTimer;

  @override
  String get scoreKey => 'word_chain';

  @override
  Color backgroundColor() => const Color(0xFF0F2A2E);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    dictionary ??= await Dictionary.load();
    world.add(WordChainView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    _botRng = rng ?? Random();
    wc = WordChain(isWord: dictionary!.contains, rng: rng);
    _endTimer = null;
    _startTurn();
    message = 'Your turn! Type a word starting with ${wc.letter.toUpperCase()}';
    messageBad = false;
  }

  void _startTurn() {
    phaseTime = 0;
    timeLeft = WordChain.turnTime;
    if (wc.turn == 0) {
      phase = ChainPhase.you;
      input = wc.letter;
    } else {
      phase = ChainPhase.botThinking;
      botWord = wc.botPick();
      botShown = 0;
      _botThink = 1.0 + _botRng.nextDouble() * 1.6;
    }
  }

  void _say(String text, {bool bad = false}) {
    message = text;
    messageBad = bad;
  }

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

  void press(String key) {
    if (phase != ChainPhase.you || _endTimer != null || isGameOver.value) return;
    if (key == backKey) {
      // The first letter is fixed.
      if (input.length > 1) input = input.substring(0, input.length - 1);
      sfx(Sfx.click, volume: 0.4);
      return;
    }
    if (key != enterKey) {
      if (input.length < 12) input += key;
      sfx(Sfx.tap, volume: 0.4);
      return;
    }
    final word = input;
    final r = wc.play(word);
    switch (r) {
      case ChainResult.ok:
        final pts = WordChain.pointsFor(word);
        addScore(pts);
        sfx(Sfx.ding, volume: 0.7);
        world.add(FloatingText('+$pts', at: Vector2(90, -60), color: const Color(0xFFFFE066), fontSize: 24, rise: 40, life: 0.9));
        _say('Nice! Now the computer needs ${wc.letter.toUpperCase()}…');
        _startTurn();
      case ChainResult.tooShort:
        _reject('Words need 3 letters or more');
      case ChainResult.wrongLetter:
        _reject('It must start with ${wc.letter.toUpperCase()}');
      case ChainResult.used:
        _reject('"$word" was already used!');
      case ChainResult.notAWord:
        _reject("Hmm, \"$word\" isn't in the word list");
    }
  }

  void _reject(String why) {
    _say(why, bad: true);
    _shake = 0.4;
    sfx(Sfx.error, volume: 0.5);
  }

  double get inputShake => _shake > 0 ? sin(_shake * 60) * 8 * (_shake / 0.4) : 0;

  void _fail() {
    final who = wc.turn;
    wc.fail();
    sfx(who == 0 ? Sfx.error : Sfx.coin);
    if (who == 0) {
      shake(8);
      buzz();
      _say("Time's up! You lose a heart.", bad: true);
    } else {
      _say("The computer is stuck! It loses a heart.");
      world.add(Burst(at: Vector2(-120, -330), color: const Color(0xFFFFE066), count: 20, speed: 160, size: 4));
    }
    phase = ChainPhase.result;
    phaseTime = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (_shake > 0) _shake = max(0, _shake - dt);
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 1.6) endGame();
      return;
    }
    phaseTime += dt;
    switch (phase) {
      case ChainPhase.you:
        final before = timeLeft.ceil();
        timeLeft = max(0, timeLeft - dt);
        if (timeLeft <= 5 && timeLeft.ceil() != before) sfx(Sfx.tick, volume: 0.6);
        if (timeLeft <= 0) _fail();
      case ChainPhase.botThinking:
        if (phaseTime >= _botThink) {
          if (botWord == null) {
            _fail();
          } else {
            phase = ChainPhase.botTyping;
            phaseTime = 0;
          }
        }
      case ChainPhase.botTyping:
        final w = botWord!;
        final shown = min(w.length, (phaseTime / botLetterTime).floor() + 1);
        if (shown != botShown) {
          botShown = shown;
          sfx(Sfx.tap, volume: 0.3);
        }
        if (phaseTime >= w.length * botLetterTime + 0.4) {
          wc.play(w);
          sfx(Sfx.select, volume: 0.6);
          _say('Your turn! Start with ${wc.letter.toUpperCase()}');
          _startTurn();
        }
      case ChainPhase.result:
        if (phaseTime >= resultTime) {
          if (wc.over) {
            final won = wc.winner == 0;
            if (won) addScore(300);
            sfx(won ? Sfx.win : Sfx.lose);
            _say(won ? 'You win! +300' : 'The computer wins this time', bad: !won);
            status.value = won ? 'You win!' : 'Computer wins';
            _endTimer = 0;
            return;
          }
          _say(wc.turn == 0 ? 'Your turn! New letter: ${wc.letter.toUpperCase()}' : 'Computer starts with ${wc.letter.toUpperCase()}');
          _startTurn();
        }
    }
    status.value = '${wc.chain.length} words in the chain';
  }
}

class WordChainView extends Component with HasGameReference<WordChainGame> {
  static const Color ink = Color(0xFFFFFFFF);
  static const Color gold = Color(0xFFFFE066);
  static const Color you = Color(0xFF26A69A);
  static const Color bot = Color(0xFF7E57C2);

  @override
  void render(Canvas canvas) {
    final g = game;
    final wc = g.wc;

    // Scoreboard: hearts for both players, and whose turn it is.
    for (var p = 0; p < 2; p++) {
      final x = p == 0 ? 110.0 : -110.0;
      final active = wc.turn == p && g.phase != ChainPhase.result;
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, -330), width: 170, height: 64), const Radius.circular(16));
      canvas.drawRRect(r, Paint()..color = (p == 0 ? you : bot).withValues(alpha: active ? 1 : 0.35));
      drawCenteredText(canvas, p == 0 ? '🙂 You' : '🤖 Computer', Offset(x, -345), size: 16, color: ink);
      drawCenteredText(canvas, List.generate(WordChain.startHearts, (i) => i < wc.hearts[p] ? '❤️' : '🖤').join(' '), Offset(x, -318), size: 14);
    }

    // Turn timer.
    if (g.phase == ChainPhase.you) {
      final bar = Rect.fromLTWH(-180, -288, 360, 8);
      canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(4)), Paint()..color = const Color(0x33FFFFFF));
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * g.timeLeft / WordChain.turnTime, bar.height), const Radius.circular(4)),
        Paint()..color = g.timeLeft < 5 ? const Color(0xFFFF6B6B) : gold,
      );
    }

    // The chain so far, newest at the bottom.
    final recent = wc.chain.length > 5 ? wc.chain.sublist(wc.chain.length - 5) : wc.chain;
    for (var i = 0; i < recent.length; i++) {
      final link = recent[i];
      final y = -250.0 + (5 - recent.length + i) * 46;
      final x = link.who == 0 ? 70.0 : -70.0;
      final newest = i == recent.length - 1;
      _bubble(canvas, link.word, Offset(x, y), link.who == 0 ? you : bot, highlightLast: newest, alpha: newest ? 1 : 0.55 + 0.1 * i);
    }
    if (wc.chain.isEmpty) {
      drawCenteredText(canvas, 'Each word starts with the', const Offset(0, -200), size: 16, color: ink.withValues(alpha: 0.7), weight: FontWeight.w600);
      drawCenteredText(canvas, 'last letter of the one before', const Offset(0, -176), size: 16, color: ink.withValues(alpha: 0.7), weight: FontWeight.w600);
    }

    // The big letter you need.
    drawCenteredText(canvas, g.message, const Offset(0, 0), size: 15, color: g.messageBad ? const Color(0xFFFF8A80) : ink.withValues(alpha: 0.85), weight: FontWeight.w700);

    // Input / computer typing box.
    final box = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(g.inputShake, 70), width: 330, height: 70), const Radius.circular(18));
    switch (g.phase) {
      case ChainPhase.you:
        canvas.drawRRect(box, Paint()..color = const Color(0xFFF5F5F5));
        final first = g.input.substring(0, 1).toUpperCase();
        final rest = g.input.substring(1).toUpperCase();
        final cursor = (g.time * 2).floor().isEven ? '|' : ' ';
        final tp = TextPainter(
          text: TextSpan(children: [
            TextSpan(text: first, style: const TextStyle(color: Color(0xFF00897B), fontSize: 34, fontWeight: FontWeight.w900)),
            TextSpan(text: rest + cursor, style: const TextStyle(color: Color(0xFF0F2A2E), fontSize: 34, fontWeight: FontWeight.w900)),
          ]),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(g.inputShake, 70) - Offset(tp.width / 2, tp.height / 2));
      case ChainPhase.botThinking:
        canvas.drawRRect(box, Paint()..color = bot.withValues(alpha: 0.4));
        final dots = '.' * ((g.time * 3).floor() % 4);
        drawCenteredText(canvas, '🤖 thinking$dots', const Offset(0, 70), size: 22, color: ink);
      case ChainPhase.botTyping:
        canvas.drawRRect(box, Paint()..color = bot.withValues(alpha: 0.6));
        drawCenteredText(canvas, g.botWord!.substring(0, g.botShown).toUpperCase(), const Offset(0, 70), size: 34, color: ink);
      case ChainPhase.result:
        canvas.drawRRect(box, Paint()..color = const Color(0x33FFFFFF));
        drawCenteredText(canvas, 'Next letter: ${wc.letter.toUpperCase()}', const Offset(0, 70), size: 24, color: gold);
    }

    WordChainGame.keyboard.render(canvas, base: const Color(0xFF26474C), fill: (k) {
      if (k == enterKey) return const Color(0xFF00897B);
      return null;
    });
  }

  void _bubble(Canvas canvas, String word, Offset at, Color color, {required bool highlightLast, required double alpha}) {
    final tp = TextPainter(
      text: TextSpan(children: [
        TextSpan(text: word.substring(0, word.length - 1).toUpperCase(), style: TextStyle(color: ink.withValues(alpha: alpha), fontSize: 20, fontWeight: FontWeight.w900)),
        TextSpan(text: word[word.length - 1].toUpperCase(), style: TextStyle(color: highlightLast ? gold : ink.withValues(alpha: alpha), fontSize: 20, fontWeight: FontWeight.w900)),
      ]),
      textDirection: TextDirection.ltr,
    )..layout();
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: tp.width + 28, height: 38), const Radius.circular(19));
    canvas.drawRRect(r, Paint()..color = color.withValues(alpha: alpha.clamp(0, 1) * 0.9));
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }
}
