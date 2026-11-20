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
import 'big_two_logic.dart';

enum B2Phase { playing, roundOver }

/// Big Two (Cap Sa): you against three computers. Beat the cards on the
/// table or pass; first to empty their hand wins the round. Three rounds.
class BigTwoGame extends FlameGame with TapCallbacks, MiniGame<World> {
  BigTwoGame({Random? rng})
      : logic = BigTwo(rng: rng),
        ai = BigTwoAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const int rounds = 3;
  static const double cardW = 54, cardH = 78;
  static const double handY = 270;
  static const Offset tableAt = Offset(0, -80);
  static const List<Offset> seats = [Offset(0, handY), Offset(-168, -80), Offset(0, -262), Offset(168, -80)];
  static const double thinkTime = 1.2;
  static const double flyTime = 0.45;

  static const List<String> buttonLabels = ['Play', 'Pass', 'Hint', 'Sort'];
  static Rect buttonAt(int i) => Rect.fromCenter(center: Offset((i - 1.5) * 96.0, 166), width: 88, height: 42);

  final BigTwo logic;
  final BigTwoAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  B2Phase phase = B2Phase.playing;
  double phaseTime = 0;
  final Set<int> selected = {};
  bool sortBySuit = false;
  double _aiTimer = 0;

  /// Seconds since the cards on the table were played (they fly in).
  double tableAge = 9;

  /// "Pass" bubbles: who, and when.
  final Map<int, double> passedAt = {};
  String lastMove = '';
  double lastMoveAge = 9;
  String? warning;
  double warningAge = 9;
  double time = 0;

  @override
  String get scoreKey => 'big_two';

  @override
  Color backgroundColor() => const Color(0xFF0D4F3C);

  bool get yourTurn => phase == B2Phase.playing && logic.current == 0 && logic.winner == null && tableAge > flyTime;

  /// Your hand in display order.
  List<int> get hand {
    final h = List.of(logic.hands[0]);
    if (sortBySuit) h.sort((a, b) => suitOf(a) != suitOf(b) ? suitOf(a).compareTo(suitOf(b)) : a.compareTo(b));
    return h;
  }

  List<Offset> handPositions() {
    final n = logic.hands[0].length;
    if (n == 0) return [];
    final spacing = n == 1 ? 0.0 : min(30.0, (400 - cardW) / (n - 1));
    final left = -(n - 1) * spacing / 2;
    final h = hand;
    return [for (var i = 0; i < n; i++) Offset(left + i * spacing, handY - (selected.contains(h[i]) ? 18 : 0))];
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(BigTwoView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    logic.totals.fillRange(0, BigTwo.players, 0);
    logic.winner = null;
    logic.round = 0;
    _newRound();
  }

  void _newRound() {
    logic.deal();
    selected.clear();
    passedAt.clear();
    tableAge = 9;
    _aiTimer = 0;
    phase = B2Phase.playing;
    phaseTime = 0;
    _log(logic.mustPlayLowest ? '${logic.names[logic.current]} ${logic.current == 0 ? 'have' : 'has'} 3♦ and starts' : '${logic.names[logic.current]} won last round and starts');
    sfx(Sfx.shuffle);
    _status();
  }

  void _log(String s) {
    lastMove = s;
    lastMoveAge = 0;
  }

  void _status() {
    if (phase == B2Phase.roundOver) return;
    final t = logic.table;
    if (logic.current == 0) {
      status.value = logic.mustPlayLowest
          ? 'Round ${logic.round}/$rounds · Your lead: include 3♦'
          : (t == null ? 'Round ${logic.round}/$rounds · Your lead: play anything' : 'Beat ${t.label}, or pass');
    } else {
      status.value = '${logic.names[logic.current]} is thinking…';
    }
  }

  void _warn(String w) {
    warning = w;
    warningAge = 0;
    sfx(Sfx.error, volume: 0.4);
    buzz();
  }

  // ---- Input ----

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final p = Offset(v.x, v.y);
    for (var i = 0; i < buttonLabels.length; i++) {
      if (buttonAt(i).inflate(4).contains(p)) {
        press(i);
        return;
      }
    }
    // Cards: the rightmost card on top wins.
    final pos = handPositions();
    final h = hand;
    for (var i = pos.length - 1; i >= 0; i--) {
      final r = Rect.fromCenter(center: pos[i], width: cardW, height: cardH);
      if (r.contains(p)) {
        toggle(h[i]);
        return;
      }
    }
  }

  void toggle(int card) {
    if (!selected.remove(card)) selected.add(card);
    sfx(Sfx.click, volume: 0.4);
  }

  void press(int i) {
    switch (i) {
      case 0:
        playSelected();
      case 1:
        passTurn();
      case 2:
        hint();
      case 3:
        sortBySuit = !sortBySuit;
        sfx(Sfx.shuffle, volume: 0.4);
    }
  }

  void playSelected() {
    if (!yourTurn) return;
    final err = logic.problem(0, selected.toList());
    if (err != null) {
      _warn(err);
      return;
    }
    _play(0, selected.toList());
    selected.clear();
  }

  void passTurn() {
    if (!yourTurn) return;
    if (!logic.canPass(0)) {
      _warn('You lead, so you have to play');
      return;
    }
    _pass(0);
  }

  void hint() {
    if (!yourTurn) return;
    final pick = ai.choose(logic, 0);
    selected.clear();
    if (pick == null) {
      _warn('Nothing beats it. Pass!');
      return;
    }
    selected.addAll(pick);
    sfx(Sfx.powerup, volume: 0.4);
  }

  // ---- Turns ----

  void _play(int p, List<int> cards) {
    final c = logic.play(p, cards);
    tableAge = 0;
    passedAt.remove(p);
    _log('${logic.names[p]} played ${c.label}');
    sfx(c.isFive ? Sfx.success : Sfx.card);
    if (c.isFive) shake(3);
    buzz();
    if (logic.hands[p].length == 1 && logic.winner == null) {
      world.add(FloatingText('${logic.names[p]}: last card!', at: Vector2(seats[p].dx, seats[p].dy - (p == 0 ? 120 : 50)), color: const Color(0xFFFFD447), fontSize: 18, rise: 30, life: 1.6));
    }
    if (logic.winner != null) {
      _endRound();
      return;
    }
    _aiTimer = 0;
    _status();
  }

  void _pass(int p) {
    final hadTable = logic.tableBy;
    logic.pass(p);
    passedAt[p] = time;
    sfx(Sfx.tap, volume: 0.4);
    if (logic.table == null && hadTable != null) {
      _log('Everyone passed. ${logic.names[hadTable]} ${hadTable == 0 ? 'lead' : 'leads'} again');
      passedAt.clear();
    } else {
      _log('${logic.names[p]} passed');
    }
    _aiTimer = 0;
    _status();
  }

  void _endRound() {
    final w = logic.winner!;
    phase = B2Phase.roundOver;
    phaseTime = 0;
    final pen = logic.lastPenalty;
    final total = pen.fold(0, (a, b) => a + b);
    if (w == 0) {
      final pts = 100 + total * 10;
      addScore(pts);
      sfx(Sfx.win);
      world.add(Burst(at: Vector2(tableAt.dx, tableAt.dy), color: const Color(0xFFFFD447), count: 40, speed: 240));
      status.value = 'You win round ${logic.round}! +$pts';
    } else {
      addScore((13 - logic.hands[0].length) * 3);
      sfx(Sfx.lose);
      status.value = '${logic.names[w]} wins round ${logic.round}';
    }
    _log('${logic.names[w]} ${w == 0 ? 'go' : 'goes'} out and ${w == 0 ? 'win' : 'wins'} $total points');
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    tableAge += dt;
    lastMoveAge += dt;
    warningAge += dt;
    if (isGameOver.value) return;
    phaseTime += dt;

    if (phase == B2Phase.roundOver) {
      if (phaseTime > 4.0) {
        if (logic.round >= rounds) {
          endGame();
        } else {
          _newRound();
        }
      }
      return;
    }
    if (logic.current == 0 || tableAge < flyTime) return;
    _aiTimer += dt;
    if (_aiTimer < thinkTime) return;
    _aiTimer = 0;
    final p = logic.current;
    final pick = ai.choose(logic, p);
    if (pick == null && logic.canPass(p)) {
      _pass(p);
    } else {
      _play(p, pick ?? [logic.hands[p].first]);
    }
  }
}

/// Draws a playing card face centred on [c].
void drawPlayingCard(Canvas canvas, Offset c, int card, double w, double h, {bool raised = false, bool dim = false}) {
  final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w, height: h), Radius.circular(w * 0.12));
  canvas.drawRRect(r.shift(const Offset(1.5, 3)), Paint()..color = const Color(0x55000000));
  canvas.drawRRect(r, Paint()..color = dim ? const Color(0xFFD6D6D6) : const Color(0xFFFFFFFF));
  if (raised) {
    canvas.drawRRect(r, Paint()
      ..color = const Color(0xFFFFB300)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
  } else {
    canvas.drawRRect(r, Paint()
      ..color = const Color(0x33000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
  }
  final red = suitOf(card) == 0 || suitOf(card) == 2;
  final col = red ? const Color(0xFFD32F2F) : const Color(0xFF212121);
  final rank = rankNames[rankOf(card)];
  final suit = suitSymbols[suitOf(card)];
  final tl = Offset(c.dx - w / 2 + w * 0.2, c.dy - h / 2 + h * 0.15);
  drawCenteredText(canvas, rank, tl, size: w * 0.3, color: col);
  drawCenteredText(canvas, suit, tl.translate(0, h * 0.2), size: w * 0.26, color: col);
  drawCenteredText(canvas, suit, c.translate(w * 0.08, h * 0.12), size: w * 0.55, color: col);
}

void drawCardBack(Canvas canvas, Offset c, double w, double h) {
  final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w, height: h), Radius.circular(w * 0.14));
  canvas.drawRRect(r, Paint()..color = const Color(0xFFB71C1C));
  canvas.drawRRect(r.deflate(3), Paint()
    ..color = const Color(0x66FFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5);
}

class BigTwoView extends Component with HasGameReference<BigTwoGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    final t = g.logic;

    // Felt table.
    canvas.drawOval(Rect.fromCenter(center: BigTwoGame.tableAt, width: 300, height: 220), Paint()..color = const Color(0xFF136B52));
    canvas.drawOval(Rect.fromCenter(center: BigTwoGame.tableAt, width: 300, height: 220), Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    for (var p = 1; p < BigTwo.players; p++) {
      _opponent(canvas, p);
    }

    // Cards on the table, flying in from whoever played them.
    final combo = t.table;
    if (combo != null && t.tableBy != null) {
      final f = Curves.easeOutCubic.transform((g.tableAge / BigTwoGame.flyTime).clamp(0.0, 1.0));
      final from = BigTwoGame.seats[t.tableBy!];
      final n = combo.cards.length;
      for (var i = 0; i < n; i++) {
        final target = BigTwoGame.tableAt.translate((i - (n - 1) / 2) * 34.0, 6);
        drawPlayingCard(canvas, Offset.lerp(from, target, f)!, combo.cards[i], 46, 66);
      }
      if (f >= 1) {
        drawCenteredText(canvas, '${t.names[t.tableBy!]}: ${combo.label}', BigTwoGame.tableAt.translate(0, -58), size: 13, color: const Color(0xFFFFE082));
      }
    } else if (t.winner == null) {
      drawCenteredText(canvas, '${t.names[t.current]} ${t.current == 0 ? 'lead' : 'leads'}', BigTwoGame.tableAt, size: 16, color: const Color(0x99FFFFFF));
    }

    // The last move, always on show.
    if (g.lastMove.isNotEmpty) {
      final fresh = (1 - g.lastMoveAge / 0.6).clamp(0.0, 1.0);
      final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 118), width: 380, height: 28), const Radius.circular(14));
      canvas.drawRRect(pill, Paint()..color = Color.lerp(const Color(0x55000000), const Color(0xCC3E2723), fresh)!);
      drawCenteredText(canvas, g.lastMove, const Offset(0, 118), size: 13, weight: FontWeight.w800);
    }

    // Buttons.
    for (var i = 0; i < BigTwoGame.buttonLabels.length; i++) {
      final r = BigTwoGame.buttonAt(i);
      final enabled = i == 3 || (g.yourTurn && (i != 1 || t.canPass(0)) && (i != 0 || g.selected.isNotEmpty));
      final color = switch (i) { 0 => const Color(0xFF2E9E6A), 1 => const Color(0xFF546E7A), 2 => const Color(0xFF3F6FB5), _ => const Color(0xFF6D4C41) };
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(21));
      canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x44000000));
      canvas.drawRRect(rr, Paint()..color = color.withValues(alpha: enabled ? 1 : 0.35));
      drawCenteredText(canvas, i == 3 ? (g.sortBySuit ? 'By rank' : 'By suit') : BigTwoGame.buttonLabels[i], r.center, size: 15);
    }

    // Your hand.
    final pos = g.handPositions();
    final h = g.hand;
    for (var i = 0; i < pos.length; i++) {
      drawPlayingCard(canvas, pos[i], h[i], BigTwoGame.cardW, BigTwoGame.cardH, raised: g.selected.contains(h[i]));
    }
    final you = t.current == 0 && t.winner == null;
    drawCenteredText(canvas, you ? 'Your turn' : 'You · ${t.hands[0].length} cards', const Offset(0, BigTwoGame.handY + 58), size: 13, color: you ? const Color(0xFFFFD447) : const Color(0xAAFFFFFF));
    if (g.passedAt.containsKey(0)) _bubble(canvas, const Offset(0, BigTwoGame.handY - 70), 'Pass');

    // A warning when a play isn't allowed.
    final w = g.warning;
    if (w != null && g.warningAge < 1.8) {
      drawBanner(canvas, w, const Offset(0, 40), fill: const Color(0xEE7F1D1D), color: const Color(0xFFFFFFFF));
    }

    if (g.phase == B2Phase.roundOver) _scores(canvas);
  }

  void _opponent(Canvas canvas, int p) {
    final g = game;
    final t = g.logic;
    final seat = BigTwoGame.seats[p];
    final n = t.hands[p].length;
    final shown = min(n, 13);
    final vertical = p != 2;
    for (var k = 0; k < shown; k++) {
      final off = (k - (shown - 1) / 2) * (vertical ? 7.0 : 12.0);
      final at = vertical ? seat.translate(0, off) : seat.translate(off, 0);
      drawCardBack(canvas, at, vertical ? 46 : 32, vertical ? 32 : 46);
    }
    final active = t.current == p && t.winner == null;
    final labelAt = p == 2 ? seat.translate(0, 42) : seat.translate(0, 66);
    final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: labelAt, width: 90, height: 24), const Radius.circular(12));
    canvas.drawRRect(pill, Paint()..color = active ? const Color(0xFFFFD447) : const Color(0x55000000));
    drawCenteredText(canvas, '${t.names[p]} · $n', labelAt, size: 13, color: active ? const Color(0xFF3E2723) : const Color(0xFFFFFFFF));
    if (n == 1) drawCenteredText(canvas, 'LAST CARD', labelAt.translate(0, 18), size: 10, color: const Color(0xFFFF8A80));
    if (g.passedAt.containsKey(p)) _bubble(canvas, p == 2 ? seat.translate(70, 0) : seat.translate(0, -60), 'Pass');
  }

  void _bubble(Canvas canvas, Offset at, String text) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 60, height: 26), const Radius.circular(13));
    canvas.drawRRect(r, Paint()..color = const Color(0xEEFFFFFF));
    drawCenteredText(canvas, text, at, size: 13, color: const Color(0xFF37474F));
  }

  void _scores(Canvas canvas) {
    final g = game;
    final t = g.logic;
    final box = RRect.fromRectAndRadius(Rect.fromCenter(center: BigTwoGame.tableAt, width: 300, height: 200), const Radius.circular(18));
    canvas.drawRRect(box, Paint()..color = const Color(0xEE0B3D2E));
    drawCenteredText(canvas, '${t.names[t.winner!]} ${t.winner == 0 ? 'win' : 'wins'} round ${t.round}!', BigTwoGame.tableAt.translate(0, -72), size: 20, color: const Color(0xFFFFD447));
    for (var p = 0; p < BigTwo.players; p++) {
      final y = -36 + p * 28.0;
      final left = t.hands[p].length;
      drawCenteredText(canvas, '${t.names[p]}: ${p == t.winner ? 'out!' : '$left left · −${t.lastPenalty[p]}'}   total ${t.totals[p]}', BigTwoGame.tableAt.translate(0, y), size: 14);
    }
    drawCenteredText(canvas, t.round >= BigTwoGame.rounds ? 'Last round' : 'Next round soon…', BigTwoGame.tableAt.translate(0, 84), size: 12, color: const Color(0xAAFFFFFF));
  }
}
