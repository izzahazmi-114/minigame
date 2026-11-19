import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'pasar_logic.dart';

/// Pasar Malam Rush: build each customer's dish by tapping ingredients in
/// order before they lose patience.
class PasarMalamGame extends FlameGame with TapCallbacks, MiniGame<World> {
  PasarMalamGame({Random? rng}) : pasar = PasarMalam(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const List<double> spotX = [-135, 0, 135];
  static const double buttonW = 74;
  static const double buttonH = 82;
  static final Vector2 platePos = Vector2(0, 75);

  final PasarMalam pasar;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Brief red flash on a button after a wrong tap.
  Ingredient? wrongFlash;
  double wrongTime = 0;

  @override
  String get scoreKey => 'pasar_malam';

  @override
  Color backgroundColor() => const Color(0xFF141838);

  /// Where ingredient button [i] sits (two rows of five).
  static Rect buttonRect(int i) {
    final row = i ~/ 5, col = i % 5;
    return Rect.fromCenter(center: Offset((col - 2) * 78.0, 205 + row * 92.0), width: buttonW, height: buttonH);
  }

  static Rect customerRect(int spot) => Rect.fromCenter(center: Offset(spotX[spot], -140), width: 128, height: 230);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(MarketView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    pasar.newGame();
    wrongFlash = null;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Served ${pasar.served} · Strikes ${pasar.strikes}/${PasarMalam.maxStrikes}';
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver.value || paused) return;
    final p = camera.globalToLocal(event.canvasPosition).toOffset();
    for (var i = 0; i < Ingredient.values.length; i++) {
      if (buttonRect(i).contains(p)) {
        final ing = Ingredient.values[i];
        if (pasar.isUnlocked(ing)) _handle(pasar.tap(ing), ing);
        return;
      }
    }
    for (var s = 0; s < PasarMalam.spots; s++) {
      if (customerRect(s).contains(p)) {
        pasar.select(s);
        return;
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    wrongTime = max(0, wrongTime - dt);
    if (isGameOver.value) return;
    final before = pasar.unlocked.length;
    for (final e in pasar.step(min(dt, 1 / 30))) {
      _handle(e, null);
    }
    if (pasar.unlocked.length > before) _announceUnlock();
  }

  void _announceUnlock() {
    final dish = pasar.unlocked.last;
    world.add(FloatingText('New dish: ${dish.label}!', at: Vector2(0, 140), color: const Color(0xFFFFD447), fontSize: 24, rise: 50, life: 1.6));
  }

  void _handle(PasarEvent? e, Ingredient? tapped) {
    if (e == null) return;
    final custTop = Vector2(spotX[e.spot], -230);
    final before = pasar.unlocked.length;
    switch (e) {
      case Added():
        buzz();
        sfx(Sfx.place, volume: 0.6);
      case Wrong():
        wrongFlash = tapped;
        wrongTime = 0.35;
        shake(4);
        buzz(heavy: true);
        sfx(Sfx.error);
        world.add(FloatingText('Salah!', at: platePos - Vector2(0, 40), color: const Color(0xFFFF6B6B), fontSize: 24));
      case ServedOrder(:final points, :final combo):
        addScore(points);
        buzz();
        sfx(Sfx.coin);
        world.add(Burst(at: custTop + Vector2(0, 60), color: const Color(0xFFFFD447), count: 16, speed: 150));
        world.add(FloatingText('+$points', at: custTop, color: const Color(0xFFFFD447), fontSize: 26));
        if (combo >= 3) {
          world.add(FloatingText('Combo ×$combo', at: custTop - Vector2(0, 30), color: const Color(0xFF7FE0C8), fontSize: 18));
        } else {
          world.add(FloatingText('Terima kasih!', at: custTop - Vector2(0, 30), fontSize: 16));
        }
        if (pasar.unlocked.length > before) _announceUnlock();
      case LeftAngry():
        shake(7);
        buzz(heavy: true);
        sfx(Sfx.error, volume: 0.7);
        world.add(FloatingText('Lambat!', at: custTop + Vector2(0, 40), color: const Color(0xFFFF6B6B), fontSize: 26));
    }
    _updateStatus();
    if (pasar.over) endGame();
  }
}

/// Draws one ingredient as a little picture centred on [c], about [s] wide.
void drawIngredient(Canvas canvas, Ingredient ing, Offset c, double s) {
  final k = s / 40;
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(k);
  Paint p(int color) => Paint()..color = Color(color);
  switch (ing) {
    case Ingredient.satay:
      canvas.drawLine(const Offset(-16, 14), const Offset(16, -14), Paint()
        ..color = const Color(0xFFD7B98E)
        ..strokeWidth = 2.5);
      for (var i = 0; i < 3; i++) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-8.0 + i * 8, 7.0 - i * 7), width: 11, height: 9), const Radius.circular(3)), p(0xFF8B4A1F));
      }
    case Ingredient.kuahKacang:
      canvas.drawArc(const Rect.fromLTWH(-16, -10, 32, 26), 0, pi, true, p(0xFFE8E2D6));
      canvas.drawOval(const Rect.fromLTWH(-15, -6, 30, 10), p(0xFFC9782E));
      canvas.drawCircle(const Offset(-4, -2), 1.5, p(0xFF8B4A1F));
      canvas.drawCircle(const Offset(5, -1), 1.5, p(0xFF8B4A1F));
    case Ingredient.ais:
      final ice = Path()
        ..moveTo(-15, 12)
        ..quadraticBezierTo(-12, -14, 0, -16)
        ..quadraticBezierTo(12, -14, 15, 12)
        ..close();
      canvas.drawPath(ice, p(0xFFE3F4FF));
      canvas.drawPath(ice, Paint()
        ..color = const Color(0xFF9CC9E8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    case Ingredient.cendol:
      final green = Paint()
        ..color = const Color(0xFF4CAF50)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final y = -8.0 + i * 8;
        canvas.drawPath(Path()
          ..moveTo(-14, y)
          ..quadraticBezierTo(-5, y - 6, 2, y)
          ..quadraticBezierTo(8, y + 5, 14, y - 1), green);
      }
    case Ingredient.santan:
      canvas.drawPath(Path()
        ..moveTo(0, -16)
        ..quadraticBezierTo(14, 2, 10, 9)
        ..quadraticBezierTo(0, 20, -10, 9)
        ..quadraticBezierTo(-14, 2, 0, -16), p(0xFFFFFFFF));
      canvas.drawCircle(const Offset(-3, 4), 3, p(0x55BFD7EA));
    case Ingredient.gulaMelaka:
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-11, -10, 22, 22), const Radius.circular(5)), p(0xFF6B3A1E));
      canvas.drawOval(const Rect.fromLTWH(-11, -14, 22, 8), p(0xFF8B5230));
      canvas.drawPath(Path()
        ..moveTo(-4, 12)
        ..quadraticBezierTo(-3, 18, -1, 16), Paint()
        ..color = const Color(0xFF6B3A1E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    case Ingredient.nasi:
      canvas.drawPath(Path()
        ..moveTo(-16, 10)
        ..quadraticBezierTo(-14, -14, 0, -14)
        ..quadraticBezierTo(14, -14, 16, 10)
        ..close(), p(0xFFFFFFFF));
      for (final o in const [Offset(-6, -4), Offset(3, -8), Offset(8, 2), Offset(-2, 4)]) {
        canvas.drawOval(Rect.fromCenter(center: o, width: 4, height: 2), p(0xFFE6E0D0));
      }
    case Ingredient.sambal:
      canvas.drawPath(Path()
        ..moveTo(-14, 6)
        ..quadraticBezierTo(-10, -12, 2, -10)
        ..quadraticBezierTo(16, -8, 14, 6)
        ..quadraticBezierTo(0, 14, -14, 6), p(0xFFD32F2F));
      canvas.drawCircle(const Offset(-3, -3), 2.5, p(0xFFFF7043));
    case Ingredient.ikanBilis:
      for (var i = 0; i < 3; i++) {
        final o = Offset(-6.0 + i * 6, -8.0 + i * 8);
        canvas.drawOval(Rect.fromCenter(center: o, width: 18, height: 6), p(0xFFC9A26B));
        canvas.drawPath(Path()
          ..moveTo(o.dx + 8, o.dy)
          ..lineTo(o.dx + 13, o.dy - 4)
          ..lineTo(o.dx + 13, o.dy + 4)
          ..close(), p(0xFFC9A26B));
        canvas.drawCircle(o.translate(-6, -1), 1, p(0xFF3A2A1A));
      }
    case Ingredient.telur:
      canvas.drawOval(const Rect.fromLTWH(-15, -12, 30, 24), p(0xFFFFFFFF));
      canvas.drawCircle(const Offset(1, 0), 7, p(0xFFFFB300));
  }
  canvas.restore();
}

/// Draws the night market, customers, the plate and the ingredient buttons.
class MarketView extends Component with HasGameReference<PasarMalamGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final m = g.pasar;
    final view = g.camera.visibleWorldRect;

    _drawBackdrop(canvas, view);

    for (var s = 0; s < PasarMalam.spots; s++) {
      final c = m.counter[s];
      if (c != null) _drawCustomer(canvas, s, c, s == m.selected);
    }

    // Counter.
    final counter = Rect.fromLTRB(view.left, -20, view.right, 150);
    canvas.drawRect(counter, Paint()..color = const Color(0xFF8A4B2A));
    canvas.drawRect(Rect.fromLTRB(view.left, -20, view.right, -6), Paint()..color = const Color(0xFFC0743F));
    canvas.drawRect(Rect.fromLTRB(view.left, 150, view.right, view.bottom), Paint()..color = const Color(0xFF2A1A12));

    _drawPlate(canvas, m);

    for (var i = 0; i < Ingredient.values.length; i++) {
      _drawButton(canvas, i, m);
    }
  }

  void _drawBackdrop(Canvas canvas, Rect view) {
    canvas.drawRect(
      view,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E1230), Color(0xFF2B2160)],
        ).createShader(view),
    );
    // Stars.
    final rng = Random(5);
    for (var i = 0; i < 40; i++) {
      final twinkle = 0.4 + 0.6 * (sin(_time * 2 + i) * 0.5 + 0.5);
      canvas.drawCircle(
        Offset(view.left + rng.nextDouble() * view.width, view.top + rng.nextDouble() * 120),
        1 + rng.nextDouble(),
        Paint()..color = Color.fromRGBO(255, 255, 255, twinkle * 0.8),
      );
    }
    // Distant stalls.
    for (var i = 0; i < 6; i++) {
      final x = view.left + i * 76.0;
      canvas.drawRect(Rect.fromLTWH(x, -90, 66, 70), Paint()..color = const Color(0xFF3A2D6B));
      canvas.drawRect(Rect.fromLTWH(x + 8, -76, 50, 26), Paint()..color = Color.lerp(const Color(0xFFFFB347), const Color(0xFFFF7043), (i % 3) / 2)!.withValues(alpha: 0.6));
    }
    // Striped awning with scalloped edge.
    const awningTop = -300.0, awningBottom = -262.0;
    for (var i = 0; i < 12; i++) {
      final x = view.left + i * 36.0;
      canvas.drawRect(Rect.fromLTRB(x, awningTop, x + 36, awningBottom), Paint()..color = i.isEven ? const Color(0xFFD32F2F) : const Color(0xFFFFF3E0));
      canvas.drawArc(Rect.fromLTWH(x, awningBottom - 12, 36, 24), 0, pi, true, Paint()..color = i.isEven ? const Color(0xFFD32F2F) : const Color(0xFFFFF3E0));
    }
    // String lights.
    final wire = Path()..moveTo(view.left, -250);
    wire.quadraticBezierTo(0, -210, view.right, -250);
    canvas.drawPath(wire, Paint()
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    const bulbs = [Color(0xFFFFD447), Color(0xFFFF6B6B), Color(0xFF7FE0C8), Color(0xFFB388FF)];
    for (var i = 0; i < 11; i++) {
      final f = i / 10;
      final x = view.left + view.width * f;
      final y = -250 + 4 * 40 * f * (1 - f) * 1.0 + 4;
      final glow = 0.6 + 0.4 * sin(_time * 3 + i * 1.7);
      final color = bulbs[i % bulbs.length];
      canvas.drawCircle(Offset(x, y), 10, Paint()..color = color.withValues(alpha: 0.25 * glow));
      canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = color);
    }
  }

  void _drawCustomer(Canvas canvas, int spot, Customer c, bool selected) {
    final x = PasarMalamGame.spotX[spot];
    final rng = Random(c.look);
    const skins = [Color(0xFFE8B98F), Color(0xFFC68B59), Color(0xFF8D5524), Color(0xFFF1C9A5)];
    final skin = Paint()..color = skins[rng.nextInt(skins.length)];
    final shirt = Paint()..color = HSVColor.fromAHSV(1, rng.nextDouble() * 360, 0.55, 0.85).toColor();
    final head = Offset(x, -90);
    final patience = (c.patienceLeft / c.patience).clamp(0.0, 1.0);
    // Impatient customers bounce.
    final bob = patience < 0.3 ? sin(_time * 14) * 2 : 0.0;

    if (selected) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, -20), width: 120, height: 24), Paint()..color = const Color(0x55FFD447));
    }
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, -36 + bob), width: 76, height: 50), const Radius.circular(24)), shirt);
    canvas.drawCircle(head.translate(0, bob), 28, skin);
    switch (rng.nextInt(3)) {
      case 0:
        canvas.drawRect(Rect.fromCenter(center: head.translate(0, -26 + bob), width: 40, height: 16), Paint()..color = const Color(0xFF1C1C1C));
      case 1:
        final scarf = Paint()..color = HSVColor.fromAHSV(1, rng.nextDouble() * 360, 0.45, 0.85).toColor();
        canvas.drawArc(Rect.fromCircle(center: head.translate(0, bob), radius: 33), pi * 0.95, pi * 1.1, true, scarf);
        canvas.drawCircle(head.translate(0, 4 + bob), 22, skin);
      default:
        canvas.drawArc(Rect.fromCircle(center: head.translate(0, -3 + bob), radius: 28), pi, pi, true, Paint()..color = const Color(0xFF2B1D14));
    }
    final eye = Paint()..color = const Color(0xFF2B1D14);
    canvas.drawCircle(head.translate(-9, 2 + bob), 2.8, eye);
    canvas.drawCircle(head.translate(9, 2 + bob), 2.8, eye);
    canvas.drawPath(
      Path()
        ..moveTo(head.dx - 9, head.dy + 14 + bob)
        ..quadraticBezierTo(head.dx, head.dy + 14 + (patience - 0.4) * 12 + bob, head.dx + 9, head.dy + 14 + bob),
      Paint()
        ..color = eye.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Order bubble: dish name and recipe, with done steps ticked.
    final bubble = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, -185), width: 124, height: 78), const Radius.circular(14));
    canvas.drawRRect(bubble, Paint()..color = const Color(0xFFFFFFFF));
    if (selected) {
      canvas.drawRRect(bubble.inflate(3), Paint()
        ..color = const Color(0xFFFFD447)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5);
    }
    canvas.drawPath(Path()
      ..moveTo(x - 8, -147)
      ..lineTo(x, -134)
      ..lineTo(x + 8, -147)
      ..close(), Paint()..color = const Color(0xFFFFFFFF));
    _text(canvas, c.dish.label, Offset(x, -210), 13, const Color(0xFF3A3A44));
    final recipe = c.dish.recipe;
    final iconSize = recipe.length > 2 ? 26.0 : 32.0;
    final spacing = recipe.length > 2 ? 28.0 : 40.0;
    for (var i = 0; i < recipe.length; i++) {
      final p = Offset(x + (i - (recipe.length - 1) / 2) * spacing, -180);
      final done = i < c.progress;
      final isNext = i == c.progress;
      if (isNext && selected) {
        canvas.drawCircle(p, iconSize * 0.62, Paint()..color = const Color(0x33FFB300));
      }
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, done ? 0.35 : 1));
      drawIngredient(canvas, recipe[i], p, iconSize);
      canvas.restore();
      if (done) {
        canvas.drawPath(Path()
          ..moveTo(p.dx - 6, p.dy)
          ..lineTo(p.dx - 1, p.dy + 5)
          ..lineTo(p.dx + 8, p.dy - 6), Paint()
          ..color = const Color(0xFF2E9E4F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
      }
    }
    // Patience bar.
    final bar = Rect.fromLTWH(x - 50, -160, 100, 6);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(3)), Paint()..color = const Color(0x22000000));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * patience, bar.height), const Radius.circular(3)),
      Paint()..color = Color.lerp(const Color(0xFFE5404F), const Color(0xFF3FBF6A), patience)!,
    );
  }

  void _drawPlate(Canvas canvas, PasarMalam m) {
    final p = PasarMalamGame.platePos.toOffset();
    canvas.drawOval(Rect.fromCenter(center: p.translate(0, 6), width: 170, height: 52), Paint()..color = const Color(0x55000000));
    canvas.drawOval(Rect.fromCenter(center: p, width: 170, height: 52), Paint()..color = const Color(0xFFFAFAFA));
    canvas.drawOval(Rect.fromCenter(center: p, width: 130, height: 36), Paint()
      ..color = const Color(0xFF8BC4E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    final sel = m.selected;
    final c = sel == null ? null : m.counter[sel];
    if (c == null) {
      _text(canvas, 'Tap a customer', p.translate(0, -44), 14, const Color(0xAAFFFFFF));
      return;
    }
    _text(canvas, 'Making: ${c.dish.label}', p.translate(0, -48), 14, const Color(0xFFFFFFFF));
    final n = c.progress;
    for (var i = 0; i < n; i++) {
      final x = (i - (n - 1) / 2) * 34;
      drawIngredient(canvas, c.dish.recipe[i], p.translate(x, -6), 34);
    }
  }

  void _drawButton(Canvas canvas, int i, PasarMalam m) {
    final g = game;
    final ing = Ingredient.values[i];
    final rect = PasarMalamGame.buttonRect(i);
    final unlocked = m.isUnlocked(ing);
    final wrong = g.wrongFlash == ing && g.wrongTime > 0;
    final c = m.selected == null ? null : m.counter[m.selected!];
    final hint = unlocked && c?.next == ing && (c?.progress ?? 0) == 0 && m.served < 2;
    final r = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = const Color(0x66000000));
    canvas.drawRRect(
      r,
      Paint()..color = wrong ? const Color(0xFFE5404F) : (unlocked ? const Color(0xFFFFF3E0) : const Color(0xFF4A3A30)),
    );
    if (hint) {
      canvas.drawRRect(r.inflate(2 + sin(_time * 6) * 1.5), Paint()
        ..color = const Color(0xFFFFD447)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
    if (unlocked) {
      drawIngredient(canvas, ing, rect.center.translate(0, -10), 38);
      _text(canvas, ing.label, rect.center.translate(0, 26), 11, const Color(0xFF5A3A28));
    } else {
      _text(canvas, '?', rect.center.translate(0, -4), 26, const Color(0x88FFFFFF));
    }
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }
}
