import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'cipher_logic.dart';

/// A brass code wheel. Turn it (tap either side, or drag) until the hidden
/// line reads as real words, then say so.
class CipherGame extends StoryPuzzleGame {
  CipherGame(this.config) : cipher = Cipher(config);

  final CipherConfig config;
  final Cipher cipher;
  double _shake = 0;
  String? _note;
  double? _dragX;

  static const Offset dialCenter = Offset(0, 95);
  static const double dialR = 112;
  static const Rect confirm = Rect.fromLTWH(-110, 236, 220, 46);

  void _turn(int by) {
    cipher.turn(by);
    _note = null;
    Sound.play(Sfx.click, volume: 0.45);
  }

  @override
  void tapAt(Offset p) {
    if (confirm.contains(p)) {
      if (cipher.solved) {
        Sound.play(Sfx.paper);
        solved.value = true;
      } else {
        _shake = 0.35;
        _note = 'Still nonsense. Keep turning.';
        Sound.play(Sfx.error, volume: 0.5);
      }
      return;
    }
    if ((p - dialCenter).distance < dialR + 20) _turn(p.dx < dialCenter.dx ? -1 : 1);
  }

  @override
  void dragStart(Offset p) => _dragX = (p - dialCenter).distance < dialR + 30 ? p.dx : null;

  @override
  void dragMove(Offset p) {
    final from = _dragX;
    if (from == null) return;
    final steps = ((p.dx - from) / 22).truncate();
    if (steps != 0) {
      _turn(steps);
      _dragX = from + steps * 22;
    }
  }

  @override
  void dragEnd() => _dragX = null;

  @override
  void update(double dt) {
    super.update(dt);
    if (_shake > 0) _shake = max(0, _shake - dt);
  }

  @override
  void paint(Canvas canvas) {
    drawTextIn(canvas, config.keyClue, const Rect.fromLTWH(-190, -292, 380, 60), size: 14, style: FontStyle.italic, color: const Color(0xFFD8CBB4));
    // The page: the secret line, then what the dial makes of it.
    final page = RRect.fromRectAndRadius(const Rect.fromLTRB(-195, -230, 195, -30), const Radius.circular(10));
    canvas.drawRRect(page, Paint()..color = const Color(0xFFE8DCC0));
    drawTextIn(canvas, cipher.secret, const Rect.fromLTWH(-180, -220, 360, 80), size: 15, color: const Color(0xFF6B5B45), weight: FontWeight.w700);
    canvas.drawLine(const Offset(-170, -130), const Offset(170, -130), Paint()..color = const Color(0x553B2C17));
    final dx = _shake > 0 ? sin(_shake * 70) * 6 : 0.0;
    drawTextIn(canvas, cipher.shown, Rect.fromLTWH(-180 + dx, -122, 360, 90), size: 17, color: const Color(0xFF2A1E0E), weight: FontWeight.w900);

    // The dial: outer ring fixed, inner ring turns.
    canvas.drawCircle(dialCenter, dialR + 14, Paint()..color = const Color(0xFF5A4424));
    canvas.drawCircle(dialCenter, dialR, Paint()..shader = Gradient.radial(dialCenter, dialR, const [Color(0xFFE2C383), Color(0xFF8C6A35)]));
    canvas.drawCircle(dialCenter, dialR * 0.62, Paint()..color = const Color(0xFF3B2C17));
    for (var i = 0; i < 26; i++) {
      final a = -pi / 2 + i * 2 * pi / 26;
      final outer = dialCenter + Offset(cos(a), sin(a)) * (dialR - 14);
      drawTextIn(canvas, String.fromCharCode(65 + i), Rect.fromCenter(center: outer, width: 20, height: 18), size: 12, color: const Color(0xFF2A1E0E), weight: FontWeight.w900);
      final ai = a - cipher.dial * 2 * pi / 26;
      final inner = dialCenter + Offset(cos(ai), sin(ai)) * (dialR * 0.62 - 14);
      drawTextIn(canvas, String.fromCharCode(97 + i), Rect.fromCenter(center: inner, width: 20, height: 18), size: 11, color: const Color(0xFFE2C383), weight: FontWeight.w700);
    }
    drawTextIn(canvas, '◀', Rect.fromCenter(center: dialCenter.translate(-dialR - 34, 0), width: 30, height: 24), size: 20, color: const Color(0x99EDE4D3));
    drawTextIn(canvas, '▶', Rect.fromCenter(center: dialCenter.translate(dialR + 34, 0), width: 30, height: 24), size: 20, color: const Color(0x99EDE4D3));
    drawTextIn(canvas, '${cipher.dial}', Rect.fromCenter(center: dialCenter, width: 60, height: 30), size: 22, color: pBone, weight: FontWeight.w900);
    if (_note != null) drawTextIn(canvas, _note!, const Rect.fromLTWH(-190, 214, 380, 20), size: 13, color: pEmber);
    drawButton(canvas, confirm, 'That reads right');
  }
}
