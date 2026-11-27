import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/common_words.dart';
import '../../shared/dictionary.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'letter_grid_logic.dart';

enum WordResult { found, repeat, notWord, tooShort }

/// Letter Grid: shake the dice, then drag across touching letters to make
/// as many words as you can before time runs out.
class LetterGridGame extends FlameGame with DragCallbacks, TapCallbacks, MiniGame<World> {
  LetterGridGame({Random? rng, this.dictionary}) : rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double roundTime = 120;
  static const double shakeTime = 1.1;
  static const double cell = 86;
  static const int shakesPerRun = 1;
  static const Color ink = Color(0xFF3B2F2A);
  static const Color accent = Color(0xFFE8833A);

  final Random rng;
  Dictionary? dictionary;
  final ValueNotifier<String> status = ValueNotifier('');

  LetterGrid grid = LetterGrid(List.filled(16, 'A'));

  /// Every word the grid can make, with a path for each.
  Map<String, List<int>> allWords = {};

  /// Words found, newest last.
  final List<String> found = [];

  /// The dice in the word being dragged.
  final List<int> path = [];

  double timeLeft = roundTime;
  int shakesLeft = shakesPerRun;
  bool hasWords = false;

  /// Time left in the shaking animation, or 0.
  double shaking = 0;

  WordResult? lastResult;
  String lastWord = '';
  double resultAge = 9;

  @override
  String get scoreKey => 'letter_grid';

  @override
  Color backgroundColor() => const Color(0xFFF6EBDD);

  static final Vector2 gridOrigin = Vector2(-cell * 2, -232);

  Vector2 dieCenter(int i) => gridOrigin + Vector2((i % 4 + 0.5) * cell, (i ~/ 4 + 0.5) * cell);

  static const Rect shakeButton = Rect.fromLTWH(-180, 140, 130, 46);

  /// The die under [p]. Only the middle of a die counts, so diagonal drags
  /// don't clip the neighbours.
  int? dieAt(Vector2 p) {
    for (var i = 0; i < 16; i++) {
      if (dieCenter(i).distanceTo(p) <= cell * 0.38) return i;
    }
    return null;
  }

  bool get canPlay => hasWords && !isGameOver.value && !paused && shaking <= 0;

  String get currentWord => grid.wordFor(path);

  /// The longest word the player found.
  String get longestFound => found.fold('', (a, b) => b.length > a.length ? b : a);

  /// The longest everyday word the player missed.
  String? get bestMissed {
    final common = commonWords.toSet();
    final missed = allWords.keys.where((w) => common.contains(w) && !found.contains(w)).toList()..sort((a, b) => b.length.compareTo(a.length));
    return missed.isEmpty ? null : missed.first;
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(LetterGridView());
    await loadBest();
    dictionary ??= await Dictionary.load();
    hasWords = true;
    resetGame();
  }

  @override
  void resetGame() {
    if (!hasWords) return;
    found.clear();
    timeLeft = roundTime;
    shakesLeft = shakesPerRun;
    _shake();
  }

  void _shake() {
    final (g, words) = shakeGoodGrid(rng, dictionary!);
    grid = g;
    allWords = words;
    path.clear();
    shaking = shakeTime;
    lastResult = null;
    sfx(Sfx.dice);
    buzz(heavy: true);
    _updateStatus();
  }

  /// Uses the run's one reshake for a fresh grid. Words found so far stay.
  void reshake() {
    if (!canPlay || shakesLeft <= 0) return;
    shakesLeft--;
    _shake();
  }

  void _updateStatus() {
    status.value = '${found.length} ${found.length == 1 ? 'word' : 'words'} found';
  }

  /// Adds die [i] to the word, or steps back if it's the one before last.
  void select(int i) {
    if (!canPlay) return;
    if (path.isNotEmpty && path.last == i) return;
    if (path.length >= 2 && path[path.length - 2] == i) {
      path.removeLast();
      sfx(Sfx.tick, volume: 0.4);
      return;
    }
    if (path.contains(i)) return;
    if (path.isNotEmpty && !grid.touching(path.last, i)) return;
    path.add(i);
    sfx(Sfx.tick, volume: 0.5);
  }

  /// Checks the dragged word and clears the path.
  WordResult? submit() {
    if (path.isEmpty) return null;
    final word = currentWord;
    path.clear();
    if (!canPlay) return null;
    final WordResult result;
    if (word.length < LetterGrid.minLength) {
      result = WordResult.tooShort;
      if (word.length == 1) return null; // just a tap
    } else if (found.contains(word)) {
      result = WordResult.repeat;
      sfx(Sfx.select);
    } else if (dictionary!.contains(word)) {
      result = WordResult.found;
      found.add(word);
      final points = LetterGrid.pointsFor(word.length);
      addScore(points);
      sfx(word.length >= 6 ? Sfx.star : Sfx.coin);
      buzz();
      world.add(FloatingText('+$points', at: Vector2(0, -282), color: const Color(0xFF3BA55C), fontSize: 26, rise: 40, life: 0.8));
      _updateStatus();
    } else {
      result = WordResult.notWord;
      sfx(Sfx.error, volume: 0.6);
      shake(4);
    }
    lastResult = result;
    lastWord = word;
    resultAge = 0;
    return result;
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    path.clear();
    final i = dieAt(camera.globalToLocal(event.canvasPosition));
    if (i != null) select(i);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (path.isEmpty) return;
    final i = dieAt(camera.globalToLocal(event.canvasEndPosition));
    if (i != null) select(i);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    submit();
  }

  @override
  void onTapUp(TapUpEvent event) {
    final p = camera.globalToLocal(event.canvasPosition);
    if (shakeButton.contains(p.toOffset())) reshake();
  }

  @override
  void update(double dt) {
    super.update(dt);
    resultAge += dt;
    if (!hasWords || isGameOver.value) return;
    if (shaking > 0) {
      shaking = max(0, shaking - dt);
      return;
    }
    timeLeft -= dt;
    if (timeLeft <= 0) {
      timeLeft = 0;
      path.clear();
      endGame();
    }
  }
}

/// Draws the timer, the word being made, the dice and the found words.
class LetterGridView extends Component with HasGameReference<LetterGridGame> {
  double _time = 0;

  static const List<String> _alphabet = ['A', 'B', 'C', 'D', 'E', 'G', 'H', 'K', 'L', 'M', 'N', 'O', 'P', 'R', 'S', 'T', 'U', 'W'];

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    _timer(canvas);
    _wordLine(canvas);

    // Wooden tray.
    final tray = Rect.fromLTWH(LetterGridGame.gridOrigin.x, LetterGridGame.gridOrigin.y, LetterGridGame.cell * 4, LetterGridGame.cell * 4).inflate(12);
    canvas.drawRRect(RRect.fromRectAndRadius(tray.shift(const Offset(0, 5)), const Radius.circular(22)), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(RRect.fromRectAndRadius(tray, const Radius.circular(22)), Paint()..color = const Color(0xFFB9784A));
    canvas.drawRRect(RRect.fromRectAndRadius(tray.deflate(6), const Radius.circular(17)), Paint()..color = const Color(0xFF8E5532));

    // A line through the dice in the word.
    if (g.path.length > 1) {
      final line = Path()..moveTo(g.dieCenter(g.path.first).x, g.dieCenter(g.path.first).y);
      for (final i in g.path.skip(1)) {
        line.lineTo(g.dieCenter(i).x, g.dieCenter(i).y);
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = LetterGridGame.accent.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (var i = 0; i < 16; i++) {
      _die(canvas, i);
    }

    _shakeButton(canvas);
    _foundWords(canvas);
  }

  void _timer(Canvas canvas) {
    final g = game;
    final t = g.timeLeft / LetterGridGame.roundTime;
    final bar = const Rect.fromLTWH(-180, -350, 360, 14);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(7)), Paint()..color = const Color(0x22000000));
    final low = g.timeLeft < 15;
    final color = low ? Color.lerp(const Color(0xFFE5404F), const Color(0xFFFF8A8A), (sin(_time * 8) + 1) / 2)! : const Color(0xFF3BA55C);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * t, bar.height), const Radius.circular(7)), Paint()..color = color);
    final secs = g.timeLeft.ceil();
    _text(canvas, '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}', const Offset(0, -322), 18, low ? const Color(0xFFE5404F) : LetterGridGame.ink);
  }

  void _wordLine(Canvas canvas) {
    final g = game;
    if (g.path.isNotEmpty) {
      final word = g.currentWord.toUpperCase();
      final pts = LetterGrid.pointsFor(word.length);
      _text(canvas, word, const Offset(0, -282), 34, LetterGridGame.ink);
      if (pts > 0) _text(canvas, '$pts pt${pts == 1 ? '' : 's'}', const Offset(0, -257), 13, const Color(0x993B2F2A));
      return;
    }
    final r = g.lastResult;
    if (r == null || g.resultAge > 1.2) {
      if (g.shaking > 0) _text(canvas, 'Shaking…', const Offset(0, -282), 26, const Color(0x993B2F2A));
      return;
    }
    final a = (1 - (g.resultAge - 0.8) / 0.4).clamp(0.0, 1.0);
    final (text, color) = switch (r) {
      WordResult.found => (g.lastWord.toUpperCase(), const Color(0xFF3BA55C)),
      WordResult.repeat => ('Already found', const Color(0xFFD9A21B)),
      WordResult.notWord => ('Not a word', const Color(0xFFE5404F)),
      WordResult.tooShort => ('3 letters or more', const Color(0xFFD9A21B)),
    };
    _text(canvas, text, const Offset(0, -282), r == WordResult.found ? 34 : 24, color.withValues(alpha: a));
  }

  void _die(Canvas canvas, int i) {
    final g = game;
    var c = g.dieCenter(i).toOffset();
    var angle = 0.0;
    var label = g.grid.label(i);
    if (g.shaking > 0) {
      // Rattle and flick through letters, settling as the shake ends.
      final k = g.shaking / LetterGridGame.shakeTime;
      c = c.translate(sin(_time * 40 + i * 1.7) * 10 * k, cos(_time * 37 + i * 2.3) * 10 * k);
      angle = sin(_time * 25 + i) * 0.5 * k;
      if (k > 0.25) label = _alphabet[((_time * 18).floor() + i * 5) % _alphabet.length];
    }
    final selected = g.path.contains(i);
    final isLast = g.path.isNotEmpty && g.path.last == i;
    final size = LetterGridGame.cell * 0.84 * (isLast ? 1.06 : 1.0);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: size, height: size), Radius.circular(size * 0.2));
    canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(r, Paint()..color = selected ? const Color(0xFFFFD9B0) : const Color(0xFFFFFBF4));
    canvas.drawRRect(
      r.deflate(3),
      Paint()
        ..color = selected ? LetterGridGame.accent : const Color(0x14000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 3 : 1.5,
    );
    _text(canvas, label, Offset.zero, label.length > 1 ? 30 : 38, LetterGridGame.ink);
    canvas.restore();
  }

  void _shakeButton(Canvas canvas) {
    final g = game;
    const rect = LetterGridGame.shakeButton;
    final enabled = g.shakesLeft > 0 && g.shaking <= 0;
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(rr, Paint()..color = enabled ? LetterGridGame.ink : const Color(0xFFE3D6C6));
    _text(canvas, 'Shake ${g.shakesLeft}', rect.center, 17, enabled ? const Color(0xFFFFFFFF) : const Color(0xFFB0A090));
    final best = g.longestFound;
    if (best.isNotEmpty) {
      _text(canvas, 'Longest: ${best.toUpperCase()}', Offset(70, rect.center.dy), 15, const Color(0x993B2F2A));
    }
  }

  /// Found words as chips, newest first, as many rows as fit.
  void _foundWords(Canvas canvas) {
    final g = game;
    const left = -186.0, right = 186.0, top = 202.0, rowH = 30.0, maxRows = 5;
    var x = left, y = top;
    var row = 0;
    for (final w in g.found.reversed) {
      final tp = _painter(w.toUpperCase(), 14, LetterGridGame.ink);
      final width = tp.width + 18;
      if (x + width > right) {
        row++;
        if (row >= maxRows) break;
        x = left;
        y += rowH;
      }
      final rect = Rect.fromLTWH(x, y, width, 24);
      final fresh = w == g.found.last && g.resultAge < 0.4;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)), Paint()..color = fresh ? const Color(0xFFBDE5C8) : const Color(0xFFEADBC8));
      tp.paint(canvas, Offset(rect.left + 9, rect.center.dy - tp.height / 2));
      x += width + 6;
    }
  }

  TextPainter _painter(String text, double size, Color color) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  void _text(Canvas canvas, String text, Offset center, double size, Color color) {
    final tp = _painter(text, size, color);
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
