import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Viewport;

import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/dice.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import '../../services/sound.dart';
import 'hartanah_logic.dart';

enum HPhase { waitRoll, rolling, moving, luckShow, decide, afterLand, offer, trading, done }

/// A button drawn on the canvas.
class HButton {
  HButton(this.rect, this.label, this.color, this.onTap, {this.dark = false});
  final Rect rect;
  final String label;
  final Color color;
  final void Function() onTap;
  final bool dark;
}

/// Hartanah Tycoon: buy Malaysian towns, collect rent, build houses and
/// trade. You against three computers for 20 rounds; the richest wins.
class HartanahGame extends FlameGame with TapCallbacks, MiniGame<World> {
  HartanahGame({Random? rng})
      : logic = Hartanah(rng: rng),
        ai = HartanahAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cell = 54;
  static const Offset boardTopLeft = Offset(-189, -284);
  static const double boardSize = cell * 7;

  static const List<Color> playerColors = [Color(0xFFFF6B6B), Color(0xFF4FC3F7), Color(0xFFFFC93C), Color(0xFFB388FF)];
  static const List<Color> groupColors = [
    Color(0xFF8D6E63),
    Color(0xFF26C6DA),
    Color(0xFFEC407A),
    Color(0xFFFF7043),
    Color(0xFF66BB6A),
    Color(0xFF3949AB),
  ];

  /// Pacing for the computers, so every move can be followed.
  static const double aiRollDelay = 1.0;
  static const double aiDecideDelay = 0.9;
  static const double aiBuildDelay = 0.7;
  static const double aiEndDelay = 0.9;
  static const double stepTime = 0.17;

  final Hartanah logic;
  final HartanahAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  HPhase phase = HPhase.waitRoll;
  double phaseTime = 0;

  /// Where each token is drawn; it walks toward the player's real position.
  final List<int> shownPos = List.filled(4, 0);
  int _stepsLeft = 0;
  double _stepTimer = 0;

  LuckCard? card;

  /// A town tapped for details.
  int? selected;

  /// A computer's offer waiting for your answer.
  Trade? offer;

  /// The deal you are putting together.
  int? tradeWant;
  int? tradeGive;
  int tradeCash = 0;
  HPhase _beforeTrade = HPhase.waitRoll;

  List<int> _buildQueue = [];
  bool _planned = false;
  bool _offerChecked = false;
  int finalRank = 0;
  double time = 0;

  @override
  String get scoreKey => 'hartanah';

  @override
  Color backgroundColor() => const Color(0xFF173B33);

  bool get humanTurn => logic.current == 0 && !logic.players[0].out;

  static Rect cellRect(int i) {
    final (col, row) = cellGrid(i);
    return Rect.fromLTWH(boardTopLeft.dx + col * cell, boardTopLeft.dy + row * cell, cell, cell);
  }

  /// Column and row of board space [i] on the 7×7 ring, Start bottom right.
  static (int, int) cellGrid(int i) {
    if (i == 0) return (6, 6);
    if (i < 6) return (6 - i, 6);
    if (i == 6) return (0, 6);
    if (i < 12) return (0, 6 - (i - 6));
    if (i == 12) return (0, 0);
    if (i < 18) return (i - 12, 0);
    if (i == 18) return (6, 0);
    return (6, i - 18);
  }

  static int? cellAt(Offset p) {
    for (var i = 0; i < Hartanah.size; i++) {
      if (cellRect(i).contains(p)) return i;
    }
    return null;
  }

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(HartanahView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    logic.reset();
    shownPos.fillRange(0, 4, 0);
    selected = null;
    offer = null;
    card = null;
    finalRank = 0;
    _startTurn();
  }

  void _setPhase(HPhase p) {
    phase = p;
    phaseTime = 0;
    _updateStatus();
  }

  void _updateStatus() {
    final name = logic.me.name;
    status.value = switch (phase) {
      HPhase.waitRoll => humanTurn ? 'Round ${logic.round}/${Hartanah.maxRounds} · Your turn: roll!' : '$name\'s turn',
      HPhase.rolling || HPhase.moving => humanTurn ? 'Moving…' : '$name is moving…',
      HPhase.luckShow => 'Nasib card!',
      HPhase.decide => humanTurn ? 'Buy ${hartanahBoard[logic.me.pos].name}?' : '$name is deciding…',
      HPhase.afterLand => humanTurn ? (logic.rolledDouble && logic.me.jam == 0 ? 'Doubles! Roll again' : 'Build, trade, or end your turn') : '$name is thinking…',
      HPhase.offer => '${logic.nameOf(offer!.from)} wants to make a deal',
      HPhase.trading => 'Make an offer',
      HPhase.done => 'Game over',
    };
  }

  void _startTurn() {
    _buildQueue = [];
    _planned = false;
    _offerChecked = false;
    if (logic.isOver) {
      _finish();
      return;
    }
    _setPhase(HPhase.waitRoll);
  }

  // ---- Actions ----

  void rollDice() {
    if (phase != HPhase.waitRoll && !(phase == HPhase.afterLand && _canRollAgain)) return;
    selected = null;
    logic.roll();
    sfx(Sfx.dice);
    _setPhase(HPhase.rolling);
  }

  bool get _canRollAgain => logic.rolledDouble && logic.me.jam == 0 && !logic.me.out && logic.doublesInRow > 0;

  void _afterRoll() {
    if (logic.doublesInRow >= 3) {
      logic.sendToJam(logic.current);
      shownPos[logic.current] = logic.me.pos;
      shake(5);
      sfx(Sfx.error);
      _float('Three doubles: jam!', logic.current);
      _setPhase(HPhase.afterLand);
      return;
    }
    final steps = logic.dice.$1 + logic.dice.$2;
    logic.move(steps);
    _stepsLeft = steps;
    _stepTimer = 0;
    _setPhase(HPhase.moving);
  }

  void _arrive() {
    final p = logic.current;
    final cashBefore = logic.me.cash;
    final l = logic.land();
    shownPos[p] = logic.me.pos;
    switch (l.kind) {
      case LandKind.luck:
        card = l.card;
        sfx(Sfx.card);
        _setPhase(HPhase.luckShow);
        return;
      case LandKind.canBuy:
        _setPhase(HPhase.decide);
        return;
      case LandKind.rent:
        sfx(Sfx.coin);
        _float('−\$${l.amount}', p);
        _float('+\$${l.amount}', l.owner!);
        if (p == 0) shake(4);
      case LandKind.tax:
        sfx(Sfx.coin);
        _float('−\$${l.amount}', p);
      case LandKind.flood:
        sfx(Sfx.splash);
        shake(5);
        _float('Banjir!', p);
      case LandKind.start:
      case LandKind.rest:
      case LandKind.jamVisit:
      case LandKind.own:
      case LandKind.cantAfford:
      case LandKind.nothing:
        break;
    }
    if (logic.me.cash > cashBefore) sfx(Sfx.coin);
    _afterLanding();
  }

  void _afterLanding() {
    shownPos[logic.current] = logic.me.pos;
    if (logic.players[0].out || logic.isOver) {
      _finish();
      return;
    }
    if (logic.me.out) {
      _endTurn();
      return;
    }
    _setPhase(HPhase.afterLand);
  }

  void _afterCard() {
    final c = card;
    card = null;
    if (c != null && Hartanah.cardMoves(c) && !logic.me.out) {
      shownPos[logic.current] = logic.me.pos;
      _arrive();
      return;
    }
    _afterLanding();
  }

  void buy() {
    if (phase != HPhase.decide) return;
    logic.buy(logic.current);
    sfx(Sfx.success);
    buzz();
    final r = cellRect(logic.me.pos).center;
    world.add(Burst(at: Vector2(r.dx, r.dy), color: playerColors[logic.current], count: 14, speed: 110));
    _afterLanding();
  }

  void skipBuy() {
    if (phase != HPhase.decide) return;
    logic.log.add('${logic.me.name} passed on ${hartanahBoard[logic.me.pos].name}');
    _afterLanding();
  }

  void build(int i) {
    if (!logic.canBuild(logic.current, i)) return;
    logic.build(logic.current, i);
    sfx(Sfx.place);
    buzz();
    final r = cellRect(i).center;
    world.add(Burst(at: Vector2(r.dx, r.dy), color: const Color(0xFF66BB6A), count: 10, speed: 90));
  }

  void endTurnButton() {
    if (phase != HPhase.afterLand || !humanTurn) return;
    if (_canRollAgain) {
      rollDice();
      return;
    }
    _endTurn();
  }

  void _endTurn() {
    selected = null;
    logic.endTurn();
    for (var p = 0; p < 4; p++) {
      shownPos[p] = logic.players[p].pos;
    }
    _startTurn();
  }

  // ---- Trading ----

  void openTrade() {
    if (!humanTurn || !(phase == HPhase.waitRoll || phase == HPhase.afterLand)) return;
    _beforeTrade = phase;
    tradeWant = null;
    tradeGive = null;
    tradeCash = 0;
    selected = null;
    _setPhase(HPhase.trading);
  }

  void cancelTrade() {
    if (phase != HPhase.trading) return;
    _setPhase(_beforeTrade);
  }

  void adjustCash(int d) {
    tradeCash = (tradeCash + d).clamp(0, logic.players[0].cash ~/ 50 * 50);
  }

  Trade? get draftTrade {
    final w = tradeWant;
    if (w == null) return null;
    final to = logic.owner[w];
    if (to == null || to == 0) return null;
    return Trade(from: 0, to: to, give: [?tradeGive], get: [w], cash: tradeCash);
  }

  void sendOffer() {
    final t = draftTrade;
    if (t == null || !logic.validTrade(t)) return;
    if (ai.accepts(logic, t)) {
      logic.applyTrade(t);
      sfx(Sfx.success);
      _float('Deal!', t.to);
    } else {
      logic.log.add('${logic.nameOf(t.to)} said no to your offer');
      sfx(Sfx.error, volume: 0.5);
      _float('No deal', t.to);
    }
    _setPhase(_beforeTrade);
  }

  void answerOffer(bool yes) {
    final t = offer;
    if (phase != HPhase.offer || t == null) return;
    offer = null;
    if (yes && logic.validTrade(t)) {
      logic.applyTrade(t);
      sfx(Sfx.coin);
    } else {
      logic.log.add('You turned down ${logic.nameOf(t.from)}');
    }
    _setPhase(HPhase.afterLand);
  }

  // ---- Taps ----

  List<HButton> buttons() {
    final b = <HButton>[];
    Rect at(int i, int n) => Rect.fromCenter(center: Offset((i - (n - 1) / 2) * 128, 182), width: 118, height: 44);
    const green = Color(0xFF2E9E6A), grey = Color(0xFF546E7A), gold = Color(0xFFFFC93C), blue = Color(0xFF3F6FB5);
    if (logic.players[0].out || phase == HPhase.done) return b;
    if (humanTurn) {
      switch (phase) {
        case HPhase.waitRoll:
          b.add(HButton(at(0, 2), 'Roll', gold, rollDice, dark: true));
          b.add(HButton(at(1, 2), 'Trade', blue, openTrade));
        case HPhase.decide:
          final price = hartanahBoard[logic.me.pos].price;
          b.add(HButton(at(0, 2), 'Buy \$$price', green, buy));
          b.add(HButton(at(1, 2), 'Skip', grey, skipBuy));
        case HPhase.afterLand:
          b.add(HButton(at(0, 2), 'Trade', blue, openTrade));
          b.add(HButton(at(1, 2), _canRollAgain ? 'Roll again' : 'End turn', gold, endTurnButton, dark: true));
        case HPhase.trading:
          b.add(HButton(at(0, 2), 'Offer', green, sendOffer));
          b.add(HButton(at(1, 2), 'Cancel', grey, cancelTrade));
        default:
          break;
      }
    }
    if (phase == HPhase.offer) {
      b.add(HButton(at(0, 2), 'Accept', green, () => answerOffer(true)));
      b.add(HButton(at(1, 2), 'Decline', grey, () => answerOffer(false)));
    }
    return b;
  }

  /// Extra buttons inside the panel below (build, cash steppers).
  List<HButton> panelButtons() {
    final b = <HButton>[];
    final s = selected;
    if (phase == HPhase.trading) {
      b.add(HButton(Rect.fromCenter(center: const Offset(-110, 330), width: 70, height: 36), '−50', const Color(0xFF546E7A), () => adjustCash(-50)));
      b.add(HButton(Rect.fromCenter(center: const Offset(110, 330), width: 70, height: 36), '+50', const Color(0xFF546E7A), () => adjustCash(50)));
    } else if (s != null && humanTurn && (phase == HPhase.waitRoll || phase == HPhase.afterLand) && logic.canBuild(0, s)) {
      b.add(HButton(Rect.fromCenter(center: const Offset(120, 330), width: 120, height: 38), 'Build \$${Hartanah.buildCost(s)}', const Color(0xFF2E9E6A), () => build(s)));
    }
    return b;
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final p = Offset(v.x, v.y);
    for (final b in [...buttons(), ...panelButtons()]) {
      if (b.rect.inflate(4).contains(p)) {
        buzz();
        sfx(Sfx.click, volume: 0.5);
        b.onTap();
        return;
      }
    }
    if (phase == HPhase.luckShow && humanTurn && phaseTime > 0.4) {
      _afterCard();
      return;
    }
    final i = cellAt(p);
    if (i == null) {
      selected = null;
      return;
    }
    tapSpace(i);
  }

  void tapSpace(int i) {
    if (phase == HPhase.trading) {
      if (!hartanahBoard[i].isTown || !logic.tradeable(i)) {
        sfx(Sfx.error, volume: 0.4);
        return;
      }
      final o = logic.owner[i];
      if (o == 0) {
        tradeGive = tradeGive == i ? null : i;
      } else if (o != null && !logic.players[o].out) {
        tradeWant = tradeWant == i ? null : i;
      }
      return;
    }
    selected = selected == i ? null : i;
  }

  void _float(String text, int p) {
    final at = playerPill(p).center;
    world.add(FloatingText(text, at: Vector2(at.dx, at.dy - 30), color: const Color(0xFFFFFFFF), fontSize: 18, rise: 30, life: 1.6));
  }

  static Rect playerPill(int p) => Rect.fromCenter(center: Offset((p - 1.5) * 100, 125), width: 94, height: 46);

  // ---- Ending ----

  void _finish() {
    if (phase == HPhase.done) return;
    _setPhase(HPhase.done);
    final ranking = logic.ranking;
    finalRank = ranking.indexOf(0) + 1;
    if (logic.players[0].out) {
      addScore(logic.round * 10);
      logic.log.add('You went bankrupt in round ${logic.round}');
      sfx(Sfx.lose);
    } else {
      final bonus = const [300, 120, 40, 0][finalRank - 1];
      addScore(logic.netWorth(0) ~/ 10 + bonus);
      logic.log.add(finalRank == 1 ? 'You are the richest! You win!' : '${logic.nameOf(ranking.first)} wins. You came ${_ordinal(finalRank)}');
      sfx(finalRank == 1 ? Sfx.win : Sfx.lose);
    }
    status.value = finalRank == 1 && !logic.players[0].out ? 'You win!' : 'Game over';
  }

  static String _ordinal(int n) => switch (n) { 1 => '1st', 2 => '2nd', 3 => '3rd', _ => '${n}th' };

  // ---- Clock ----

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (isGameOver.value) return;
    phaseTime += dt;

    switch (phase) {
      case HPhase.waitRoll:
        if (!humanTurn && phaseTime > aiRollDelay) rollDice();
      case HPhase.rolling:
        if (phaseTime > 0.7) _afterRoll();
      case HPhase.moving:
        _stepTimer += dt;
        if (_stepTimer >= stepTime) {
          _stepTimer = 0;
          final p = logic.current;
          shownPos[p] = (shownPos[p] + 1) % Hartanah.size;
          _stepsLeft--;
          sfx(Sfx.tap, volume: 0.3);
          if (_stepsLeft <= 0) {
            phase = HPhase.afterLand; // Placeholder until landing decides.
            _arrive();
          }
        }
      case HPhase.luckShow:
        if (!humanTurn && phaseTime > 2.4 || humanTurn && phaseTime > 4) _afterCard();
      case HPhase.decide:
        if (!humanTurn && phaseTime > aiDecideDelay) {
          ai.wantsToBuy(logic, logic.current) ? buy() : skipBuy();
        }
      case HPhase.afterLand:
        if (!humanTurn) _aiAfterLand();
      case HPhase.offer:
      case HPhase.trading:
        break;
      case HPhase.done:
        if (phaseTime > 3) endGame();
    }
  }

  void _aiAfterLand() {
    final p = logic.current;
    if (phaseTime < aiBuildDelay) return;
    if (!_planned) {
      _planned = true;
      _buildQueue = ai.buildPlan(logic, p);
    }
    if (_buildQueue.isNotEmpty) {
      final i = _buildQueue.removeAt(0);
      if (logic.canBuild(p, i)) build(i);
      phaseTime = 0; // Wait again before the next build.
      return;
    }
    if (!_offerChecked) {
      _offerChecked = true;
      final t = ai.offerFor(logic, p);
      if (t != null && !logic.players[0].out) {
        offer = t;
        sfx(Sfx.ding);
        _setPhase(HPhase.offer);
        return;
      }
    }
    if (phaseTime < aiEndDelay) return;
    if (_canRollAgain) {
      _planned = false;
      _offerChecked = false;
      rollDice();
    } else {
      _endTurn();
    }
  }
}

/// Text wrapped to [width], centred on [center].
void drawWrapped(Canvas canvas, String text, Offset center, double width, {double size = 12, Color color = const Color(0xFFFFFFFF), int maxLines = 2, FontWeight weight = FontWeight.w700}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: weight, height: 1.15)),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: width);
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

class HartanahView extends Component with HasGameReference<HartanahGame> {
  static const Color paper = Color(0xFFF4EBD9);
  static const Color ink = Color(0xFF263238);

  @override
  void render(Canvas canvas) {
    final g = game;
    final t = g.logic;
    const tl = HartanahGame.boardTopLeft;
    const bs = HartanahGame.boardSize;

    // Board.
    final board = Rect.fromLTWH(tl.dx, tl.dy, bs, bs);
    canvas.drawRRect(RRect.fromRectAndRadius(board.inflate(6).shift(const Offset(0, 5)), const Radius.circular(12)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(RRect.fromRectAndRadius(board.inflate(6), const Radius.circular(12)), Paint()..color = const Color(0xFF0F2A24));
    canvas.drawRect(board.deflate(HartanahGame.cell), Paint()..color = const Color(0xFF1F5A4C));

    for (var i = 0; i < Hartanah.size; i++) {
      _space(canvas, i);
    }
    _center(canvas);

    // Tokens.
    for (var p = 0; p < 4; p++) {
      if (t.players[p].out) continue;
      final r = HartanahGame.cellRect(g.shownPos[p]);
      final off = Offset((p % 2 == 0 ? -1 : 1) * 12, (p < 2 ? -1 : 1) * 8 + 8);
      final c = r.center + off;
      final active = p == t.current && g.phase != HPhase.done;
      final bob = active ? sin(g.time * 8) * 2 : 0.0;
      canvas.drawCircle(c.translate(0, 2), 9, Paint()..color = const Color(0x66000000));
      canvas.drawCircle(c.translate(0, -bob), 9, Paint()..color = HartanahGame.playerColors[p]);
      canvas.drawCircle(c.translate(0, -bob), 9, Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.5 : 1.5);
    }

    // Players.
    for (var p = 0; p < 4; p++) {
      _pill(canvas, p);
    }

    _panel(canvas);

    for (final b in [...g.buttons(), ...g.panelButtons()]) {
      final r = RRect.fromRectAndRadius(b.rect, Radius.circular(b.rect.height / 2));
      canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x44000000));
      canvas.drawRRect(r, Paint()..color = b.color);
      drawCenteredText(canvas, b.label, b.rect.center, size: b.rect.height < 40 ? 14 : 17, color: b.dark ? const Color(0xFF3E2723) : const Color(0xFFFFFFFF));
    }
  }

  void _space(Canvas canvas, int i) {
    final g = game;
    final t = g.logic;
    final s = hartanahBoard[i];
    final r = HartanahGame.cellRect(i).deflate(1);
    final corner = i % 6 == 0;
    final picked = g.selected == i || g.tradeWant == i || g.tradeGive == i;
    canvas.drawRect(r, Paint()..color = corner ? const Color(0xFFE8DCC2) : paper);

    if (s.isTown) {
      final band = Rect.fromLTWH(r.left, r.top, r.width, 13);
      canvas.drawRect(band, Paint()..color = HartanahGame.groupColors[s.group]);
      final h = t.houses[i];
      if (h == Hartanah.maxHouses) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: band.center, width: 22, height: 9), const Radius.circular(2)), Paint()..color = const Color(0xFFD32F2F));
      } else {
        for (var k = 0; k < h; k++) {
          canvas.drawRect(Rect.fromCenter(center: Offset(band.left + 10 + k * 12, band.center.dy), width: 8, height: 8), Paint()..color = const Color(0xFF2E7D32));
        }
      }
      drawWrapped(canvas, s.short, Offset(r.center.dx, r.top + 25), r.width - 4, size: 9.5, color: ink, maxLines: 1, weight: FontWeight.w800);
      final o = t.owner[i];
      if (o == null) {
        drawCenteredText(canvas, '\$${s.price}', Offset(r.center.dx, r.top + 40), size: 9, color: const Color(0xFF6D6D6D), weight: FontWeight.w700);
      } else {
        // The owner's colour along the bottom, plus the rent they charge.
        canvas.drawRect(Rect.fromLTWH(r.left, r.bottom - 7, r.width, 7), Paint()..color = HartanahGame.playerColors[o]);
        drawCenteredText(canvas, 'rent ${t.rent(i)}', Offset(r.center.dx, r.top + 39), size: 8, color: const Color(0xFF455A64), weight: FontWeight.w700);
      }
    } else {
      final (label, sub, color) = switch (s.kind) {
        SpaceKind.start => ('START', '+\$${Hartanah.passStart}', const Color(0xFF2E7D32)),
        SpaceKind.luck => ('NASIB', '?', const Color(0xFF8E24AA)),
        SpaceKind.tax => ('CUKAI', '\$${s.price}', const Color(0xFF5D4037)),
        SpaceKind.jam => ('TRAFFIC', 'JAM', const Color(0xFFE65100)),
        SpaceKind.rest => ('R&R', 'rest', const Color(0xFF00796B)),
        SpaceKind.flood => ('BANJIR', 'to jam', const Color(0xFF1565C0)),
        SpaceKind.town => ('', '', ink),
      };
      drawCenteredText(canvas, label, Offset(r.center.dx, r.center.dy - 7), size: corner ? 11 : 10, color: color);
      drawCenteredText(canvas, sub, Offset(r.center.dx, r.center.dy + 9), size: s.kind == SpaceKind.luck ? 14 : 9, color: color, weight: FontWeight.w800);
    }
    if (picked) {
      canvas.drawRect(r.deflate(1), Paint()
        ..color = g.tradeGive == i ? const Color(0xFF2E9E6A) : const Color(0xFFFFB300)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
  }

  void _center(Canvas canvas) {
    final g = game;
    final t = g.logic;
    final inner = Rect.fromLTWH(HartanahGame.boardTopLeft.dx + HartanahGame.cell, HartanahGame.boardTopLeft.dy + HartanahGame.cell, HartanahGame.cell * 5, HartanahGame.cell * 5);
    final c = inner.center;
    drawCenteredText(canvas, 'HARTANAH', Offset(c.dx, inner.top + 22), size: 22, color: const Color(0xFFFFE082));
    drawCenteredText(canvas, 'Round ${min(t.round, Hartanah.maxRounds)} of ${Hartanah.maxRounds}', Offset(c.dx, inner.top + 44), size: 12, color: const Color(0xCCFFFFFF));

    // Dice: tumbling while rolling.
    final rolling = g.phase == HPhase.rolling;
    final rng = Random((g.time * 14).floor());
    final d1 = rolling ? rng.nextInt(6) + 1 : t.dice.$1;
    final d2 = rolling ? rng.nextInt(6) + 1 : t.dice.$2;
    final tilt = rolling ? sin(g.time * 30) * 0.4 : 0.0;
    drawDie(canvas, Offset(c.dx - 28, inner.top + 84), 40, d1, angle: tilt, border: HartanahGame.playerColors[t.current]);
    drawDie(canvas, Offset(c.dx + 28, inner.top + 84), 40, d2, angle: -tilt, border: HartanahGame.playerColors[t.current]);

    // The latest moves, newest at the bottom and brightest.
    final lines = t.log.length > 4 ? t.log.sublist(t.log.length - 4) : t.log;
    for (var k = 0; k < lines.length; k++) {
      final newest = k == lines.length - 1;
      final alpha = newest ? 1.0 : 0.45 + 0.15 * k;
      drawWrapped(canvas, lines[k], Offset(c.dx, inner.top + 140 + k * 34.0), inner.width - 16, size: newest ? 12 : 11, color: Color.fromRGBO(255, 255, 255, alpha), weight: newest ? FontWeight.w800 : FontWeight.w600);
    }

    // A Nasib card on top.
    final card = g.card;
    if (g.phase == HPhase.luckShow && card != null) {
      final pop = Curves.easeOutBack.transform((g.phaseTime / 0.3).clamp(0.0, 1.0));
      final rr = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 240 * pop, height: 150 * pop), const Radius.circular(16));
      canvas.drawRRect(rr.shift(const Offset(0, 5)), Paint()..color = const Color(0x77000000));
      canvas.drawRRect(rr, Paint()..color = const Color(0xFF8E24AA));
      canvas.drawRRect(rr.deflate(6), Paint()
        ..color = const Color(0x66FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      if (pop > 0.8) {
        drawCenteredText(canvas, 'NASIB', c.translate(0, -48), size: 20, color: const Color(0xFFFFE082));
        drawWrapped(canvas, card.text, c.translate(0, 6), 200, size: 15, maxLines: 3, weight: FontWeight.w800);
        drawCenteredText(canvas, '${t.me.name}${g.humanTurn ? ' · tap to continue' : ''}', c.translate(0, 56), size: 11, color: const Color(0xCCFFFFFF));
      }
    }
  }

  void _pill(Canvas canvas, int p) {
    final g = game;
    final t = g.logic;
    final pl = t.players[p];
    final r = HartanahGame.playerPill(p);
    final active = p == t.current && g.phase != HPhase.done && !pl.out;
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(14));
    canvas.drawRRect(rr, Paint()..color = active ? const Color(0x33FFFFFF) : const Color(0x18FFFFFF));
    if (active) {
      canvas.drawRRect(rr, Paint()
        ..color = HartanahGame.playerColors[p]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
    }
    canvas.drawCircle(Offset(r.left + 14, r.top + 14), 6, Paint()..color = HartanahGame.playerColors[p]);
    drawCenteredText(canvas, pl.name, Offset(r.center.dx + 6, r.top + 14), size: 13, color: pl.out ? const Color(0x66FFFFFF) : const Color(0xFFFFFFFF));
    drawCenteredText(canvas, pl.out ? 'OUT' : '\$${pl.cash}', Offset(r.center.dx, r.top + 33), size: 14, color: pl.out ? const Color(0xFFFF8A80) : const Color(0xFFFFE082));
    if (pl.jam > 0) drawCenteredText(canvas, 'JAM', Offset(r.right - 14, r.top + 14), size: 9, color: const Color(0xFFFFAB91));
  }

  /// The panel under the buttons: town details, the trade builder or an offer.
  void _panel(Canvas canvas) {
    final g = game;
    final t = g.logic;
    const area = Rect.fromLTRB(-196, 214, 196, 360);
    canvas.drawRRect(RRect.fromRectAndRadius(area, const Radius.circular(16)), Paint()..color = const Color(0x22000000));

    if (g.phase == HPhase.offer && g.offer != null) {
      final o = g.offer!;
      final town = hartanahBoard[o.get.first];
      drawCenteredText(canvas, '${t.nameOf(o.from)} offers', const Offset(0, 240), size: 16, color: HartanahGame.playerColors[o.from]);
      drawCenteredText(canvas, '\$${o.cash} for your ${town.name}', const Offset(0, 268), size: 18);
      drawWrapped(canvas, 'It would complete their colour set, so they could build there.', const Offset(0, 305), 340, size: 12, color: const Color(0xAAFFFFFF));
      return;
    }

    if (g.phase == HPhase.trading) {
      final want = g.tradeWant, give = g.tradeGive;
      drawWrapped(canvas, 'Tap a town you want (yellow), and one of yours to give (green) if you like.', const Offset(0, 234), 360, size: 12, color: const Color(0xCCFFFFFF));
      final who = want == null ? null : t.owner[want];
      drawCenteredText(canvas, want == null ? 'You get: ?' : 'You get: ${hartanahBoard[want].name} from ${t.nameOf(who!)}', const Offset(0, 268), size: 14, color: const Color(0xFFFFE082));
      drawCenteredText(canvas, 'You give: ${[if (give != null) hartanahBoard[give].name, if (g.tradeCash > 0) '\$${g.tradeCash}'].join(' + ').ifEmpty('nothing yet')}', const Offset(0, 296), size: 14, color: const Color(0xFFB9F6CA));
      drawCenteredText(canvas, 'Cash \$${g.tradeCash}', const Offset(0, 330), size: 16);
      return;
    }

    final s = g.selected;
    if (s != null && hartanahBoard[s].isTown) {
      final sp = hartanahBoard[s];
      final o = t.owner[s];
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-184, 226, 10, 120), const Radius.circular(4)), Paint()..color = HartanahGame.groupColors[sp.group]);
      _left(canvas, sp.name, const Offset(-166, 244), 18);
      _left(canvas, 'Price \$${sp.price}  ·  House \$${Hartanah.buildCost(s)}', const Offset(-166, 270), 12, color: const Color(0xCCFFFFFF));
      final base = max(4, sp.price ~/ 10);
      _left(canvas, 'Rent \$$base · set \$${base * 2} · houses ${[5, 12, 25].map((m) => base * m).join('/')} · tower ${base * 40}', const Offset(-166, 292), 11, color: const Color(0xAAFFFFFF));
      _left(canvas, o == null ? 'For sale' : 'Owner: ${t.nameOf(o)}${t.houses[s] > 0 ? ' · ${t.houses[s] == Hartanah.maxHouses ? 'tower' : '${t.houses[s]} house${t.houses[s] == 1 ? '' : 's'}'}' : ''}', const Offset(-166, 318), 13,
          color: o == null ? const Color(0xFFB9F6CA) : HartanahGame.playerColors[o]);
      return;
    }

    if (g.phase == HPhase.done) {
      final rank = t.ranking;
      for (var k = 0; k < rank.length; k++) {
        final p = rank[k];
        drawCenteredText(canvas, '${k + 1}. ${t.nameOf(p)}  ${t.players[p].out ? 'bankrupt' : '\$${t.netWorth(p)}'}', Offset(0, 240 + k * 28.0), size: 16, color: HartanahGame.playerColors[p]);
      }
      return;
    }

    // Default: what you own.
    final mine = t.townsOf(0);
    drawCenteredText(canvas, 'Your towns (${mine.length}) · worth \$${t.netWorth(0)}', const Offset(0, 236), size: 13, color: const Color(0xCCFFFFFF));
    if (mine.isEmpty) {
      drawWrapped(canvas, 'Land on a town to buy it. Own a whole colour set to double its rent and build houses.', const Offset(0, 290), 340, size: 12, color: const Color(0x99FFFFFF), maxLines: 3);
    } else {
      for (var k = 0; k < mine.length && k < 12; k++) {
        final i = mine[k];
        final at = Offset(-150 + (k % 4) * 100.0, 266 + (k ~/ 4) * 28.0);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 92, height: 22), const Radius.circular(6)), Paint()..color = HartanahGame.groupColors[hartanahBoard[i].group]);
        drawCenteredText(canvas, hartanahBoard[i].short, at, size: 11);
      }
      drawCenteredText(canvas, 'Tap any town on the board for details', const Offset(0, 350), size: 10, color: const Color(0x88FFFFFF), weight: FontWeight.w600);
    }
  }

  void _left(Canvas canvas, String text, Offset at, double size, {Color color = const Color(0xFFFFFFFF)}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 350);
    tp.paint(canvas, at - Offset(0, tp.height / 2));
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
