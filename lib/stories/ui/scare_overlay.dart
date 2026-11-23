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

  @override
  State<ScareOverlay> createState() => _ScareOverlayState();
}

class _ScareOverlayState extends State<ScareOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: widget.loud ? ScareOverlay.loudLength : const Duration(milliseconds: 1200),
  );
  final Random _rng = Random();
  bool _done = false;

  bool get _whisper => widget.spec.kind == ScareKind.whisper;

  @override
  void initState() {
    super.initState();
    if (widget.loud) {
      Sound.play(_whisper ? Sfx.whisper : Sfx.scare, volume: 1.0);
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
        final appear = (v / 0.06).clamp(0.0, 1.0);
        final fade = v < 0.65 ? 1.0 : (1 - (v - 0.65) / 0.35).clamp(0.0, 1.0);
        final shake = v < 0.45 ? (1 - v / 0.45) * 14 : 0.0;
        final flash = _whisper ? 0.0 : (1 - v / 0.12).clamp(0.0, 1.0);
        return IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: Colors.black.withValues(alpha: (_whisper ? 0.9 : 0.75) * fade)),
              Transform.translate(
                offset: Offset((_rng.nextDouble() - 0.5) * shake, (_rng.nextDouble() - 0.5) * shake),
                child: Opacity(
                  opacity: appear * fade,
                  child: CustomPaint(painter: _ScarePainter(widget.spec.kind, v)),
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
  _ScarePainter(this.kind, this.t);
  final ScareKind kind;
  final double t;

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

  @override
  bool shouldRepaint(_ScarePainter old) => old.t != t || old.kind != kind;
}
