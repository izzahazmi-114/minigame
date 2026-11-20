import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'td_logic.dart';

/// Kampung Defence: build lastik, sumpit and bamboo cannons beside the path
/// to stop monkeys, wild boars, crows and tigers reaching the durian
/// orchard. Survive all 15 waves.
class KampungDefenceGame extends FlameGame with TapCallbacks, MiniGame<World> {
  KampungDefenceGame({Random? rng}) : td = TdGame(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double tile = 46;
  static const Offset origin = Offset(-tile * 4, -262);
  static const double panelY = 312;

  final TdGame td;
  final ValueNotifier<String> status = ValueNotifier('');

  /// A grass tile chosen for building, or a tower chosen to upgrade.
  (int, int)? selectedTile;
  Tower? selectedTower;
  int speed = 1;
  double time = 0;
  int _kills = 0;
  int _lives = TdGame.startLives;
  double? _endTimer;
  bool _wasRunning = false;

  /// Blast rings: where, size, and when.
  final List<(Offset, double, double)> rings = [];

  @override
  String get scoreKey => 'kampung_defence';

  @override
  Color backgroundColor() => const Color(0xFF2F5A2A);

  static Offset tileCenter(double x, double y) => origin + Offset(x * tile, y * tile);
  static Offset toPx(Offset t) => origin + t * tile;

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(KampungView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    td.reset();
    selectedTile = null;
    selectedTower = null;
    speed = 1;
    _kills = 0;
    _lives = TdGame.startLives;
    _endTimer = null;
    _wasRunning = false;
    rings.clear();
    _status();
  }

  void _status() {
    status.value = td.waveRunning
        ? 'Wave ${td.wave}/${TdGame.totalWaves} · ${td.enemies.length} coming'
        : (td.wave == 0 ? 'Build towers, then start the first wave' : 'Wave ${td.wave} cleared! Build, then start wave ${td.wave + 1}');
  }

  // ---- Buttons ----

  static Rect shopButton(int i) => Rect.fromCenter(center: Offset((i - 1) * 128.0, panelY), width: 120, height: 62);
  static const Rect waveButton = Rect.fromLTWH(-190, panelY - 28, 250, 56);
  static const Rect speedButton = Rect.fromLTWH(74, panelY - 28, 116, 56);
  static Rect towerButton(int i) => Rect.fromCenter(center: Offset(i == 0 ? -64 : 90, panelY + 14), width: 140, height: 50);

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || _endTimer != null) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final p = Offset(v.x, v.y);

    // Panel buttons first.
    final sel = selectedTile, tower = selectedTower;
    if (tower != null) {
      if (towerButton(0).contains(p)) return upgradeSelected();
      if (towerButton(1).contains(p)) return sellSelected();
    } else if (sel != null) {
      for (var i = 0; i < 3; i++) {
        if (shopButton(i).contains(p)) {
          buildAt(TowerKind.values[i], sel.$1, sel.$2);
          return;
        }
      }
    } else {
      if (waveButton.contains(p)) return startWave();
      if (speedButton.contains(p)) {
        speed = speed == 1 ? 2 : 1;
        sfx(Sfx.click, volume: 0.5);
        return;
      }
    }

    // The map.
    final x = ((p.dx - origin.dx) / tile).floor(), y = ((p.dy - origin.dy) / tile).floor();
    if (x < 0 || y < 0 || x >= td.map.cols || y >= td.map.rows) {
      selectedTile = null;
      selectedTower = null;
      return;
    }
    tapTile(x, y);
  }

  void tapTile(int x, int y) {
    final t = td.towerAt(x, y);
    if (t != null) {
      selectedTower = selectedTower == t ? null : t;
      selectedTile = null;
      sfx(Sfx.select, volume: 0.5);
    } else if (td.canBuild(x, y)) {
      selectedTile = selectedTile == (x, y) ? null : (x, y);
      selectedTower = null;
      sfx(Sfx.tap, volume: 0.5);
    } else {
      selectedTile = null;
      selectedTower = null;
    }
  }

  void buildAt(TowerKind k, int x, int y) {
    final t = td.build(k, x, y);
    if (t == null) {
      sfx(Sfx.error, volume: 0.5);
      return;
    }
    sfx(Sfx.place);
    buzz();
    selectedTile = null;
    final c = tileCenter(x + 0.5, y + 0.5);
    world.add(Burst(at: Vector2(c.dx, c.dy), color: Color(t.spec.color), count: 10, speed: 80));
  }

  void upgradeSelected() {
    final t = selectedTower;
    if (t == null) return;
    if (td.upgrade(t)) {
      sfx(Sfx.levelup, volume: 0.6);
      buzz();
    } else {
      sfx(Sfx.error, volume: 0.5);
    }
  }

  void sellSelected() {
    final t = selectedTower;
    if (t == null) return;
    td.sell(t);
    selectedTower = null;
    sfx(Sfx.coin);
  }

  void startWave() {
    if (!td.canStartWave) return;
    td.startWave();
    selectedTile = null;
    selectedTower = null;
    sfx(Sfx.ding);
    world.add(FloatingText('Wave ${td.wave}!', at: Vector2(0, origin.dy + 5 * tile), color: const Color(0xFFFFFFFF), fontSize: 30, rise: 30, life: 1.4));
    _status();
  }

  // ---- Clock ----

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    rings.removeWhere((r) => time - r.$3 > 0.35);

    final e = _endTimer;
    if (e != null) {
      _endTimer = e + dt;
      if (_endTimer! > 2.2) endGame();
      return;
    }

    final steps = speed * 2;
    for (var k = 0; k < steps; k++) {
      td.step(dt / 2);
      for (final (at, size) in td.blasts) {
        rings.add((at, size, time));
      }
    }

    if (td.kills > _kills) {
      addScore((td.kills - _kills) * 5);
      if ((td.kills ~/ 3) != (_kills ~/ 3)) sfx(Sfx.pop, volume: 0.35);
      _kills = td.kills;
    }
    if (td.lives < _lives) {
      shake(4);
      sfx(Sfx.thud, volume: 0.6);
      buzz(heavy: true);
      _lives = td.lives;
    }
    if (_wasRunning && !td.waveRunning) {
      if (td.lost) {
        status.value = 'The orchard is overrun!';
        sfx(Sfx.lose);
        _endTimer = 0;
      } else {
        addScore(50);
        sfx(Sfx.success);
        world.add(FloatingText('+${TdGame.waveBonus(td.wave)} coins', at: Vector2(0, origin.dy + 5 * tile), color: const Color(0xFFFFE082), fontSize: 24, rise: 40, life: 1.4));
        if (td.won) {
          addScore(300 + td.lives * 20);
          status.value = 'Orchard saved! All waves beaten';
          sfx(Sfx.win);
          _endTimer = 0;
        }
      }
    }
    if (td.lost && _endTimer == null) {
      status.value = 'The orchard is overrun!';
      sfx(Sfx.lose);
      _endTimer = 0;
    }
    if (_wasRunning != td.waveRunning || td.waveRunning) _status();
    _wasRunning = td.waveRunning;
  }
}

class KampungView extends Component with HasGameReference<KampungDefenceGame> {
  static const double t = KampungDefenceGame.tile;

  @override
  void render(Canvas canvas) {
    final g = game;
    final td = g.td;
    const o = KampungDefenceGame.origin;
    final mapRect = Rect.fromLTWH(o.dx, o.dy, t * td.map.cols, t * td.map.rows);
    canvas.drawRRect(RRect.fromRectAndRadius(mapRect.inflate(6), const Radius.circular(12)), Paint()..color = const Color(0xFF1E3D1B));

    // Grass and path.
    for (var y = 0; y < td.map.rows; y++) {
      for (var x = 0; x < td.map.cols; x++) {
        final r = Rect.fromLTWH(o.dx + x * t, o.dy + y * t, t, t);
        final onPath = td.pathTiles.contains((x, y));
        canvas.drawRect(r, Paint()..color = onPath ? const Color(0xFFC9A26B) : ((x + y).isEven ? const Color(0xFF5FA34E) : const Color(0xFF58994A)));
        if (!onPath && (x * 7 + y * 3) % 5 == 0) {
          canvas.drawCircle(r.center.translate(-8, 6), 3, Paint()..color = const Color(0xFF467F3B));
        }
      }
    }
    // The orchard at the end of the path.
    final end = KampungDefenceGame.toPx(td.pointAt(td.pathLength));
    _durian(canvas, end.translate(0, -8));

    // Selection and range.
    final sel = g.selectedTile;
    if (sel != null) {
      final r = Rect.fromLTWH(o.dx + sel.$1 * t, o.dy + sel.$2 * t, t, t);
      canvas.drawRect(r.deflate(2), Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
    final st = g.selectedTower;
    if (st != null) {
      canvas.drawCircle(KampungDefenceGame.toPx(st.pos), st.range * t, Paint()..color = const Color(0x22FFFFFF));
      canvas.drawCircle(KampungDefenceGame.toPx(st.pos), st.range * t, Paint()
        ..color = const Color(0x88FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }

    for (final tw in td.towers) {
      _tower(canvas, tw);
    }
    for (final e in td.enemies) {
      _enemy(canvas, e);
    }
    for (final s in td.shots) {
      final p = KampungDefenceGame.toPx(s.from);
      canvas.drawCircle(p, s.tower.kind == TowerKind.meriam ? 5 : 3, Paint()..color = s.tower.kind == TowerKind.sumpit ? const Color(0xFF2E7D32) : const Color(0xFF3E2723));
    }
    for (final (at, size, start) in g.rings) {
      final f = ((g.time - start) / 0.35).clamp(0.0, 1.0);
      final rad = size > 0 ? size * t * (0.4 + 0.6 * f) : 8 * (0.5 + f);
      canvas.drawCircle(KampungDefenceGame.toPx(at), rad, Paint()
        ..color = (size > 0 ? const Color(0xFFFF7043) : const Color(0xFFFFFFFF)).withValues(alpha: 1 - f)
        ..style = size > 0 ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 2);
    }

    // Coins, lives, wave.
    final top = mapRect.bottom + 16;
    drawCenteredText(canvas, '🪙 ${td.coins}', Offset(-140, top), size: 17, color: const Color(0xFFFFE082));
    drawCenteredText(canvas, '❤ ${td.lives}', Offset(-40, top), size: 17, color: const Color(0xFFFF8A80));
    drawCenteredText(canvas, 'Wave ${td.wave}/${TdGame.totalWaves}', Offset(90, top), size: 16);

    _panel(canvas);
  }

  void _panel(Canvas canvas) {
    final g = game;
    final td = g.td;
    final tower = g.selectedTower;
    if (tower != null) {
      final s = tower.spec;
      drawCenteredText(canvas, '${s.name} · level ${tower.level}', const Offset(0, KampungDefenceGame.panelY - 22), size: 15, color: Color(s.color));
      final canUp = tower.level < Tower.maxLevel;
      _button(canvas, KampungDefenceGame.towerButton(0), canUp ? 'Upgrade 🪙${tower.upgradeCost}' : 'Max level', canUp && td.coins >= tower.upgradeCost ? const Color(0xFF2E9E6A) : const Color(0xFF55605A));
      _button(canvas, KampungDefenceGame.towerButton(1), 'Sell +${tower.sellValue}', const Color(0xFF8D6E63));
      return;
    }
    if (g.selectedTile != null) {
      for (var i = 0; i < 3; i++) {
        final k = TowerKind.values[i];
        final s = TowerSpec.of[k]!;
        final r = KampungDefenceGame.shopButton(i);
        final can = td.coins >= s.cost;
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(14));
        canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x44000000));
        canvas.drawRRect(rr, Paint()..color = can ? const Color(0xFF3E2A1A) : const Color(0xFF3A3A3A));
        canvas.drawRRect(rr, Paint()
          ..color = Color(s.color).withValues(alpha: can ? 1 : 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
        drawCenteredText(canvas, s.name, r.center.translate(0, -14), size: 13, color: Color(s.color).withValues(alpha: can ? 1 : 0.5));
        drawCenteredText(canvas, '🪙 ${s.cost}', r.center.translate(0, 4), size: 13, color: can ? const Color(0xFFFFE082) : const Color(0x66FFFFFF));
        drawCenteredText(canvas, switch (k) { TowerKind.lastik => 'fast shots', TowerKind.sumpit => 'slows', TowerKind.meriam => 'blast, no birds' }, r.center.translate(0, 20), size: 10, color: const Color(0xAAFFFFFF), weight: FontWeight.w600);
      }
      return;
    }
    final can = td.canStartWave;
    _button(canvas, KampungDefenceGame.waveButton, td.waveRunning ? 'Wave ${td.wave} running…' : (td.wave >= TdGame.totalWaves ? 'All waves done' : 'Start wave ${td.wave + 1} ▶'), can ? const Color(0xFFE65100) : const Color(0xFF55605A));
    _button(canvas, KampungDefenceGame.speedButton, 'Speed ×${g.speed}', const Color(0xFF3F5A8A));
    drawCenteredText(canvas, 'Tap grass to build · tap a tower to upgrade', const Offset(0, KampungDefenceGame.panelY + 44), size: 11, color: const Color(0xAAFFFFFF), weight: FontWeight.w700);
  }

  void _button(Canvas canvas, Rect r, String label, Color color) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));
    canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x44000000));
    canvas.drawRRect(rr, Paint()..color = color);
    drawCenteredText(canvas, label, r.center, size: 15);
  }

  void _tower(Canvas canvas, Tower tw) {
    final c = KampungDefenceGame.toPx(tw.pos);
    final col = Color(tw.spec.color);
    canvas.drawCircle(c.translate(2, 3), t * 0.38, Paint()..color = const Color(0x55000000));
    canvas.drawCircle(c, t * 0.38, Paint()..color = const Color(0xFF6D4C41));
    canvas.drawCircle(c, t * 0.3, Paint()..color = col);
    switch (tw.kind) {
      case TowerKind.lastik:
        final p = Paint()
          ..color = const Color(0xFF4E342E)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(c.translate(0, 9), c.translate(0, 0), p);
        canvas.drawLine(c, c.translate(-7, -9), p);
        canvas.drawLine(c, c.translate(7, -9), p);
      case TowerKind.sumpit:
        canvas.drawLine(c.translate(-10, 8), c.translate(10, -8), Paint()
          ..color = const Color(0xFF33691E)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round);
      case TowerKind.meriam:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(0, -2), width: 22, height: 12), const Radius.circular(5)), Paint()..color = const Color(0xFF827717));
        canvas.drawCircle(c.translate(11, -2), 4, Paint()..color = const Color(0xFF3E2723));
    }
    for (var k = 0; k < tw.level; k++) {
      canvas.drawCircle(c.translate(-8 + k * 8.0, t * 0.38), 3, Paint()..color = const Color(0xFFFFE082));
    }
  }

  void _enemy(Canvas canvas, Enemy e) {
    final g = game;
    final pos = KampungDefenceGame.toPx(g.td.posOf(e));
    final s = e.spec;
    final r = s.size * t;
    final bob = sin(g.time * 12 + e.travelled * 3) * (s.flying ? 4 : 1.5);
    final c = pos.translate(0, bob - (s.flying ? 10 : 0));
    if (s.flying) canvas.drawOval(Rect.fromCenter(center: pos.translate(0, 6), width: r * 1.6, height: r * 0.6), Paint()..color = const Color(0x33000000));
    switch (e.kind) {
      case EnemyKind.monyet:
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFF8D6E63));
        canvas.drawCircle(c.translate(0, 2), r * 0.6, Paint()..color = const Color(0xFFD7B899));
        canvas.drawCircle(c.translate(-r * 0.3, -1), 2, Paint()..color = const Color(0xFF000000));
        canvas.drawCircle(c.translate(r * 0.3, -1), 2, Paint()..color = const Color(0xFF000000));
      case EnemyKind.babi:
        canvas.drawOval(Rect.fromCenter(center: c, width: r * 2.2, height: r * 1.6), Paint()..color = const Color(0xFF5D4037));
        canvas.drawCircle(c.translate(r * 0.9, 0), r * 0.4, Paint()..color = const Color(0xFF795548));
        canvas.drawLine(c.translate(r * 1.0, r * 0.2), c.translate(r * 1.3, -r * 0.3), Paint()
          ..color = const Color(0xFFFFF8E1)
          ..strokeWidth = 2);
      case EnemyKind.gagak:
        final flap = sin(g.time * 20) * r * 0.8;
        final wing = Paint()..color = const Color(0xFF212121);
        canvas.drawPath(Path()..addPolygon([c, c.translate(-r * 1.6, -flap), c.translate(-r * 0.4, r * 0.3)], true), wing);
        canvas.drawPath(Path()..addPolygon([c, c.translate(r * 1.6, -flap), c.translate(r * 0.4, r * 0.3)], true), wing);
        canvas.drawCircle(c, r * 0.6, wing);
      case EnemyKind.harimau:
        canvas.drawOval(Rect.fromCenter(center: c, width: r * 2.2, height: r * 1.7), Paint()..color = const Color(0xFFFF8F00));
        for (var k = -1; k <= 1; k++) {
          canvas.drawLine(c.translate(k * r * 0.5, -r * 0.8), c.translate(k * r * 0.5, r * 0.8), Paint()
            ..color = const Color(0xFF212121)
            ..strokeWidth = 3);
        }
        canvas.drawCircle(c.translate(r * 0.9, -r * 0.2), r * 0.5, Paint()..color = const Color(0xFFFFA726));
    }
    if (e.slowFactor < 1) {
      canvas.drawCircle(c, r + 3, Paint()
        ..color = const Color(0xAA81C784)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    // Health bar.
    final f = (e.hp / e.maxHp).clamp(0.0, 1.0);
    final bar = Rect.fromCenter(center: c.translate(0, -r - 7), width: max(18, r * 2), height: 4);
    canvas.drawRect(bar, Paint()..color = const Color(0x88000000));
    canvas.drawRect(Rect.fromLTWH(bar.left, bar.top, bar.width * f, bar.height), Paint()..color = f > 0.5 ? const Color(0xFF76FF03) : (f > 0.25 ? const Color(0xFFFFEB3B) : const Color(0xFFFF5252)));
  }

  void _durian(Canvas canvas, Offset c) {
    canvas.drawRect(Rect.fromCenter(center: c.translate(0, 10), width: 8, height: 16), Paint()..color = const Color(0xFF5D4037));
    canvas.drawCircle(c, 15, Paint()..color = const Color(0xFF2E7D32));
    canvas.drawCircle(c.translate(-6, 2), 6, Paint()..color = const Color(0xFFC0CA33));
    canvas.drawCircle(c.translate(6, -2), 6, Paint()..color = const Color(0xFFC0CA33));
  }
}
