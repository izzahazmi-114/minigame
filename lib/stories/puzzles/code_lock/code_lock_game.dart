import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'code_lock_logic.dart';

/// Brass tumbler wheels: tap above a wheel to turn it up, below to turn it
/// down, then Try. With feedback, each try leaves clue pins.
class CodeLockGame extends StoryPuzzleGame {
  CodeLockGame(this.config) : lock = CodeLock(config);

  final CodeLockConfig config;
  final CodeLock lock;
  double _shake = 0;

  static const Rect tryButton = Rect.fromLTWH(-80, 70, 160, 46);

  Rect wheelRect(int i) {
    final w = min(70.0, 340 / config.length - 8);
    return Rect.fromCenter(center: Offset((i - (config.length - 1) / 2) * (w + 10), -40), width: w, height: 120);
  }

  @override
  void tapAt(Offset p) {
    for (var i = 0; i < config.length; i++) {
      final r = wheelRect(i).inflate(6);
      if (r.contains(p)) {
        lock.spin(i, p.dy < r.center.dy ? 1 : -1);
        Sound.play(Sfx.click, volume: 0.5);
        return;
      }
    }
    if (tryButton.contains(p)) {
      lock.submit();
      if (lock.open) {
        Sound.play(Sfx.lock);
        solved.value = true;
      } else {
        _shake = 0.35;
        Sound.play(Sfx.error, volume: 0.5);
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_shake > 0) _shake = max(0, _shake - dt);
  }

  String symbol(int v) => config.symbols <= 10 ? '$v' : String.fromCharCode(65 + v);

  @override
  void paint(Canvas canvas) {
    drawTextIn(canvas, config.clue, const Rect.fromLTWH(-190, -280, 380, 110), size: 15, style: FontStyle.italic, color: const Color(0xFFD8CBB4));
    final dx = _shake > 0 ? sin(_shake * 70) * 6 : 0.0;
    canvas.save();
    canvas.translate(dx, 0);
    final plate = Rect.fromLTRB(wheelRect(0).left - 18, -125, wheelRect(config.length - 1).right + 18, 45);
    canvas.drawRRect(RRect.fromRectAndRadius(plate, const Radius.circular(16)), Paint()..color = const Color(0xFF6E5530));
    canvas.drawRRect(RRect.fromRectAndRadius(plate.deflate(5), const Radius.circular(12)), Paint()..color = const Color(0xFF3B2C17));
    for (var i = 0; i < config.length; i++) {
      final r = wheelRect(i);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), Paint()
        ..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFF5A4424), Color(0xFFE2C383), Color(0xFF5A4424)], const [0.0, 0.5, 1.0]));
      final v = lock.digits[i];
      drawTextIn(canvas, symbol((v + 1) % config.symbols), Rect.fromLTWH(r.left, r.top + 4, r.width, 24), size: 16, color: const Color(0x663B2C17), weight: FontWeight.w900);
      drawTextIn(canvas, symbol(v), Rect.fromLTWH(r.left, r.center.dy - 20, r.width, 40), size: 32, color: const Color(0xFF2A1E0E), weight: FontWeight.w900);
      drawTextIn(canvas, symbol((v - 1) % config.symbols), Rect.fromLTWH(r.left, r.bottom - 28, r.width, 24), size: 16, color: const Color(0x663B2C17), weight: FontWeight.w900);
      drawTextIn(canvas, '▲', Rect.fromLTWH(r.left, r.top - 26, r.width, 20), size: 14, color: const Color(0x88EDE4D3));
      drawTextIn(canvas, '▼', Rect.fromLTWH(r.left, r.bottom + 4, r.width, 20), size: 14, color: const Color(0x88EDE4D3));
    }
    canvas.restore();
    drawButton(canvas, tryButton, 'Try');

    // Earlier tries with their pins, newest first.
    if (config.feedback) {
      final shown = lock.history.reversed.take(5).toList();
      for (var k = 0; k < shown.length; k++) {
        final (guess, score) = shown[k];
        final y = 140.0 + k * 30;
        drawTextIn(canvas, guess.map(symbol).join(' '), Rect.fromLTWH(-150, y, 140, 24), size: 17, weight: FontWeight.w800, align: TextAlign.right, color: const Color(0xFFD8CBB4));
        for (var j = 0; j < config.length; j++) {
          final c = Offset(20 + j * 18.0, y + 11);
          if (j < score.exact) {
            canvas.drawCircle(c, 6, Paint()..color = const Color(0xFF111111));
            canvas.drawCircle(c, 6, Paint()
              ..color = pBone
              ..style = PaintingStyle.stroke);
          } else if (j < score.exact + score.near) {
            canvas.drawCircle(c, 6, Paint()..color = pBone);
          } else {
            canvas.drawCircle(c, 3, Paint()..color = const Color(0x44FFFFFF));
          }
        }
      }
      if (shown.isEmpty) {
        drawTextIn(canvas, 'Dark pin: right number, right place.\nWhite pin: right number, wrong place.', const Rect.fromLTWH(-180, 150, 360, 60), size: 13, color: const Color(0x99EDE4D3));
      }
    }
  }
}
