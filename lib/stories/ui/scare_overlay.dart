import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/sound.dart';
import '../engine/case_data.dart';
import 'story_theme.dart';

/// Shows [spec] on top of the current screen and waits until it's over.
Future<void> showScare(BuildContext context, ScareSpec spec, {required bool loud}) {
  return Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (ctx, _, _) => ScareOverlay(spec: spec, loud: loud, onDone: () => Navigator.of(ctx).maybePop()),
  ));
}

/// A jump scare: a face, figure or falling pontianak snaps in with a sting,
/// a flash, a shake and a vibration, then fades. The quiet version (scares
/// switched off) just fades in its text and waits for a tap.
class ScareOverlay extends StatefulWidget {
  const ScareOverlay({super.key, required this.spec, required this.loud, required this.onDone});

  final ScareSpec spec;
  final bool loud;
  final VoidCallback onDone;

  static const Duration loudLength = Duration(milliseconds: 1300);

  /// The train shocks build slowly, so they last a little longer.
  static const Duration slowLength = Duration(milliseconds: 1900);

  /// The note stays long enough to read.
  static const Duration noteLength = Duration(milliseconds: 3500);

  @override
  State<ScareOverlay> createState() => _ScareOverlayState();
}

class _ScareOverlayState extends State<ScareOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: widget.loud ? (widget.spec.kind == ScareKind.note ? ScareOverlay.noteLength : _slow ? ScareOverlay.slowLength : ScareOverlay.loudLength) : const Duration(milliseconds: 1200),
  );
  final Random _rng = Random();
  bool _done = false;
  TextPainter? _tp;
  double _tpWidth = -1;

  /// The note's words, laid out once per width rather than every frame.
  TextPainter _captionPainter(String text, double width) {
    if (_tp == null || _tpWidth != width) {
      _tp = TextPainter(
        text: TextSpan(text: text, style: const TextStyle(color: Color(0xFF2A1A14), fontSize: 20, fontStyle: FontStyle.italic, height: 1.35)),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: width);
      _tpWidth = width;
    }
    return _tp!;
  }

  /// The train shocks: no shake, no white flash, a slow build.
  bool get _slow => const {ScareKind.lightsOut, ScareKind.note, ScareKind.footsteps}.contains(widget.spec.kind);

  /// Quieter shocks: no white flash, a darker screen.
  bool get _whisper => const {ScareKind.whisper, ScareKind.phoneBuzz, ScareKind.deleting}.contains(widget.spec.kind);

  @override
  void initState() {
    super.initState();
    if (widget.loud) {
      Sound.play(switch (widget.spec.kind) {
        ScareKind.whisper => Sfx.whisper,
        ScareKind.phoneBuzz => Sfx.phoneBuzz,
        ScareKind.deleting => Sfx.deleting,
        ScareKind.lightsOut => Sfx.powerDown,
        ScareKind.note => Sfx.paperSlide,
        ScareKind.footsteps => Sfx.footsteps,
        _ => Sfx.scare,
      }, volume: 1.0);
      HapticFeedback.heavyImpact().catchError((Object _) {});
      _t.forward().whenComplete(_finish);
    } else {
      Sound.play(Sfx.heartbeat, volume: 0.5);
      _t.forward();
    }
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.loud) return _quiet();
    return AnimatedBuilder(
      animation: _t,
      builder: (_, _) {
        final v = _t.value;
        // Snap in, hold, then fade out over the last third.
        final appear = _slow ? 1.0 : (v / 0.06).clamp(0.0, 1.0);
        final hold = widget.spec.kind == ScareKind.note ? 0.85 : 0.65;
        final fade = v < hold ? 1.0 : (1 - (v - hold) / (1 - hold)).clamp(0.0, 1.0);
        final shake = v < 0.45 && !_slow ? (1 - v / 0.45) * 14 : 0.0;
        final flash = _whisper || _slow ? 0.0 : (1 - v / 0.12).clamp(0.0, 1.0);
        return IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: Colors.black.withValues(alpha: (_slow ? 0.96 : _whisper ? 0.9 : 0.75) * fade)),
              Transform.translate(
                offset: Offset((_rng.nextDouble() - 0.5) * shake, (_rng.nextDouble() - 0.5) * shake),
                child: Opacity(
                  opacity: appear * fade,
                  child: CustomPaint(painter: _ScarePainter(widget.spec.kind, v, widget.spec.caption, _captionPainter)),
                ),
              ),
              if (_whisper)
                Center(
                  child: Opacity(
                    opacity: fade * (v < 0.2 ? v / 0.2 : 1),
                    child: const Text('…kau…', style: TextStyle(color: Color(0xAAEDE4D3), fontSize: 30, fontStyle: FontStyle.italic, letterSpacing: 6)),
                  ),
                ),
              Container(color: Colors.white.withValues(alpha: flash * 0.85)),
            ],
          ),
        );
      },
    );
  }

  Widget _quiet() => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _finish,
    child: AnimatedBuilder(
      animation: _t,
      builder: (_, _) => Container(
        color: Colors.black.withValues(alpha: 0.8 * _t.value),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(32),
        child: Opacity(
          opacity: _t.value,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.spec.quietText, textAlign: TextAlign.center, style: const TextStyle(color: StoryColors.bone, fontSize: 20, fontStyle: FontStyle.italic, height: 1.4)),
              const SizedBox(height: 18),
              const Text('tap to continue', style: TextStyle(color: Colors.white38, fontSize: 13)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The thing that jumps out, drawn in code.
class _ScarePainter extends CustomPainter {
  _ScarePainter(this.kind, this.t, [this.caption, this.layoutCaption]);
  final TextPainter Function(String, double)? layoutCaption;
  final ScareKind kind;
  final double t;
  final String? caption;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = min(size.width, size.height);
    switch (kind) {
      case ScareKind.face:
        _face(canvas, c, s * 0.9);
      case ScareKind.figure:
        _figure(canvas, c.translate(0, s * 0.05), s);
      case ScareKind.drop:
        // Falls from above and stops close to you.
        final fall = Curves.easeOutBack.transform((t / 0.12).clamp(0.0, 1.0));
        _figure(canvas, Offset(c.dx, -s * 0.4 + (c.dy + s * 0.4) * fall), s * 1.15, upsideDown: true);
      case ScareKind.phoneBuzz:
        _phone(canvas, c, s);
      case ScareKind.deleting:
        _deleting(canvas, c, s);
      case ScareKind.cctvFigure:
        _cctv(canvas, c, s, size);
      case ScareKind.lightsOut:
        _lightsOut(canvas, size);
      case ScareKind.note:
        _note(canvas, size, s);
      case ScareKind.footsteps:
        _footsteps(canvas, size, s);
      case ScareKind.whisper:
        // A pale hand at the edge of the screen.
        final hand = Paint()..color = const Color(0xFFD9D2C5);
        final at = Offset(size.width * 0.12, c.dy + s * 0.1);
        for (var i = 0; i < 4; i++) {
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(at.dx - 20 + i * 14, at.dy - 70 - (i == 1 || i == 2 ? 14 : 0), 10, 70), const Radius.circular(5)), hand);
        }
        canvas.drawOval(Rect.fromCenter(center: at.translate(4, 10), width: 70, height: 50), hand);
    }
  }

  void _face(Canvas canvas, Offset c, double s) {
    final hair = Paint()..color = const Color(0xFF050404);
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, -s * 0.05), width: s * 0.75, height: s * 0.95), hair);
    canvas.drawOval(Rect.fromCenter(center: c, width: s * 0.5, height: s * 0.66), Paint()..color = const Color(0xFFE3DDD2));
    final hole = Paint()..color = const Color(0xFF000000);
    canvas.drawOval(Rect.fromCenter(center: c.translate(-s * 0.1, -s * 0.06), width: s * 0.11, height: s * 0.14), hole);
    canvas.drawOval(Rect.fromCenter(center: c.translate(s * 0.1, -s * 0.06), width: s * 0.11, height: s * 0.14), hole);
    canvas.drawCircle(c.translate(-s * 0.1, -s * 0.05), s * 0.012, Paint()..color = const Color(0xFFB71C1C));
    canvas.drawCircle(c.translate(s * 0.1, -s * 0.05), s * 0.012, Paint()..color = const Color(0xFFB71C1C));
    canvas.drawOval(Rect.fromCenter(center: c.translate(0, s * 0.17), width: s * 0.14, height: s * 0.2), hole);
    // Hair falling over the face.
    final strand = Paint()
      ..color = const Color(0xFF050404)
      ..strokeWidth = s * 0.012;
    for (var i = 0; i < 9; i++) {
      final x = c.dx - s * 0.22 + i * s * 0.055;
      canvas.drawLine(Offset(x, c.dy - s * 0.32), Offset(x + sin(i * 1.7) * s * 0.04, c.dy + s * 0.45), strand);
    }
  }

  void _figure(Canvas canvas, Offset c, double s, {bool upsideDown = false}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    if (upsideDown) canvas.scale(1, -1);
    final dress = Path()
      ..moveTo(-s * 0.12, -s * 0.12)
      ..lineTo(-s * 0.3, s * 0.6)
      ..lineTo(s * 0.3, s * 0.6)
      ..lineTo(s * 0.12, -s * 0.12)
      ..close();
    canvas.drawPath(dress, Paint()..color = const Color(0xFFEDEAE3));
    canvas.drawOval(Rect.fromCenter(center: Offset(0, -s * 0.22), width: s * 0.2, height: s * 0.26), Paint()..color = const Color(0xFFD9D2C5));
    final hair = Path()
      ..moveTo(-s * 0.11, -s * 0.34)
      ..quadraticBezierTo(0, -s * 0.42, s * 0.11, -s * 0.34)
      ..lineTo(s * 0.16, s * 0.25)
      ..lineTo(s * 0.05, s * 0.1)
      ..lineTo(0, -s * 0.12)
      ..lineTo(-s * 0.05, s * 0.1)
      ..lineTo(-s * 0.16, s * 0.25)
      ..close();
    canvas.drawPath(hair, Paint()..color = const Color(0xFF050404));
    canvas.drawCircle(Offset(-s * 0.035, -s * 0.22), s * 0.012, Paint()..color = const Color(0xFFB71C1C));
    canvas.drawCircle(Offset(s * 0.035, -s * 0.22), s * 0.012, Paint()..color = const Color(0xFFB71C1C));
    canvas.restore();
  }

  /// A phone shaking with a message on it.
  void _phone(Canvas canvas, Offset c, double s) {
    final shake = sin(t * 90) * (1 - t) * s * 0.03;
    canvas.save();
    canvas.translate(c.dx + shake, c.dy);
    canvas.rotate(sin(t * 70) * 0.04 * (1 - t));
    final body = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s * 0.42, height: s * 0.8), Radius.circular(s * 0.05));
    canvas.drawRRect(body, Paint()..color = const Color(0xFF111114));
    canvas.drawRRect(body.deflate(s * 0.015), Paint()..color = const Color(0xFF1B2333));
    final bubble = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -s * 0.12), width: s * 0.34, height: s * 0.14), Radius.circular(s * 0.03));
    canvas.drawRRect(bubble, Paint()..color = const Color(0xFF2A2C36));
    final bar = Paint()..color = const Color(0xFFEDEDF2);
    canvas.drawRect(Rect.fromLTWH(-s * 0.14, -s * 0.15, s * 0.22, s * 0.02), bar);
    canvas.drawRect(Rect.fromLTWH(-s * 0.14, -s * 0.11, s * 0.16, s * 0.02), bar);
    canvas.drawCircle(Offset(s * 0.13, -s * 0.33), s * 0.025, Paint()..color = const Color(0xFFE5484D));
    canvas.restore();
  }

  /// "Deleting backup…" with files vanishing.
  void _deleting(Canvas canvas, Offset c, double s) {
    final progress = (0.37 + t * 0.4).clamp(0.0, 1.0);
    final w = s * 0.7;
    final bar = Rect.fromCenter(center: c.translate(0, s * 0.1), width: w, height: s * 0.04);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(6)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * progress, bar.height), const Radius.circular(6)), Paint()..color = const Color(0xFFE5484D));
    for (var i = 0; i < 6; i++) {
      final gone = i / 6 < progress;
      final r = Rect.fromCenter(center: c.translate((i - 2.5) * s * 0.11, -s * 0.06), width: s * 0.07, height: s * 0.09);
      canvas.drawRect(r, Paint()..color = gone ? const Color(0x22FFFFFF) : const Color(0xFFEDEDF2));
    }
  }

  /// A grainy CCTV frame: timestamp, scanlines and a hooded figure.
  void _cctv(Canvas canvas, Offset c, double s, Size size) {
    final frame = Rect.fromCenter(center: c, width: min(size.width * 0.9, s), height: min(size.width * 0.9, s) * 0.7);
    canvas.drawRect(frame, Paint()..color = const Color(0xFF1E2A22));
    final line = Paint()..color = const Color(0x22FFFFFF);
    for (var y = frame.top; y < frame.bottom; y += 4) {
      canvas.drawLine(Offset(frame.left, y), Offset(frame.right, y), line);
    }
    final fig = c.translate(frame.width * 0.15 - t * frame.width * 0.2, frame.height * 0.08);
    final dark = Paint()..color = const Color(0xFF050605);
    canvas.drawOval(Rect.fromCenter(center: fig.translate(0, -frame.height * 0.22), width: frame.width * 0.09, height: frame.height * 0.16), dark);
    canvas.drawPath(
      Path()
        ..moveTo(fig.dx - frame.width * 0.07, fig.dy + frame.height * 0.3)
        ..lineTo(fig.dx - frame.width * 0.05, fig.dy - frame.height * 0.14)
        ..lineTo(fig.dx + frame.width * 0.05, fig.dy - frame.height * 0.14)
        ..lineTo(fig.dx + frame.width * 0.07, fig.dy + frame.height * 0.3)
        ..close(),
      dark,
    );
    canvas.drawRect(Rect.fromLTWH(frame.left + 10, frame.top + 10, frame.width * 0.32, frame.height * 0.06), Paint()..color = const Color(0x66000000));
    canvas.drawCircle(Offset(frame.right - 18, frame.top + 16), 5, Paint()..color = const Color(0xFFE5484D));
  }

  /// Black, then a faint figure in a doorway, then the lights come back.
  void _lightsOut(Canvas canvas, Size size) {
    // The figure fades in from the dark, holds, and is gone when the light returns.
    final seen = ((t - 0.2) / 0.2).clamp(0.0, 1.0) * (t > 0.7 ? (1 - (t - 0.7) / 0.1).clamp(0.0, 1.0) : 1.0);
    final door = Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.5), width: size.width * 0.42, height: size.height * 0.5);
    canvas.drawRect(door, Paint()..color = Color.fromRGBO(30, 34, 44, 0.5 * seen));
    final body = Paint()..color = Color.fromRGBO(4, 4, 6, 0.95 * seen);
    final base = door.bottomCenter;
    final w = door.width;
    canvas.drawPath(
      Path()
        ..moveTo(base.dx - w * 0.2, base.dy)
        ..lineTo(base.dx - w * 0.15, base.dy - door.height * 0.62)
        ..lineTo(base.dx + w * 0.15, base.dy - door.height * 0.62)
        ..lineTo(base.dx + w * 0.2, base.dy)
        ..close(),
      body,
    );
    canvas.drawOval(Rect.fromCenter(center: base.translate(0, -door.height * 0.72), width: w * 0.2, height: door.height * 0.15), body);
    // The lights flicker back: a pale wash that stutters.
    if (t > 0.78) {
      final flick = ((t * 40).floor().isEven ? 0.35 : 0.12) * (1 - (t - 0.78) / 0.22).clamp(0.0, 1.0);
      canvas.drawRect(Offset.zero & size, Paint()..color = Color.fromRGBO(255, 244, 214, flick));
    }
  }

  /// A folded note slides in under a door, then unfolds and shows its words.
  void _note(Canvas canvas, Size size, double s) {
    final floor = size.height * 0.72;
    canvas.drawRect(Rect.fromLTWH(0, floor, size.width, size.height - floor), Paint()..color = const Color(0xFF14110D));
    canvas.drawRect(Rect.fromLTWH(size.width * 0.12, floor - s * 0.04, size.width * 0.76, s * 0.04), Paint()..color = const Color(0xFF3A2E22));
    final slide = Curves.easeOut.transform((t / 0.15).clamp(0.0, 1.0));
    final open = Curves.easeInOut.transform(((t - 0.15) / 0.15).clamp(0.0, 1.0));
    final paper = Paint()..color = const Color(0xFFE9E1CC);
    if (open < 1) {
      // The folded square, sliding out from under the door.
      final fold = Rect.fromCenter(center: Offset(size.width / 2, floor + s * 0.03 + slide * s * 0.1 - open * s * 0.1), width: s * 0.2, height: s * 0.14);
      canvas.drawRect(fold, paper);
      canvas.drawLine(fold.centerLeft, fold.centerRight, Paint()..color = const Color(0x33000000));
    }
    if (open > 0) {
      final h = s * 0.62 * open;
      final sheet = Rect.fromCenter(center: Offset(size.width / 2, floor - s * 0.25 - h / 2 + s * 0.1), width: s * 0.66, height: max(1.0, h));
      canvas.drawRect(sheet, paper);
      if (open > 0.8 && caption != null && layoutCaption != null) {
        final tp = layoutCaption!(caption!, sheet.width - 28);
        tp.paint(canvas, Offset(sheet.center.dx - tp.width / 2, sheet.center.dy - tp.height / 2));
      }
    }
  }

  /// The inside of a cabin door: a shadow under the gap, the handle turning.
  void _footsteps(Canvas canvas, Size size, double s) {
    final door = Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.48), width: s * 0.62, height: size.height * 0.7);
    canvas.drawRect(door, Paint()..color = const Color(0xFF2B2119));
    canvas.drawRect(door.deflate(s * 0.05), Paint()..color = const Color(0xFF241C15));
    // The gap at the bottom, with light from the corridor and two feet in it.
    final gap = Rect.fromLTWH(door.left, door.bottom - s * 0.035, door.width, s * 0.035);
    canvas.drawRect(gap, Paint()..color = const Color(0xFFB9A57A));
    final shadow = Paint()..color = const Color(0xFF050404);
    final sway = sin(t * 14) * s * 0.01;
    canvas.drawRect(Rect.fromLTWH(door.center.dx - s * 0.12 + sway, gap.top, s * 0.08, gap.height), shadow);
    canvas.drawRect(Rect.fromLTWH(door.center.dx + s * 0.04 - sway, gap.top, s * 0.08, gap.height), shadow);
    // The handle, which turns slowly and then all the way down.
    final handleAt = Offset(door.right - s * 0.09, door.center.dy + s * 0.05);
    canvas.drawCircle(handleAt, s * 0.035, Paint()..color = const Color(0xFF8A7A55));
    canvas.save();
    canvas.translate(handleAt.dx, handleAt.dy);
    canvas.rotate(Curves.easeIn.transform(((t - 0.3) / 0.4).clamp(0.0, 1.0)) * 0.7);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-s * 0.15, -s * 0.012, s * 0.17, s * 0.024), Radius.circular(s * 0.012)), Paint()..color = const Color(0xFFB09C6A));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScarePainter old) => old.t != t || old.kind != kind || old.caption != caption;
}
