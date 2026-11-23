import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'switches_logic.dart';

/// A fuse board: flip the levers until every circuit lamp glows.
class SwitchesGame extends StoryPuzzleGame {
  SwitchesGame(this.config) : board = SwitchBoard(config);

  final SwitchesConfig config;
  final SwitchBoard board;

  int get n => config.switchLabels.length;
  Rect leverRect(int i) {
    final w = min(62.0, 330 / n);
    return Rect.fromCenter(center: Offset((i - (n - 1) / 2) * (w + 8), 160), width: w, height: 130);
  }

  @override
  void tapAt(Offset p) {
    for (var i = 0; i < n; i++) {
      if (leverRect(i).inflate(4).contains(p)) {
        board.toggle(i);
        Sound.play(Sfx.click, volume: 0.6);
        if (board.allOn) {
          Sound.play(Sfx.fuse);
          solved.value = true;
        }
        return;
      }
    }
  }

  @override
  void paint(Canvas canvas) {
    // The metal box.
    final box = RRect.fromRectAndRadius(const Rect.fromLTRB(-190, -285, 190, 285), const Radius.circular(14));
    canvas.drawRRect(box, Paint()..color = const Color(0xFF3A3F44));
    canvas.drawRRect(box.deflate(10), Paint()..color = const Color(0xFF23272B));
    for (final c in const [Offset(-176, -271), Offset(176, -271), Offset(-176, 271), Offset(176, 271)]) {
      canvas.drawCircle(c, 4, Paint()..color = const Color(0xFF6B7178));
    }
    drawTextIn(canvas, 'MAIN FUSE BOARD · VILLA', const Rect.fromLTWH(-170, -265, 340, 20), size: 12, color: const Color(0xFF9AA3AB), weight: FontWeight.w800);

    // Circuit labels with their lamps.
    final lit = board.circuitsOn;
    for (var r = 0; r < config.rules.length; r++) {
      final y = -225.0 + r * 46;
      final on = lit[r];
      final lamp = Offset(-150, y + 10);
      if (on) canvas.drawCircle(lamp, 16, Paint()..color = const Color(0x55FFD27F)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      canvas.drawCircle(lamp, 9, Paint()..color = on ? const Color(0xFFFFD27F) : const Color(0xFF4A3B2C));
      drawTextIn(canvas, config.rules[r].describe(config.switchLabels), Rect.fromLTWH(-130, y, 300, 40), size: 14, align: TextAlign.left, color: on ? pBone : const Color(0xFFB0A89A));
    }

    // Levers.
    for (var i = 0; i < n; i++) {
      final r = leverRect(i);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = const Color(0xFF15181B));
      final up = board.on[i];
      final knob = Rect.fromCenter(center: Offset(r.center.dx, r.center.dy + (up ? -30 : 30)), width: r.width * 0.7, height: 46);
      canvas.drawRect(Rect.fromCenter(center: r.center, width: 6, height: 90), Paint()..color = const Color(0xFF555B61));
      canvas.drawRRect(RRect.fromRectAndRadius(knob, const Radius.circular(6)), Paint()..color = up ? const Color(0xFFB71C1C) : const Color(0xFF6B1010));
      drawTextIn(canvas, config.switchLabels[i], Rect.fromLTWH(r.left - 10, r.bottom + 6, r.width + 20, 20), size: 14, weight: FontWeight.w900);
      drawTextIn(canvas, up ? 'UP' : 'DOWN', Rect.fromLTWH(r.left - 10, r.top - 22, r.width + 20, 18), size: 11, color: const Color(0xFF9AA3AB));
    }
  }
}
