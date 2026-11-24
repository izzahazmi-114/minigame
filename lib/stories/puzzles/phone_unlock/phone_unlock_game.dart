import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'phone_unlock_logic.dart';

/// A cracked phone with a pattern lock. Drag through the dots (or tap them
/// and press Unlock). The smudge on the glass shows part of the way.
class PhoneUnlockGame extends StoryPuzzleGame {
  PhoneUnlockGame(this.config) : lock = PatternLock(config);

  final PhoneUnlockConfig config;
  final PatternLock lock;
  Offset? _finger;
  double _shake = 0;

  static const Rect unlockButton = Rect.fromLTWH(-70, 210, 140, 42);

  void _submit() {
    if (lock.path.isEmpty) return;
    if (lock.submit()) {
      Sound.play(Sfx.lock);
      solved.value = true;
    } else {
      Sound.play(Sfx.error, volume: 0.5);
      _shake = 0.35;
    }
  }

  void _touch(Offset p) {
    final d = PatternLock.dotAt(p);
    if (d != null && lock.add(d)) Sound.play(Sfx.click, volume: 0.4);
  }

  @override
  void tapAt(Offset p) {
    if (unlockButton.contains(p)) {
      _submit();
      return;
    }
    _touch(p);
  }

  @override
  void dragStart(Offset p) {
    lock.clear();
    _finger = p;
    _touch(p);
  }

  @override
  void dragMove(Offset p) {
    _finger = p;
    _touch(p);
  }

  @override
  void dragEnd() {
    _finger = null;
    _submit();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_shake > 0) _shake = max(0, _shake - dt);
  }

  @override
  void paint(Canvas canvas) {
    final dx = _shake > 0 ? sin(_shake * 70) * 8 : 0.0;
    canvas.save();
    canvas.translate(dx, 0);
    // The phone and its cracked screen.
    final body = RRect.fromRectAndRadius(const Rect.fromLTRB(-170, -280, 170, 280), const Radius.circular(36));
    canvas.drawRRect(body, Paint()..color = const Color(0xFF111114));
    final screen = RRect.fromRectAndRadius(const Rect.fromLTRB(-156, -266, 156, 266), const Radius.circular(28));
    canvas.drawRRect(screen, Paint()..color = const Color(0xFF1B2333));
    final crack = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(Path()..moveTo(90, -266)..lineTo(40, -150)..lineTo(70, -60)..lineTo(10, 40)..moveTo(40, -150)..lineTo(-60, -120)..moveTo(70, -60)..lineTo(150, -20), crack);
    drawTextIn(canvas, '12:03', const Rect.fromLTWH(-150, -240, 300, 50), size: 40, weight: FontWeight.w300);
    drawTextIn(canvas, 'Draw pattern to unlock', const Rect.fromLTWH(-150, -180, 300, 20), size: 13, color: const Color(0xAAEDE4D3));
    // The smudge: a greasy trail through some of the dots.
    final s = config.smudge;
    if (s.length > 1) {
      final smudge = Path()..moveTo(PatternLock.dotCenter(s.first).dx, PatternLock.dotCenter(s.first).dy);
      for (final d in s.skip(1)) {
        smudge.lineTo(PatternLock.dotCenter(d).dx, PatternLock.dotCenter(d).dy);
      }
      canvas.drawPath(smudge, Paint()
        ..color = const Color(0x22FFF3D6)
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
    // The path drawn so far.
    final path = lock.path;
    final line = Paint()
      ..color = pBone
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < path.length; i++) {
      canvas.drawLine(PatternLock.dotCenter(path[i - 1]), PatternLock.dotCenter(path[i]), line);
    }
    final f = _finger;
    if (f != null && path.isNotEmpty) canvas.drawLine(PatternLock.dotCenter(path.last), f, line..color = const Color(0x88EDE4D3));
    for (var i = 0; i < 9; i++) {
      final c = PatternLock.dotCenter(i);
      final on = path.contains(i);
      canvas.drawCircle(c, on ? 14 : 9, Paint()..color = on ? pBone : const Color(0x88EDE4D3));
    }
    canvas.restore();
    drawTextIn(canvas, 'Note on the case: "${config.tip}"', const Rect.fromLTWH(-190, 170, 380, 36), size: 13, style: FontStyle.italic, color: const Color(0xFFD8CBB4));
    drawButton(canvas, unlockButton, 'Unlock', enabled: path.isNotEmpty);
  }
}
