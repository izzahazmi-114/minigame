import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'snake_logic.dart';

/// Snake Garden: steer a growing caterpillar to eat leaves without biting
/// itself. Finish a level and it turns into a butterfly.
class SnakeGardenGame extends FlameGame
    with TapCallbacks, DragCallbacks, KeyboardEvents, MiniGame<World> {
  SnakeGardenGame({Random? rng}) : garden = SnakeGarden(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double tile = 30;
  static final Vector2 gridOrigin = Vector2(
    -SnakeGarden.width * tile / 2,
    30 - SnakeGarden.height * tile / 2,
  );

  /// How long the cocoon-and-butterfly scene lasts between levels.
  static const double metamorphosisTime = 2.6;

  /// A short breather at the start of each level before the caterpillar moves.
  static const double levelIntroTime = 1.0;

  final SnakeGarden garden;
  final ValueNotifier<String> status = ValueNotifier('');

  /// Body squares before the last tick, so the view can glide between them.
  List<Cell> previousBody = [];
  double tickProgress = 0;
  double _clock = 0;

  /// Time since the level was finished, or null while crawling.
  double? metamorphosis;
  Vector2 butterflyStart = Vector2.zero();

  /// Time since the level started, for the "Level N" card.
  double levelAge = 0;

  /// Counts down after each leaf so the head can chomp.
  double chomp = 0;

  /// Leaves eaten across every level this run.
  int totalLeaves = 0;

  Vector2 _dragTotal = Vector2.zero();
  bool _dragUsed = false;

  @override
  String get scoreKey => 'snake_garden';

  @override
  Color backgroundColor() => const Color(0xFF2E5A2B);

  static Vector2 cellCenter(Cell c) =>
      gridOrigin + Vector2(c.x * tile + tile / 2, c.y * tile + tile / 2);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(GardenView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    totalLeaves = 0;
    _beginLevel(1);
  }

  void _beginLevel(int n) {
    garden.startLevel(n);
    previousBody = List.of(garden.body);
    tickProgress = 1;
    _clock = 0;
    levelAge = 0;
    chomp = 0;
    metamorphosis = null;
    _updateStatus();
  }

  void _updateStatus() {
    status.value = 'Level ${garden.level}';
  }

  void steer(Heading h) {
    if (isGameOver.value || paused || metamorphosis != null) return;
    garden.turn(h);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver.value) return;
    chomp = max(0, chomp - dt);

    final meta = metamorphosis;
    if (meta != null) {
      metamorphosis = meta + dt;
      if (metamorphosis! >= metamorphosisTime) _beginLevel(garden.level + 1);
      return;
    }

    levelAge += dt;
    if (levelAge < levelIntroTime) return;

    _clock += dt;
    final interval = garden.tickInterval;
    while (_clock >= interval) {
      _clock -= interval;
      _step();
      if (isGameOver.value || metamorphosis != null) return;
    }
    tickProgress = (_clock / interval).clamp(0.0, 1.0);
  }

  void _step() {
    final eatenLeaf = garden.leaf;
    previousBody = List.of(garden.body);
    final r = garden.tick();
    if (r.died) {
      world.add(Burst(at: cellCenter(garden.head), color: const Color(0xFF9BE15D), count: 30, speed: 200, size: 5));
      sfx(Sfx.crash, volume: 0.6);
      endGame();
      return;
    }
    if (r.ate) {
      totalLeaves++;
      addScore(garden.level);
      chomp = 0.18;
      buzz();
      sfx(Sfx.eat);
      world.add(Burst(at: cellCenter(eatenLeaf), color: const Color(0xFF6CCB3C), count: 12, speed: 120));
      world.add(FloatingText('+${garden.level}', at: cellCenter(eatenLeaf) - Vector2(0, 10), fontSize: 20));
    }
    if (r.levelComplete) {
      addScore(10 * garden.level);
      world.add(FloatingText('+${10 * garden.level}', at: cellCenter(garden.head) - Vector2(0, 30), color: const Color(0xFFFFE14C), fontSize: 30, rise: 80, life: 1.4));
      buzz(heavy: true);
      sfx(Sfx.levelup);
      metamorphosis = 0;
      butterflyStart = cellCenter(garden.head);
    }
    _updateStatus();
  }

  // Input: swipe, tap beside the head, or arrow keys / WASD.

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragTotal = Vector2.zero();
    _dragUsed = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    _dragTotal += event.canvasDelta;
    // Each 24px of travel counts as a swipe, so one drag can make two turns.
    if (_dragTotal.length > 24) {
      final h = _headingFor(_dragTotal);
      if (!_dragUsed || h != garden.heading) steer(h);
      _dragUsed = true;
      _dragTotal = Vector2.zero();
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    final delta = camera.globalToLocal(event.canvasPosition) - cellCenter(garden.head);
    if (delta.length < tile * 0.5) return;
    // Taps turn left or right relative to the way the caterpillar is going.
    final h = garden.heading;
    final sideways = h.dx == 0 ? delta.x : delta.y;
    final dir = h.dx == 0
        ? (sideways > 0 ? Heading.right : Heading.left)
        : (sideways > 0 ? Heading.down : Heading.up);
    steer(dir);
  }

  static Heading _headingFor(Vector2 v) => v.x.abs() > v.y.abs()
      ? (v.x > 0 ? Heading.right : Heading.left)
      : (v.y > 0 ? Heading.down : Heading.up);

  static final Map<LogicalKeyboardKey, Heading> _keys = {
    LogicalKeyboardKey.arrowUp: Heading.up,
    LogicalKeyboardKey.arrowDown: Heading.down,
    LogicalKeyboardKey.arrowLeft: Heading.left,
    LogicalKeyboardKey.arrowRight: Heading.right,
    LogicalKeyboardKey.keyW: Heading.up,
    LogicalKeyboardKey.keyS: Heading.down,
    LogicalKeyboardKey.keyA: Heading.left,
    LogicalKeyboardKey.keyD: Heading.right,
  };

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final h = _keys[event.logicalKey];
    if (h == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent) steer(h);
    return KeyEventResult.handled;
  }
}

/// Small pixel sprites: each character picks a color from the palette, and
/// '.' is see-through.
const _leafSprite = [
  '....gg',
  '..gGGg',
  '.gGGgg',
  'gGGgg.',
  'gGgg..',
  's.....',
];

const _butterflyWing = [
  '.oooo.',
  'oOOOOo',
  'oOyyOo',
  'oOOOOo',
  '.oOOo.',
  '..oOo.',
  '.oOOo.',
  '..oo..',
];

const Map<String, Color> _palette = {
  'g': Color(0xFF2F8F3A),
  'G': Color(0xFF6CCB3C),
  's': Color(0xFF6B4A2B),
  'o': Color(0xFF3B1F4F),
  'O': Color(0xFFFF8A3D),
  'y': Color(0xFFFFE14C),
};

void _drawSprite(Canvas canvas, List<String> rows, Offset topLeft, double px) {
  final paint = Paint()..isAntiAlias = false;
  for (var y = 0; y < rows.length; y++) {
    for (var x = 0; x < rows[y].length; x++) {
      final color = _palette[rows[y][x]];
      if (color == null) continue;
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(topLeft.dx + x * px, topLeft.dy + y * px, px + 0.3, px + 0.3), paint);
    }
  }
}

/// Draws the garden, leaf, caterpillar and the butterfly scene from
/// [SnakeGarden].
class GardenView extends Component with HasGameReference<SnakeGardenGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final s = g.garden;
    const t = SnakeGardenGame.tile;
    final o = SnakeGardenGame.gridOrigin;

    // Checkered lawn with a hedge border.
    final border = Rect.fromLTWH(o.x - 8, o.y - 8, SnakeGarden.width * t + 16, SnakeGarden.height * t + 16);
    canvas.drawRect(border, Paint()..color = const Color(0xFF1E3F1C));
    final light = Paint()
      ..color = const Color(0xFF8FCB5A)
      ..isAntiAlias = false;
    final dark = Paint()
      ..color = const Color(0xFF7FBB4C)
      ..isAntiAlias = false;
    for (var y = 0; y < SnakeGarden.height; y++) {
      for (var x = 0; x < SnakeGarden.width; x++) {
        canvas.drawRect(Rect.fromLTWH(o.x + x * t, o.y + y * t, t, t), (x + y).isEven ? light : dark);
      }
    }
    // A few pixel flowers that never move, for decoration.
    final rng = Random(7);
    for (var i = 0; i < 14; i++) {
      final fx = o.x + rng.nextInt(SnakeGarden.width) * t + 6 + rng.nextInt(18);
      final fy = o.y + rng.nextInt(SnakeGarden.height) * t + 6 + rng.nextInt(18);
      final petal = Paint()
        ..color = [const Color(0xFFFFFFFF), const Color(0xFFFFD1E8), const Color(0xFFFFF3A3)][i % 3]
        ..isAntiAlias = false;
      for (final d in const [Offset(-3, 0), Offset(3, 0), Offset(0, -3), Offset(0, 3)]) {
        canvas.drawRect(Rect.fromCenter(center: Offset(fx + d.dx, fy + d.dy), width: 3, height: 3), petal);
      }
      canvas.drawRect(Rect.fromCenter(center: Offset(fx, fy), width: 3, height: 3), Paint()..color = const Color(0xFFFFB300));
    }

    _drawProgress(canvas, s);

    final meta = g.metamorphosis;
    if (meta == null) {
      final leaf = SnakeGardenGame.cellCenter(s.leaf);
      final bob = (sin(_time * 4) * 1.5).roundToDouble();
      _drawSprite(canvas, _leafSprite, Offset(leaf.x - 12, leaf.y - 12 + bob), 4);
      _drawCaterpillar(canvas, s, g.isGameOver.value);
      if (g.levelAge < SnakeGardenGame.levelIntroTime + 0.4) _drawLevelCard(canvas, s, g.levelAge);
    } else {
      _drawMetamorphosis(canvas, s, meta);
    }
  }

  /// A leaf counter and bar below the garden.
  void _drawProgress(Canvas canvas, SnakeGarden s) {
    const t = SnakeGardenGame.tile;
    final o = SnakeGardenGame.gridOrigin;
    final width = SnakeGarden.width * t;
    final top = o.y + SnakeGarden.height * t + 22;
    final bar = Rect.fromLTWH(o.x + 34, top, width - 34, 14);
    _drawSprite(canvas, _leafSprite, Offset(o.x, top - 5), 4);
    final frame = Paint()
      ..color = const Color(0xFF1E3F1C)
      ..isAntiAlias = false;
    canvas.drawRect(bar.inflate(3), frame);
    canvas.drawRect(bar, Paint()..color = const Color(0xFF3E6B33));
    final frac = (s.leavesEaten / s.leavesNeeded).clamp(0.0, 1.0);
    final fill = Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height);
    canvas.drawRect(fill, Paint()..color = const Color(0xFF9BE15D));
    canvas.drawRect(Rect.fromLTWH(fill.left, fill.top, fill.width, 4), Paint()..color = const Color(0xFFD4F7A8));
    // Notches for each leaf.
    final notch = Paint()..color = const Color(0x551E3F1C);
    for (var i = 1; i < s.leavesNeeded; i++) {
      final x = bar.left + bar.width * i / s.leavesNeeded;
      canvas.drawRect(Rect.fromLTWH(x - 1, bar.top, 2, bar.height), notch);
    }
    final label = TextPainter(
      text: TextSpan(
        text: '${s.leavesEaten}/${s.leavesNeeded}',
        style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 11, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(bar.center.dx - label.width / 2, bar.center.dy - label.height / 2));
  }

  /// "Level N / Eat X leaves" in a pixel frame while the level warms up.
  void _drawLevelCard(Canvas canvas, SnakeGarden s, double age) {
    final fade = age < SnakeGardenGame.levelIntroTime ? 1.0 : 1 - (age - SnakeGardenGame.levelIntroTime) / 0.4;
    final pop = Curves.easeOutBack.transform((age / 0.3).clamp(0.0, 1.0));
    canvas.save();
    canvas.translate(0, -40);
    canvas.scale(pop);
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade.clamp(0.0, 1.0)));
    const box = Rect.fromLTWH(-110, -46, 220, 92);
    canvas.drawRect(box.inflate(4), Paint()..color = const Color(0xFF1E3F1C));
    canvas.drawRect(box, Paint()..color = const Color(0xFFF4EBC9));
    canvas.drawRect(Rect.fromLTWH(box.left, box.top, box.width, 6), Paint()..color = const Color(0xFFFFFFFF));
    for (final (text, y, size) in [('LEVEL ${s.level}', -16.0, 30.0), ('Eat ${s.leavesNeeded} leaves', 22.0, 15.0)]) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(color: const Color(0xFF2E5A2B), fontSize: size, fontWeight: FontWeight.w900, letterSpacing: 1.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, y - tp.height / 2));
    }
    canvas.restore();
    canvas.restore();
  }

  List<Vector2> _segmentPositions(SnakeGarden s) {
    final g = game;
    final out = <Vector2>[];
    for (var i = 0; i < s.body.length; i++) {
      final now = SnakeGardenGame.cellCenter(s.body[i]);
      final prevCell = i < g.previousBody.length ? g.previousBody[i] : s.body[i];
      final prev = SnakeGardenGame.cellCenter(prevCell);
      // Don't glide across the screen when wrapping around an edge.
      if (prev.distanceTo(now) > SnakeGardenGame.tile * 1.5) {
        out.add(now);
      } else {
        out.add(prev + (now - prev) * g.tickProgress);
      }
    }
    return out;
  }

  void _drawCaterpillar(Canvas canvas, SnakeGarden s, bool dead) {
    final pos = _segmentPositions(s);
    const r = SnakeGardenGame.tile * 0.45;
    final body = Paint()..color = dead ? const Color(0xFF9E9E9E) : const Color(0xFF5DBB2F);
    final belly = Paint()..color = dead ? const Color(0xFFBDBDBD) : const Color(0xFFB6E86A);
    final spot = Paint()..color = const Color(0xFFFFD447);

    for (var i = pos.length - 1; i >= 1; i--) {
      final wiggle = sin(_time * 10 - i * 0.9) * 1.2;
      final c = pos[i].toOffset().translate(0, wiggle);
      final size = r * (i == pos.length - 1 ? 0.75 : 0.92);
      _pixelBlob(canvas, c, size, body);
      _pixelBlob(canvas, c.translate(-1, -1), size * 0.55, belly);
      if (i.isOdd) canvas.drawRect(Rect.fromCenter(center: c.translate(2, -3), width: 4, height: 4), spot);
    }

    // Head with antennae and eyes facing the way it's going.
    final h = pos.first.toOffset();
    final dir = Offset(s.heading.dx.toDouble(), s.heading.dy.toDouble());
    final side = Offset(-dir.dy, dir.dx);
    final bite = 1 + game.chomp / 0.18 * 0.25;
    _pixelBlob(canvas, h, r * 1.05 * bite, Paint()..color = dead ? const Color(0xFF8A8A8A) : const Color(0xFF3FA32A));
    final stalk = Paint()
      ..color = const Color(0xFF2B1D14)
      ..strokeWidth = 2.5
      ..isAntiAlias = false;
    for (final sgn in const [-1.0, 1.0]) {
      final base = h + dir * 8 + side * (5 * sgn);
      final tip = h + dir * 17 + side * (9 * sgn);
      canvas.drawLine(base, tip, stalk);
      canvas.drawRect(Rect.fromCenter(center: tip, width: 4, height: 4), Paint()..color = const Color(0xFFFF6B8A));
      final eye = h + dir * 4 + side * (5 * sgn);
      canvas.drawRect(Rect.fromCenter(center: eye, width: 5, height: 5), Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawRect(Rect.fromCenter(center: eye + dir * 1.2, width: 2.5, height: 2.5), Paint()..color = const Color(0xFF111111));
    }
  }

  /// A chunky "pixel circle": a plus shape of rectangles.
  void _pixelBlob(Canvas canvas, Offset c, double r, Paint paint) {
    paint.isAntiAlias = false;
    canvas.drawRect(Rect.fromCenter(center: c, width: r * 2, height: r * 1.3), paint);
    canvas.drawRect(Rect.fromCenter(center: c, width: r * 1.3, height: r * 2), paint);
  }

  void _drawMetamorphosis(Canvas canvas, SnakeGarden s, double t) {
    final start = game.butterflyStart;
    if (t < 0.7) {
      // The body shrinks into the head, leaving a cocoon.
      final pos = _segmentPositions(s);
      final pull = (t / 0.7).clamp(0.0, 1.0);
      final paint = Paint()..color = const Color(0xFF5DBB2F);
      for (final p in pos.reversed) {
        final c = p + (start - p) * pull;
        _pixelBlob(canvas, c.toOffset(), SnakeGardenGame.tile * 0.4 * (1 - pull * 0.5), paint);
      }
      return;
    }
    if (t < 1.2) {
      // The cocoon wobbles before it opens.
      final wob = sin(t * 40) * 3;
      final cocoon = Paint()
        ..color = const Color(0xFFC9A66B)
        ..isAntiAlias = false;
      final c = start.toOffset().translate(wob, 0);
      canvas.drawRect(Rect.fromCenter(center: c, width: 16, height: 26), cocoon);
      canvas.drawRect(Rect.fromCenter(center: c, width: 10, height: 30), cocoon);
      for (var y = -9.0; y <= 9; y += 6) {
        canvas.drawRect(Rect.fromCenter(center: c.translate(0, y), width: 16, height: 2), Paint()..color = const Color(0xFF9C7B48));
      }
      return;
    }
    // The butterfly flutters up and away.
    final fly = t - 1.2;
    final pos = start.toOffset().translate(sin(fly * 5) * 30, -fly * 260);
    final flap = 0.35 + 0.65 * sin(fly * 22).abs();
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    for (final sgn in const [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(sgn * flap, 1);
      _drawSprite(canvas, _butterflyWing, const Offset(1, -16), 4);
      canvas.restore();
    }
    canvas.drawRect(const Rect.fromLTWH(-2, -14, 4, 26), Paint()..color = const Color(0xFF2B1D14));
    canvas.restore();

    final banner = TextPainter(
      text: TextSpan(
        text: 'Level ${s.level} complete!',
        style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 26, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    banner.paint(canvas, Offset(-banner.width / 2, -40));
  }
}
