import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'tarik_logic.dart';

/// Teh Tarik Master: hold to pour and pull, release to serve.
class TehTarikGame extends FlameGame with MiniGame<World> {
  TehTarikGame({Random? rng}) : tarik = TehTarik(rng: rng), _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const double glassBottom = 270;
  static const double glassHeight = 140;
  static const double glassTopWidth = 78;
  static const double glassBottomWidth = 60;
  static double get glassTop => glassBottom - glassHeight;

  final TehTarik tarik;
  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Looks of the current customer.
  int customerLook = 0;

  @override
  String get scoreKey => 'teh_tarik';

  @override
  Color backgroundColor() => const Color(0xFFEFF5EE);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(StallView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    tarik.newGame();
    customerLook = _rng.nextInt(1000);
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Served ${tarik.served} · Strikes ${tarik.strikes}/${TehTarik.maxStrikes}';
  }

  @override
  void onPress() {
    if (isGameOver.value || paused) return;
    tarik.press();
    sfx(Sfx.pour, volume: 0.6);
  }

  @override
  void onRelease() {
    if (isGameOver.value) return;
    final e = tarik.release();
    if (e != null) _handle(e);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    for (final e in tarik.step(min(dt, 1 / 30))) {
      _handle(e);
    }
  }

  void _handle(TarikEvent e) {
    final glass = Vector2(0, glassTop - 20);
    switch (e) {
      case Served(:final points, :final rating):
        addScore(points);
        final (label, color) = switch (rating) {
          Rating.perfect => ('Perfect tarik!', const Color(0xFF2E9E4F)),
          Rating.good => ('Sedap!', const Color(0xFF2E86DE)),
          Rating.flat => ('Too flat', const Color(0xFFE08A1E)),
          Rating.frothy => ('Too frothy', const Color(0xFFE08A1E)),
        };
        world.add(FloatingText(label, at: glass - Vector2(0, 30), color: color, fontSize: 26, rise: 60, life: 1.2));
        world.add(FloatingText('+$points', at: Vector2(0, -150), color: const Color(0xFFC9A227), fontSize: 24));
        if (rating == Rating.perfect) {
          world.add(Burst(at: glass, color: const Color(0xFFFFF3D6), count: 18, speed: 160));
          buzz(heavy: true);
          sfx(Sfx.cheer);
        } else {
          buzz();
          sfx(rating == Rating.good ? Sfx.ding : Sfx.tap);
        }
      case Overflowed():
        world.add(FloatingText('Overflow!', at: glass, color: const Color(0xFFE5404F), fontSize: 28, rise: 60, life: 1.2));
        world.add(Burst(at: glass, color: const Color(0xFFB5763C), count: 20, speed: 180));
        shake(8);
        buzz(heavy: true);
        sfx(Sfx.splash);
      case WalkedOut():
        world.add(FloatingText('Customer left!', at: Vector2(0, -170), color: const Color(0xFFE5404F), fontSize: 24, rise: 50, life: 1.2));
        shake(6);
        buzz(heavy: true);
        sfx(Sfx.error);
    }
    customerLook = _rng.nextInt(1000);
    _updateStatus();
    if (tarik.over) endGame();
  }
}

/// Draws the mamak stall, the customer, the mug, the stream and the glass.
class StallView extends Component with HasGameReference<TehTarikGame> {
  static const Color _teaColor = Color(0xFFB5763C);
  static const Color _foamColor = Color(0xFFF6E7C8);
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final t = g.tarik;
    final view = g.camera.visibleWorldRect;

    _drawStall(canvas, view);
    _drawCustomer(canvas, t, g.customerLook);
    _drawGlass(canvas, t);
    _drawMugAndStream(canvas, t);
    _drawHeightMeter(canvas, t);
  }

  void _drawStall(Canvas canvas, Rect view) {
    // Tiled wall.
    const s = 42.0;
    final tile = Paint()..color = const Color(0xFFFFFFFF);
    final grout = Paint()..color = const Color(0xFFD5E3D3);
    canvas.drawRect(view, grout);
    for (var y = (view.top / s).floor() * s; y < 150; y += s) {
      for (var x = (view.left / s).floor() * s; x < view.right; x += s) {
        final green = ((x / s).round() + (y / s).round()) % 5 == 0;
        tile.color = green ? const Color(0xFFBFE3C6) : const Color(0xFFFFFFFF);
        canvas.drawRect(Rect.fromLTWH(x + 1.5, y + 1.5, s - 3, s - 3), tile);
      }
    }
    // A small stall sign on the wall.
    final sign = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(-110, 80), width: 150, height: 34), const Radius.circular(8));
    canvas.drawRRect(sign, Paint()..color = const Color(0xFFC0392B));
    canvas.drawRRect(sign.deflate(3), Paint()
      ..color = const Color(0xFFFFD447)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    _text(canvas, 'TEH TARIK', const Offset(-110, 80), 17, const Color(0xFFFFFFFF), spacing: 3);
    // Counter.
    final counter = Rect.fromLTRB(view.left, 150, view.right, view.bottom);
    canvas.drawRect(counter, Paint()..color = const Color(0xFF8A5A2B));
    canvas.drawRect(Rect.fromLTRB(view.left, 150, view.right, 168), Paint()..color = const Color(0xFFB07A44));
    final grain = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 2;
    for (var y = 190.0; y < view.bottom; y += 26) {
      canvas.drawLine(Offset(view.left, y), Offset(view.right, y + sin(y) * 4), grain);
    }
  }

  void _drawCustomer(Canvas canvas, TehTarik t, int look) {
    final rng = Random(look);
    const c = Offset(-100, -175);
    const skins = [Color(0xFFE8B98F), Color(0xFFC68B59), Color(0xFF8D5524), Color(0xFFF1C9A5)];
    final skin = Paint()..color = skins[rng.nextInt(skins.length)];
    final shirt = Paint()..color = HSVColor.fromAHSV(1, rng.nextDouble() * 360, 0.5, 0.8).toColor();
    final patience = (t.order.patienceLeft / t.order.patience).clamp(0.0, 1.0);

    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(0, 70), width: 90, height: 70), const Radius.circular(30)), shirt);
    canvas.drawCircle(c, 38, skin);
    switch (rng.nextInt(3)) {
      case 0: // Songkok.
        canvas.drawRect(Rect.fromCenter(center: c.translate(0, -36), width: 54, height: 22), Paint()..color = const Color(0xFF1C1C1C));
      case 1: // Tudung.
        final scarf = Paint()..color = HSVColor.fromAHSV(1, rng.nextDouble() * 360, 0.45, 0.85).toColor();
        canvas.drawArc(Rect.fromCircle(center: c, radius: 44), pi * 0.95, pi * 1.1, true, scarf);
        canvas.drawPath(Path()
          ..moveTo(c.dx - 44, c.dy)
          ..quadraticBezierTo(c.dx, c.dy + 70, c.dx + 44, c.dy)
          ..lineTo(c.dx + 30, c.dy + 30)
          ..quadraticBezierTo(c.dx, c.dy + 54, c.dx - 30, c.dy + 30)
          ..close(), scarf);
        canvas.drawCircle(c.translate(0, 4), 30, skin);
      default: // Short hair.
        canvas.drawArc(Rect.fromCircle(center: c.translate(0, -4), radius: 38), pi, pi, true, Paint()..color = const Color(0xFF2B1D14));
    }
    // Face gets grumpier as patience runs out.
    final eye = Paint()..color = const Color(0xFF2B1D14);
    canvas.drawCircle(c.translate(-12, 2), 3.5, eye);
    canvas.drawCircle(c.translate(12, 2), 3.5, eye);
    final smile = (patience - 0.4) * 14;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - 12, c.dy + 18)
        ..quadraticBezierTo(c.dx, c.dy + 18 + smile, c.dx + 12, c.dy + 18),
      Paint()
        ..color = eye.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Speech bubble with the foam they want.
    const b = Offset(45, -235);
    final bubble = RRect.fromRectAndRadius(Rect.fromCenter(center: b, width: 130, height: 104), const Radius.circular(18));
    canvas.drawRRect(bubble.shift(const Offset(0, 3)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(bubble, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(Path()
      ..moveTo(b.dx - 52, b.dy + 24)
      ..lineTo(b.dx - 92, b.dy + 52)
      ..lineTo(b.dx - 40, b.dy + 44)
      ..close(), Paint()..color = const Color(0xFFFFFFFF));
    _text(canvas, 'Foam', b.translate(0, -36), 13, const Color(0xFF7A7A86));
    // A little glass showing the foam band.
    final mini = Rect.fromCenter(center: b.translate(0, 8), width: 34, height: 48);
    canvas.drawRect(mini, Paint()..color = _teaColor);
    final o = t.order;
    final mid = (o.foamLow + o.foamHigh) / 2;
    canvas.drawRect(Rect.fromLTWH(mini.left, mini.top, mini.width, mini.height * mid), Paint()..color = _foamColor);
    canvas.drawRect(mini, Paint()
      ..color = const Color(0xFF9AA5AE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    _text(canvas, '${(o.foamLow * 100).round()}–${(o.foamHigh * 100).round()}%', b.translate(0, 42), 12, const Color(0xFF3A3A44));

    // Patience bar.
    final bar = Rect.fromLTWH(c.dx - 50, c.dy - 66, 100, 9);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * patience, bar.height), const Radius.circular(5)),
      Paint()..color = Color.lerp(const Color(0xFFE5404F), const Color(0xFF3FBF6A), patience)!,
    );
  }

  Path _glassPath() {
    const top = 0.0;
    final topY = TehTarikGame.glassTop;
    return Path()
      ..moveTo(top - TehTarikGame.glassTopWidth / 2, topY)
      ..lineTo(-TehTarikGame.glassBottomWidth / 2, TehTarikGame.glassBottom)
      ..lineTo(TehTarikGame.glassBottomWidth / 2, TehTarikGame.glassBottom)
      ..lineTo(TehTarikGame.glassTopWidth / 2, topY)
      ..close();
  }

  void _drawGlass(Canvas canvas, TehTarik t) {
    const h = TehTarikGame.glassHeight;
    final bottom = TehTarikGame.glassBottom;
    final glass = _glassPath();
    canvas.drawPath(glass, Paint()..color = const Color(0x55FFFFFF));
    canvas.save();
    canvas.clipPath(glass);
    final teaTop = bottom - h * t.tea;
    final foamTop = teaTop - h * t.foam;
    canvas.drawRect(Rect.fromLTRB(-60, teaTop, 60, bottom), Paint()..color = _teaColor);
    // Foam with a bubbly top edge.
    final foamPath = Path()..moveTo(-60, teaTop);
    for (var x = -60.0; x <= 60; x += 6) {
      foamPath.lineTo(x, foamTop + sin(x / 5 + _time * 4) * 1.5);
    }
    foamPath
      ..lineTo(60, teaTop)
      ..close();
    if (t.foam > 0) canvas.drawPath(foamPath, Paint()..color = _foamColor);

    // Target band: where the tea/foam line should sit once the glass is full.
    final o = t.order;
    final bandTop = bottom - h * (1 - o.foamLow);
    final bandBottom = bottom - h * (1 - o.foamHigh);
    canvas.drawRect(Rect.fromLTRB(-60, bandTop, 60, bandBottom), Paint()..color = const Color(0x333FBF6A));
    canvas.restore();

    final tick = Paint()
      ..color = const Color(0xFF2E9E4F)
      ..strokeWidth = 3;
    for (final y in [bandTop, bandBottom]) {
      canvas.drawLine(Offset(TehTarikGame.glassTopWidth / 2 + 4, y), Offset(TehTarikGame.glassTopWidth / 2 + 16, y), tick);
    }
    // Serve line at 90%.
    final serveY = bottom - h * TehTarik.serveLevel;
    final dash = Paint()
      ..color = const Color(0xAA3A3A44)
      ..strokeWidth = 2;
    for (var x = -TehTarikGame.glassTopWidth / 2 - 18; x < -TehTarikGame.glassTopWidth / 2 - 2; x += 6) {
      canvas.drawLine(Offset(x, serveY), Offset(x + 3, serveY), dash);
    }
    _text(canvas, 'FULL', Offset(-TehTarikGame.glassTopWidth / 2 - 30, serveY - 12), 10, const Color(0xFF3A3A44));
    canvas.drawPath(glass, Paint()
      ..color = const Color(0xFF9AA5AE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    canvas.drawLine(Offset(-TehTarikGame.glassTopWidth / 2 + 10, TehTarikGame.glassTop + 10),
        Offset(-TehTarikGame.glassBottomWidth / 2 + 8, bottom - 12), Paint()
          ..color = const Color(0x88FFFFFF)
          ..strokeWidth = 4);
  }

  void _drawMugAndStream(Canvas canvas, TehTarik t) {
    final mugY = TehTarikGame.glassTop - 70 - t.height * 210;
    final mugX = 26.0;
    final tilt = t.pouring ? -0.9 : -0.2;

    // The stream: from the spout down to the glass mouth, pushed by sway.
    if (t.pouring) {
      final spout = Offset(mugX - 24, mugY + 6);
      final land = Offset(t.sway, TehTarikGame.glassTop + (t.spilling ? 160 : 6));
      final mid = Offset((spout.dx + land.dx) / 2 + t.sway * 0.4, (spout.dy + land.dy) / 2);
      final stream = Path()
        ..moveTo(spout.dx, spout.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, land.dx, land.dy);
      canvas.drawPath(stream, Paint()
        ..color = const Color(0xDDB5763C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7 - t.height * 3
        ..strokeCap = StrokeCap.round);
      canvas.drawPath(stream, Paint()
        ..color = const Color(0x66FFF3D6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      if (t.spilling) {
        canvas.drawOval(Rect.fromCenter(center: Offset(land.dx, 168), width: 50, height: 10), Paint()..color = const Color(0x88B5763C));
      }
    }

    // Arm and steel mug.
    canvas.drawLine(Offset(mugX + 170, mugY + 30), Offset(mugX + 22, mugY - 4), Paint()
      ..color = const Color(0xFFC68B59)
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round);
    canvas.save();
    canvas.translate(mugX, mugY);
    canvas.rotate(tilt);
    final mug = RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -26, 44, 52), const Radius.circular(6));
    canvas.drawRRect(
      mug,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF8E9BA6), Color(0xFFE3E9EE), Color(0xFF8E9BA6)],
        ).createShader(mug.outerRect),
    );
    canvas.drawArc(const Rect.fromLTWH(14, -14, 22, 26), -pi / 2, pi, false, Paint()
      ..color = const Color(0xFF8E9BA6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5);
    canvas.restore();
  }

  void _drawHeightMeter(Canvas canvas, TehTarik t) {
    // A vertical "pull" meter: green is safe, red makes the stream sway.
    final rect = Rect.fromLTWH(172, -40, 14, 200);
    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(3), const Radius.circular(8)), Paint()..color = const Color(0x55000000));
    final safe = 0.45;
    canvas.drawRect(Rect.fromLTRB(rect.left, rect.bottom - rect.height * safe, rect.right, rect.bottom), Paint()..color = const Color(0x553FBF6A));
    canvas.drawRect(Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom - rect.height * safe), Paint()..color = const Color(0x55E5404F));
    final y = rect.bottom - rect.height * t.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(rect.center.dx, y), width: 26, height: 8), const Radius.circular(4)),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    _text(canvas, 'PULL', Offset(rect.center.dx, rect.top - 16), 11, const Color(0xFF3A3A44));
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color, {double spacing = 0}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900, letterSpacing: spacing)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
