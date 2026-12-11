import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'kira_duit_logic.dart';

/// Where the stall is: serving a customer, a customer just served, or a
/// customer who walked off (the right money is shown).
enum StallPhase { serving, served, walkedOff }

/// Kira Duit: run a stall. Tap notes and coins onto the counter to pay the
/// exact price, then (from level 4) to give the right change. A customer
/// who waits too long walks off and costs one of three lives.
class KiraDuitGame extends FlameGame with TapCallbacks, MiniGame<World> {
  KiraDuitGame({this.rng});

  static final Vector2 viewSize = Vector2(420, 760);
  static const double servedTime = 0.6;
  static const double revealTime = 1.5;

  /// What the customer wants, below the top bar and timer.
  static const Rect customerCard = Rect.fromLTWH(-190, -205, 380, 120);

  /// Where money is put down.
  static const Rect counterArea = Rect.fromLTWH(-190, -72, 380, 158);
  static const Rect clearButton = Rect.fromLTWH(96, 94, 94, 36);

  final Random? rng;
  final ValueNotifier<String> status = ValueNotifier('');

  late KiraDuit stall;
  StallPhase phase = StallPhase.serving;
  double timeLeft = KiraDuit.customerTime(1);
  double _phaseTime = 0;
  double? _endTimer;

  @override
  String get scoreKey => 'kira_duit';

  @override
  Color backgroundColor() => const Color(0xFF13261B);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(KiraDuitView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    stall = KiraDuit(rng: rng);
    phase = StallPhase.serving;
    timeLeft = KiraDuit.customerTime(1);
    _phaseTime = 0;
    _endTimer = null;
  }

  static Offset heartCenter(int i) => Offset(-168 + i * 28.0, -246);

  /// Tray piece [i] of [count]: two rows of five below the counter.
  Rect trayRect(int i, int count) {
    const w = 70.0, h = 56.0, gap = 6.0;
    final perRow = min(5, count);
    final row = i ~/ 5, col = i % 5;
    final inRow = row == 0 ? perRow : count - 5;
    final left = -(inRow * w + (inRow - 1) * gap) / 2;
    return Rect.fromLTWH(left + col * (w + gap), 150 + row * (h + 12), w, h);
  }

  /// Counter piece [i]: rows of five inside the counter.
  Rect counterRect(int i) {
    const w = 66.0, h = 32.0;
    final row = i ~/ 5, col = i % 5;
    return Rect.fromLTWH(counterArea.left + 12 + col * (w + 6), counterArea.top + 10 + row * (h + 4), w, h);
  }

  /// The fewest-pieces way to make the target, shown when a customer walks off.
  List<int> get revealWay => KiraDuit.fewestWay(stall.customer.target, KiraDuit.trayFor(stall.level));

  bool get _canTap => phase == StallPhase.serving && _endTimer == null && !isGameOver.value;

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    final tray = KiraDuit.trayFor(stall.level);
    for (var i = 0; i < tray.length; i++) {
      if (trayRect(i, tray.length).inflate(2).contains(p)) {
        tapTray(tray[i]);
        return;
      }
    }
    for (var i = 0; i < stall.counter.length; i++) {
      if (counterRect(i).contains(p)) {
        tapCounter(i);
        return;
      }
    }
    if (clearButton.inflate(4).contains(p)) clearCounter();
  }

  void tapTray(int sen) {
    if (!_canTap) return;
    final before = stall.counter.length;
    final done = stall.put(sen);
    if (stall.counter.length == before) return;
    sfx(isNote(sen) ? Sfx.paper : Sfx.coin, volume: 0.5);
    if (done) _serve();
  }

  void tapCounter(int index) {
    if (!_canTap) return;
    final done = stall.take(index);
    sfx(Sfx.tap, volume: 0.4);
    if (done) _serve();
  }

  void clearCounter() {
    if (!_canTap || stall.counter.isEmpty) return;
    stall.clear();
    sfx(Sfx.whoosh, volume: 0.4);
  }

  void _serve() {
    final levelBefore = stall.level;
    final points = stall.serve(timeLeft);
    addScore(points);
    sfx(Sfx.success, volume: 0.6);
    final at = Vector2(0, counterArea.center.dy);
    world.add(FloatingText('+$points', at: at, color: const Color(0xFF7CFFB2), fontSize: 26, rise: 30, life: 0.8));
    if (stall.lastTepat) {
      world.add(FloatingText('Tepat!', at: at + Vector2(0, -34), color: const Color(0xFFFFE14D), fontSize: 22, rise: 30, life: 0.8));
    }
    if (stall.level > levelBefore) {
      sfx(Sfx.levelup);
      final news = switch (stall.level) {
        4 => 'Now give change!',
        6 => 'Two items!',
        8 => 'Three items!',
        _ => 'Level ${stall.level}!',
      };
      world.add(FloatingText(news, at: Vector2(0, customerCard.center.dy), color: const Color(0xFFFFE14D), fontSize: 28, rise: 40, life: 1.3));
      world.add(Burst(at: Vector2(0, customerCard.center.dy), color: const Color(0xFFFFE14D), count: 22, speed: 180, size: 4));
    }
    phase = StallPhase.served;
    _phaseTime = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 0.8) endGame();
      return;
    }
    status.value = 'Level ${stall.level} · ${stall.served} served';
    switch (phase) {
      case StallPhase.serving:
        timeLeft = max(0, timeLeft - dt);
        if (timeLeft <= 0) {
          stall.walkOff();
          sfx(Sfx.error, volume: 0.6);
          shake(5);
          buzz();
          final lost = heartCenter(stall.lives);
          world.add(FloatingText('−1', at: Vector2(lost.dx, lost.dy), color: const Color(0xFFFF6B6B), fontSize: 22, rise: 24, life: 0.8));
          phase = StallPhase.walkedOff;
          _phaseTime = 0;
        }
      case StallPhase.served || StallPhase.walkedOff:
        _phaseTime += dt;
        if (_phaseTime > (phase == StallPhase.served ? servedTime : revealTime)) {
          if (stall.over) {
            status.value = 'Out of lives! ${stall.served} served';
            _endTimer = 0;
            return;
          }
          stall.next();
          timeLeft = KiraDuit.customerTime(stall.level);
          phase = StallPhase.serving;
        }
    }
  }
}

class KiraDuitView extends Component with HasGameReference<KiraDuitGame> {
  static const Color ink = Color(0xFFF2F7F1);
  static const Color gold = Color(0xFFFFE14D);

  static const Map<int, Color> noteColours = {
    100: Color(0xFF2F6FD6),
    500: Color(0xFF2E9E5B),
    1000: Color(0xFFD64545),
    2000: Color(0xFFF08C2E),
    5000: Color(0xFF1FA39A),
    10000: Color(0xFF8E44AD),
  };

  @override
  void render(Canvas canvas) {
    final g = game;
    final s = g.stall;
    final c = s.customer;
    final view = g.camera.visibleWorldRect;

    for (var i = 0; i < KiraDuit.startLives; i++) {
      drawCenteredText(canvas, i < s.lives ? '♥' : '♡', KiraDuitGame.heartCenter(i), size: 22, color: i < s.lives ? const Color(0xFFFF4D4D) : const Color(0x66FFFFFF));
    }
    for (var i = 0; i < KiraDuit.maxLevel; i++) {
      canvas.drawCircle(Offset(172 - (KiraDuit.maxLevel - 1 - i) * 18.0, -246), 6, Paint()..color = i < s.level ? gold : const Color(0x33FFFFFF));
    }

    // How long the customer will wait.
    final bar = Rect.fromLTWH(view.left + 30, -222, view.width - 60, 10);
    final share = g.phase == StallPhase.serving ? g.timeLeft / KiraDuit.customerTime(s.level) : 0.0;
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * share, bar.height), const Radius.circular(5)),
      Paint()..color = share < 0.35 ? const Color(0xFFFF6B6B) : gold,
    );

    // The customer.
    const card = KiraDuitGame.customerCard;
    final cardR = RRect.fromRectAndRadius(card, const Radius.circular(22));
    canvas.drawRRect(cardR.shift(const Offset(0, 5)), Paint()..color = const Color(0x66000000));
    canvas.drawRRect(cardR, Paint()..color = const Color(0xFFFFF4DC));
    final face = switch (g.phase) {
      StallPhase.served => '😄',
      StallPhase.walkedOff => '😠',
      _ => share < 0.35 ? '😟' : '🙂',
    };
    drawCenteredText(canvas, face, Offset(card.left + 42, card.center.dy), size: 44, color: ink);
    const textX = 30.0;
    const dark = Color(0xFF2B2416);
    if (!c.wantsChange) {
      drawCenteredText(canvas, 'Bayar ${rm(c.total)}', Offset(textX, card.top + 44), size: 30, color: dark, weight: FontWeight.w900);
      drawCenteredText(canvas, 'Put the exact price on the counter', Offset(textX, card.top + 84), size: 14, color: const Color(0xFF6B5E45));
    } else if (c.prices.length == 1) {
      drawCenteredText(canvas, '${rm(c.total)} — paid with ${rm(c.paidWith!)}', Offset(textX, card.top + 44), size: 22, color: dark, weight: FontWeight.w900);
      drawCenteredText(canvas, 'Give the baki', Offset(textX, card.top + 84), size: 16, color: const Color(0xFF6B5E45), weight: FontWeight.w700);
    } else {
      drawCenteredText(canvas, c.prices.map(rm).join(' + '), Offset(textX, card.top + 38), size: c.prices.length == 3 ? 16 : 20, color: dark, weight: FontWeight.w900);
      drawCenteredText(canvas, 'Paid with ${rm(c.paidWith!)}', Offset(textX, card.top + 68), size: 18, color: dark, weight: FontWeight.w800);
      drawCenteredText(canvas, 'Give the baki', Offset(textX, card.top + 96), size: 14, color: const Color(0xFF6B5E45), weight: FontWeight.w700);
    }

    // The counter.
    const counter = KiraDuitGame.counterArea;
    final counterR = RRect.fromRectAndRadius(counter, const Radius.circular(18));
    canvas.drawRRect(counterR, Paint()..color = const Color(0xFF8A5A33));
    canvas.drawRRect(counterR.deflate(5), Paint()..color = const Color(0xFFA06A3E));
    final walked = g.phase == StallPhase.walkedOff;
    final pieces = walked ? g.revealWay : s.counter;
    for (var i = 0; i < pieces.length && i < KiraDuit.maxCounter; i++) {
      drawPiece(canvas, pieces[i], g.counterRect(i));
    }
    if (s.counter.isEmpty && !walked) {
      drawCenteredText(canvas, 'Tap money below to put it here', counter.center, size: 15, color: const Color(0xAAFFF4DC));
    }

    // The total, or what it should have been.
    final totalAt = Offset(counter.left + 90, KiraDuitGame.clearButton.center.dy);
    if (walked) {
      final what = c.wantsChange ? 'Baki was' : 'Price was';
      drawCenteredText(canvas, '$what ${rm(c.target)}', totalAt.translate(30, 0), size: 18, color: const Color(0xFFFFB3B3), weight: FontWeight.w800);
    } else {
      final total = s.counterTotal;
      final over = s.tooMuch;
      drawCenteredText(canvas, over ? '${rm(total)}  Too much!' : 'Counter: ${rm(total)}', totalAt.translate(over ? 20 : 0, 0), size: 18, color: over ? const Color(0xFFFF6B6B) : ink, weight: FontWeight.w800);
      final clear = RRect.fromRectAndRadius(KiraDuitGame.clearButton, const Radius.circular(14));
      canvas.drawRRect(clear, Paint()..color = const Color(0xFF2E4A38));
      drawCenteredText(canvas, 'Clear', KiraDuitGame.clearButton.center, size: 16, color: ink, weight: FontWeight.w700);
    }

    // The tray.
    final tray = KiraDuit.trayFor(s.level);
    for (var i = 0; i < tray.length; i++) {
      drawPiece(canvas, tray[i], g.trayRect(i, tray.length));
    }
  }

  /// A simple note (rounded rectangle) or coin (circle) with its value.
  static void drawPiece(Canvas canvas, int sen, Rect r) {
    if (isNote(sen)) {
      final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height * 0.18));
      canvas.drawRRect(rr.shift(const Offset(0, 2)), Paint()..color = const Color(0x55000000));
      canvas.drawRRect(rr, Paint()..color = noteColours[sen]!);
      canvas.drawRRect(rr.deflate(3), Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
      drawCenteredText(canvas, 'RM${sen ~/ 100}', r.center, size: r.height * 0.32, color: const Color(0xFFFFFFFF), weight: FontWeight.w900);
    } else {
      final radius = min(r.width, r.height) / 2 * 0.92;
      final golden = sen >= 20;
      canvas.drawCircle(r.center.translate(0, 2), radius, Paint()..color = const Color(0x55000000));
      canvas.drawCircle(r.center, radius, Paint()..color = golden ? const Color(0xFFE0B84A) : const Color(0xFFC9CED6));
      canvas.drawCircle(r.center, radius * 0.8, Paint()
        ..color = golden ? const Color(0xFFB8902E) : const Color(0xFF9AA1AB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
      drawCenteredText(canvas, '$sen', r.center.translate(0, -radius * 0.12), size: radius * 0.8, color: const Color(0xFF2B2416), weight: FontWeight.w900);
      drawCenteredText(canvas, 'sen', r.center.translate(0, radius * 0.5), size: radius * 0.38, color: const Color(0xFF2B2416));
    }
  }
}
