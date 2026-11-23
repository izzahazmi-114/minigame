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
import '../../shared/mini_game.dart';
import 'anagram_logic.dart';

/// Anagram Scramble: unscramble the letters into a word before the clock
/// runs out.
class AnagramGame extends FlameGame with TapCallbacks, KeyboardEvents, MiniGame<World> {
  AnagramGame({this.rng, this.dictionary});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double roundTime = 60;
  static const double solveBonus = 4;
  static const double skipCost = 5;
  static const double tile = 44;
  static const double tileGap = 4;

  static const List<String> buttons = ['Shuffle', 'Clear', '💡 Hint', 'Skip'];
  static Offset buttonPos(int i) => Offset((i - 1.5) * 96, 170);

  final Random? rng;
  Dictionary? dictionary;
  final ValueNotifier<String> status = ValueNotifier('');

  late Anagram anagram;
  double timeLeft = roundTime;
  double time = 0;

  /// Set while a full but wrong word is shown red, or a solved one green.
  double? _wrongTimer;
  double? _solvedTimer;
  double? _endTimer;

  @override
  String get scoreKey => 'anagram';

  @override
  Color backgroundColor() => const Color(0xFF1E3A34);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    dictionary ??= await Dictionary.load();
    world.add(AnagramView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    anagram = Anagram(isWord: dictionary!.contains, rng: rng);
    timeLeft = roundTime;
    _wrongTimer = _solvedTimer = _endTimer = null;
  }

  static double _rowX(int i, int n) => (i - (n - 1) / 2) * (tile + tileGap);

  /// Where scrambled tile [i] sits on the table.
  Offset tablePos(int i) => Offset(_rowX(i, anagram.tiles.length), 40);

  /// Where answer slot [i] is.
  Offset slotPos(int i) => Offset(_rowX(i, anagram.tiles.length), -110);

  bool get canPlay => _wrongTimer == null && _solvedTimer == null && _endTimer == null && !isGameOver.value;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || !canPlay) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    final a = anagram;
    for (var i = 0; i < a.tiles.length; i++) {
      if (!a.isPlaced(i) && (p - tablePos(i)).distance < tile * 0.6) {
        tapTile(i);
        return;
      }
    }
    for (var s = 0; s < a.placed.length; s++) {
      if ((p - slotPos(s)).distance < tile * 0.6) {
        tapTile(a.placed[s]);
        return;
      }
    }
    for (var b = 0; b < buttons.length; b++) {
      final at = buttonPos(b);
      if ((p.dx - at.dx).abs() < 46 && (p.dy - at.dy).abs() < 24) {
        pressButton(b);
        return;
      }
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (!canPlay) return KeyEventResult.handled;
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      anagram.backspace();
      sfx(Sfx.click, volume: 0.4);
      return KeyEventResult.handled;
    }
    final c = event.character?.toLowerCase();
    if (c == null || !RegExp(r'^[a-z]$').hasMatch(c)) return KeyEventResult.ignored;
    _result(anagram.typeLetter(c));
    return KeyEventResult.handled;
  }

  void tapTile(int i) {
    if (!canPlay) return;
    _result(anagram.tap(i));
  }

  void _result(AnagramResult r) {
    switch (r) {
      case AnagramResult.placed:
        sfx(Sfx.place, volume: 0.5);
      case AnagramResult.wrong:
        sfx(Sfx.error, volume: 0.6);
        shake(5);
        _wrongTimer = 0;
      case AnagramResult.solved:
        _solve();
      case AnagramResult.ignored:
        break;
    }
  }

  void pressButton(int b) {
    if (!canPlay) return;
    final a = anagram;
    switch (b) {
      case 0:
        a.clear();
        a.shuffle();
        sfx(Sfx.shuffle, volume: 0.6);
      case 1:
        a.clear();
        sfx(Sfx.slide, volume: 0.5);
      case 2:
        sfx(Sfx.powerup, volume: 0.6);
        if (a.hint()) _solve();
      case 3:
        timeLeft = max(0, timeLeft - skipCost);
        world.add(FloatingText(a.word.toUpperCase(), at: Vector2(0, -40), color: const Color(0xFFFFFFFF), fontSize: 26, rise: 40, life: 1.4));
        sfx(Sfx.whoosh);
        a.next();
    }
  }

  void _solve() {
    final a = anagram;
    final pts = a.points;
    final longer = a.solved % Anagram.perLength == 0 && a.length > a.word.length;
    addScore(pts);
    timeLeft += solveBonus;
    sfx(Sfx.success);
    buzz();
    final g = a.guess;
    world.add(FloatingText(g == a.word ? '+$pts' : '${g.toUpperCase()} works too! +$pts', at: Vector2(0, -180), color: const Color(0xFFFFE066), fontSize: 26, rise: 40, life: 1.1));
    world.add(Burst(at: Vector2(0, -110), color: const Color(0xFFFFE066), count: 26, speed: 200, size: 4));
    if (longer) {
      sfx(Sfx.levelup, volume: 0.6);
      world.add(FloatingText('Now ${a.length}-letter words!', at: Vector2(0, -250), color: const Color(0xFF80CBC4), fontSize: 22, rise: 20, life: 1.6));
    }
    _solvedTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 0.8) endGame();
      return;
    }
    final w = _wrongTimer;
    if (w != null) {
      _wrongTimer = w + dt;
      if (_wrongTimer! > 0.6) {
        _wrongTimer = null;
        anagram.clear();
      }
    }
    final s = _solvedTimer;
    if (s != null) {
      _solvedTimer = s + dt;
      if (_solvedTimer! > 0.7) {
        _solvedTimer = null;
        anagram.next();
      }
      return; // The clock waits while the solved word shows.
    }
    final before = timeLeft.ceil();
    timeLeft = max(0, timeLeft - dt);
    if (timeLeft <= 5 && timeLeft.ceil() != before) sfx(Sfx.tick);
    status.value = '${anagram.solved} solved · ${timeLeft.ceil()}s';
    if (timeLeft <= 0) {
      status.value = 'Time! ${anagram.solved} solved';
      _endTimer = 0;
    }
  }
}

class AnagramView extends Component with HasGameReference<AnagramGame> {
  static const Color ink = Color(0xFFFFFFFF);
  static const Color wood = Color(0xFFF2D49B);
  static const Color woodDark = Color(0xFFC9A46A);

  @override
  void render(Canvas canvas) {
    final g = game;
    final a = g.anagram;
    final view = g.camera.visibleWorldRect;

    // Timer bar.
    final bar = Rect.fromLTWH(view.left + 30, -330, view.width - 60, 10);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * min(1.0, g.timeLeft / AnagramGame.roundTime), bar.height), const Radius.circular(5)),
      Paint()..color = g.timeLeft < 10 ? const Color(0xFFFF6B6B) : const Color(0xFF80CBC4),
    );
    drawCenteredText(canvas, '${g.timeLeft.ceil()}s', const Offset(0, -302), size: 16, color: ink.withValues(alpha: 0.7));
    drawCenteredText(canvas, 'Unscramble the ${a.tiles.length} letters', const Offset(0, -230), size: 18, color: ink, weight: FontWeight.w700);

    // Answer slots.
    final wrong = g._wrongTimer != null;
    final solved = g._solvedTimer != null;
    for (var i = 0; i < a.tiles.length; i++) {
      final at = g.slotPos(i);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: AnagramGame.tile, height: AnagramGame.tile), const Radius.circular(8));
      if (i < a.placed.length) {
        final fill = solved ? const Color(0xFF81C784) : (wrong ? const Color(0xFFE57373) : (i < a.hinted ? const Color(0xFFB2DFDB) : wood));
        _tile(canvas, at, a.tiles[a.placed[i]], fill);
      } else {
        canvas.drawRRect(r, Paint()..color = const Color(0x22FFFFFF));
        canvas.drawRRect(r, Paint()
          ..color = const Color(0x55FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
      }
    }

    // The table of letters still to place.
    final table = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 40), width: 400, height: 80), const Radius.circular(16));
    canvas.drawRRect(table, Paint()..color = const Color(0xFF2E5049));
    for (var i = 0; i < a.tiles.length; i++) {
      if (a.isPlaced(i)) continue;
      final bob = sin(g.time * 2 + i) * 2;
      _tile(canvas, g.tablePos(i).translate(0, bob), a.tiles[i], wood);
    }

    drawCenteredText(canvas, 'Tap letters in order · tap a placed letter to take it back', const Offset(0, 105), size: 12, color: ink.withValues(alpha: 0.6), weight: FontWeight.w600);

    for (var b = 0; b < AnagramGame.buttons.length; b++) {
      final at = AnagramGame.buttonPos(b);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 88, height: 44), const Radius.circular(22));
      canvas.drawRRect(r, Paint()
        ..color = ink.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      drawCenteredText(canvas, b == 3 ? 'Skip −5s' : AnagramGame.buttons[b], at, size: 14, color: ink);
    }

    final next = Anagram.minLength + (a.solved ~/ Anagram.perLength + 1);
    if (next <= Anagram.maxLength) {
      final left = Anagram.perLength - a.solved % Anagram.perLength;
      drawCenteredText(canvas, '$left more to unlock $next-letter words', const Offset(0, 240), size: 14, color: ink.withValues(alpha: 0.55), weight: FontWeight.w600);
    }
  }

  void _tile(Canvas canvas, Offset at, String letter, Color fill) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: AnagramGame.tile, height: AnagramGame.tile), const Radius.circular(8));
    canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = woodDark);
    canvas.drawRRect(r, Paint()..color = fill);
    drawCenteredText(canvas, letter.toUpperCase(), at, size: 26, color: const Color(0xFF3E2723));
  }
}
