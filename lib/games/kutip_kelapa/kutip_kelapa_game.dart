import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'kelapa_bot.dart';
import 'kelapa_cards.dart';
import 'kelapa_logic.dart';

enum KScreen { setup, pass, play, summary }

/// Kutip Kelapa: pick coconuts or climb down. Pick the same number twice and
/// you fall. A pass-the-phone game for 2–6 friends and computer players.
class KutipKelapaGame extends FlameGame with TapCallbacks, MiniGame<World> {
  KutipKelapaGame({Random? rng}) : _rng = rng ?? Random();

  static final Vector2 viewSize = Vector2(420, 760);
  static const int maxSeats = 6;

  static const List<Color> seatColors = [
    Color(0xFFE53935),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFFDD835),
    Color(0xFF8E24AA),
    Color(0xFFFF7043),
  ];

  /// Pause between automatic steps, in seconds.
  static const double dealPause = 0.5;
  static const double botPause = 0.8;
  static const double friendPause = 0.25;

  /// How long the pass screen and round summary ignore taps, so a quick
  /// extra tap from the last player can't skip them.
  static const double inputLock = 0.5;

  // Setup layout.
  static const Rect minusButton = Rect.fromLTWH(-150, -235, 64, 64);
  static const Rect plusButton = Rect.fromLTWH(86, -235, 64, 64);
  static Rect seatChip(int i) => Rect.fromLTWH(i.isEven ? -190 : 10, -130 + (i ~/ 2) * 76.0, 180, 62);
  static const Rect startButton = Rect.fromLTWH(-110, 130, 220, 64);

  // Table layout.
  static Rect seatRow(int i) => Rect.fromLTWH(-200, -10 + i * 42.0, 400, 38);
  static const Rect petikButton = Rect.fromLTWH(-195, 265, 185, 68);
  static const Rect turunButton = Rect.fromLTWH(10, 265, 185, 68);
  static const Rect readyButton = Rect.fromLTWH(-100, 150, 200, 64);

  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  KScreen screen = KScreen.setup;
  int playerCount = 3;
  final List<bool> isFriend = [true, false, false, false, false, false];
  KutipKelapa? match;
  List<KelapaBot?> bots = [];

  /// The friend who last had the phone, and the one it should go to next.
  int? _lastFriend;
  int passTo = 0;
  double _wait = 0;

  /// Time since the pass screen or summary appeared.
  double _screenAge = 0;

  /// Each seat's score for the round just finished, for the summary.
  List<int> lastRoundScores = [];

  @override
  String get scoreKey => 'kutip_kelapa';

  @override
  Color backgroundColor() => const Color(0xFF2E3B1F);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(KelapaView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    screen = KScreen.setup;
    match = null;
    bots = [];
    _lastFriend = null;
    _wait = 0;
    _updateStatus();
  }

  String nameOf(int i) => 'Player ${i + 1}';

  int get friendCount => [for (var i = 0; i < playerCount; i++) if (isFriend[i]) i].length;

  // ---- Setup ----

  void changePlayers(int delta) {
    if (screen != KScreen.setup) return;
    playerCount = (playerCount + delta).clamp(2, maxSeats);
    if (friendCount == 0) isFriend[0] = true;
    sfx(Sfx.click, volume: 0.5);
  }

  void toggleSeat(int i) {
    if (screen != KScreen.setup || i < 0 || i >= playerCount) return;
    if (isFriend[i] && friendCount == 1) return;
    isFriend[i] = !isFriend[i];
    sfx(Sfx.select, volume: 0.5);
  }

  void startMatch() {
    if (screen != KScreen.setup) return;
    match = KutipKelapa(players: playerCount, rng: _rng);
    var style = 0;
    bots = [
      for (var i = 0; i < playerCount; i++)
        isFriend[i] ? null : KelapaBot(BotStyle.values[style++ % BotStyle.values.length], rng: Random(_rng.nextInt(1 << 30))),
    ];
    _lastFriend = null;
    screen = KScreen.play;
    _wait = 0.4;
    sfx(Sfx.shuffle);
    _updateStatus();
  }

  // ---- Friend actions ----

  /// True when friend [who] may act right now (it's their move and they have
  /// the phone).
  bool _friendCanAct(int who) =>
      screen == KScreen.play && !isGameOver.value && !paused && _wait <= 0 && isFriend[who] && (friendCount < 2 || _lastFriend == who);

  void petik() {
    final m = match;
    if (m == null || m.phase == KPhase.chooseTarget) return;
    final canHit = m.phase == KPhase.turn || m.forcedSeat != null;
    if (!canHit || !_friendCanAct(m.actor)) return;
    _lastFriend = m.actor;
    final d = _doHit();
    // Give a fall or a win time to show before the phone moves on.
    _wait = d.outcome == DrawOutcome.bust || d.outcome == DrawOutcome.seven ? botPause : friendPause;
  }

  void turun() {
    final m = match;
    if (m == null || !m.canStay || !_friendCanAct(m.actor)) return;
    _lastFriend = m.actor;
    _doStay();
    _wait = friendPause;
  }

  void pickTarget(int seat) {
    final m = match;
    if (m == null || m.phase != KPhase.chooseTarget || !_friendCanAct(m.chooser!)) return;
    if (!m.targetChoices.contains(seat)) return;
    _lastFriend = m.chooser;
    _doPick(seat);
    _wait = friendPause;
  }

  void passReady() {
    if (screen != KScreen.pass || _screenAge < inputLock) return;
    _lastFriend = passTo;
    screen = KScreen.play;
    sfx(Sfx.tap, volume: 0.5);
    _updateStatus();
  }

  void continueRound() {
    final m = match;
    if (screen != KScreen.summary || m == null || _screenAge < inputLock) return;
    if (m.phase == KPhase.gameOver) {
      endGame();
      return;
    }
    m.nextRound();
    screen = KScreen.play;
    _wait = 0.4;
    sfx(Sfx.shuffle, volume: 0.6);
    _updateStatus();
  }

  // ---- Steps ----

  KDraw _doHit() {
    final m = match!;
    final d = m.hit();
    _feedback(d);
    _updateStatus();
    return d;
  }

  void _doStay() {
    final m = match!;
    final who = m.actor;
    m.stay();
    sfx(Sfx.slide, volume: 0.6);
    world.add(FloatingText('Turun! ${m.seats[who].roundScore}', at: Vector2(0, -150), color: seatColors[who], fontSize: 24));
    _updateStatus();
  }

  void _doPick(int seat) {
    final m = match!;
    final card = m.pendingAction;
    m.chooseTarget(seat);
    final at = Vector2(0, seatRow(seat).center.dy);
    switch (card?.kind) {
      case CardKind.hujan:
        sfx(Sfx.rain, volume: 0.7);
        world.add(FloatingText('Hujan! ${nameOf(seat)} stops', at: at, color: const Color(0xFF90CAF9)));
      case CardKind.ribut:
        sfx(Sfx.wind, volume: 0.7);
        world.add(FloatingText('Ribut! ${nameOf(seat)} picks 3', at: at, color: const Color(0xFFFFCC80)));
      case CardKind.tangga:
        sfx(Sfx.powerup, volume: 0.6);
        world.add(FloatingText('Tangga for ${nameOf(seat)}', at: at, color: const Color(0xFFA5D6A7)));
      default:
        break;
    }
    _updateStatus();
  }

  void _feedback(KDraw d) {
    final at = Vector2(0, -150);
    switch (d.outcome) {
      case DrawOutcome.bust:
        sfx(Sfx.crash);
        shake(10);
        buzz(heavy: true);
        world.add(FloatingText('Jatuh!', at: at, color: const Color(0xFFFF6B6B), fontSize: 34));
      case DrawOutcome.seven:
        sfx(Sfx.cheer);
        world.add(FloatingText('Panjat Juara! +15', at: at, color: const Color(0xFFFFD447), fontSize: 30, life: 1.6));
        world.add(Burst(at: at, color: const Color(0xFFFFD447), count: 30, speed: 220));
      case DrawOutcome.saved:
        sfx(Sfx.powerup);
        world.add(FloatingText('Tangga saves you!', at: at, color: const Color(0xFFA5D6A7), fontSize: 26));
      case DrawOutcome.tanggaKept:
        sfx(Sfx.ding, volume: 0.6);
      case DrawOutcome.action:
        if (d.card.kind == CardKind.hujan) sfx(Sfx.rain, volume: 0.5);
        if (d.card.kind == CardKind.ribut) sfx(Sfx.wind, volume: 0.5);
        if (d.card.kind == CardKind.tangga) sfx(Sfx.ding, volume: 0.5);
      case DrawOutcome.added:
      case DrawOutcome.discarded:
        sfx(Sfx.card, volume: 0.6);
    }
  }

  void _toSummary() {
    final m = match!;
    lastRoundScores = [for (final s in m.seats) s.roundScore];
    screen = KScreen.summary;
    _screenAge = 0;
    if (m.phase == KPhase.gameOver) {
      final best = [for (var i = 0; i < m.players; i++) if (isFriend[i]) m.seats[i].total].reduce(max);
      addScore(best - score.value);
      sfx(m.winners.any((w) => isFriend[w]) ? Sfx.win : Sfx.lose);
    } else {
      sfx(Sfx.success, volume: 0.6);
    }
    _updateStatus();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _screenAge += dt;
    final m = match;
    if (m == null || screen != KScreen.play || isGameOver.value) return;
    if (_wait > 0) {
      _wait -= dt;
      return;
    }
    if (m.phase == KPhase.roundOver || m.phase == KPhase.gameOver) {
      _toSummary();
      return;
    }
    final who = m.phase == KPhase.chooseTarget ? m.chooser! : m.actor;
    if (isFriend[who]) {
      if (m.phase == KPhase.dealing && m.forcedSeat == null) {
        _doHit();
        _wait = dealPause;
        return;
      }
      if (friendCount >= 2 && _lastFriend != who) {
        passTo = who;
        screen = KScreen.pass;
        _screenAge = 0;
        sfx(Sfx.whoosh, volume: 0.5);
        _updateStatus();
      }
      return;
    }
    final bot = bots[who]!;
    if (m.phase == KPhase.chooseTarget) {
      _doPick(bot.pickTarget(m, who));
    } else if (m.mustHit || bot.wantsHit(m, who)) {
      _doHit();
    } else {
      _doStay();
    }
    _wait = m.phase == KPhase.dealing ? dealPause : botPause;
  }

  void _updateStatus() {
    final m = match;
    status.value = switch (screen) {
      KScreen.setup => 'Choose the players',
      KScreen.pass => 'Pass the phone to ${nameOf(passTo)}',
      KScreen.summary => m!.phase == KPhase.gameOver ? '${m.winners.map(nameOf).join(' & ')} ${m.winners.length > 1 ? 'win' : 'wins'}!' : 'Round ${m.round} done',
      KScreen.play => _playStatus(m!),
    };
  }

  String _playStatus(KutipKelapa m) {
    if (m.phase == KPhase.chooseTarget) return '${nameOf(m.chooser!)}: pick a player';
    if (m.forcedSeat != null) return '${nameOf(m.forcedSeat!)} must pick ${m.forcedLeft} more';
    if (m.phase == KPhase.dealing) return 'Round ${m.round} · dealing';
    return "Round ${m.round} · ${nameOf(m.actor)}'s turn";
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (paused) return;
    final v = camera.globalToLocal(event.canvasPosition);
    final p = Offset(v.x, v.y);
    switch (screen) {
      case KScreen.setup:
        if (minusButton.contains(p)) changePlayers(-1);
        if (plusButton.contains(p)) changePlayers(1);
        for (var i = 0; i < playerCount; i++) {
          if (seatChip(i).contains(p)) toggleSeat(i);
        }
        if (startButton.contains(p)) startMatch();
      case KScreen.pass:
        if (readyButton.contains(p)) passReady();
      case KScreen.summary:
        continueRound();
      case KScreen.play:
        final m = match!;
        if (m.phase == KPhase.chooseTarget) {
          for (var i = 0; i < m.players; i++) {
            if (seatRow(i).contains(p)) pickTarget(i);
          }
          return;
        }
        if (petikButton.contains(p)) petik();
        if (turunButton.contains(p)) turun();
    }
  }
}

class KelapaView extends Component with HasGameReference<KutipKelapaGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final g = game;
    final view = g.camera.visibleWorldRect;
    canvas.drawRect(
      view,
      Paint()..shader = Gradient.linear(view.topCenter, view.bottomCenter, const [Color(0xFF3E5A2A), Color(0xFF1E2A14)]),
    );
    // Palm fronds in the corners.
    final frond = Paint()..color = const Color(0x332E7D32);
    for (final c in [Offset(view.left, view.top + 40), Offset(view.right, view.top + 40)]) {
      for (var k = 0; k < 5; k++) {
        canvas.drawOval(Rect.fromCenter(center: c + Offset.fromDirection(k * 0.6 + (c.dx < 0 ? 0 : pi / 2), 60), width: 140, height: 30), frond);
      }
    }

    switch (g.screen) {
      case KScreen.setup:
        _drawSetup(canvas, g);
      case KScreen.pass:
        _drawPass(canvas, g);
      case KScreen.play:
        _drawTable(canvas, g);
      case KScreen.summary:
        _drawSummary(canvas, g);
    }
  }

  void _button(Canvas canvas, Rect r, String label, {Color fill = const Color(0xFF8D6E3F), Color text = const Color(0xFFFFFFFF), bool enabled = true, double size = 20}) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(18));
    canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(rr, Paint()..color = enabled ? fill : const Color(0xFF555555));
    drawCenteredText(canvas, label, r.center, color: enabled ? text : const Color(0xFF999999), size: size);
  }

  void _drawSetup(Canvas canvas, KutipKelapaGame g) {
    drawCenteredText(canvas, '🥥 Kutip Kelapa', const Offset(0, -320), color: const Color(0xFFFFE082), size: 32);
    drawCenteredText(canvas, 'Pass the phone · first to 200 wins', const Offset(0, -282), color: const Color(0xCCFFFFFF), size: 15, weight: FontWeight.w600);
    _button(canvas, KutipKelapaGame.minusButton, '−', size: 32);
    _button(canvas, KutipKelapaGame.plusButton, '+', size: 32);
    drawCenteredText(canvas, '${g.playerCount}', KutipKelapaGame.minusButton.center.translate(118, 0), size: 40);
    drawCenteredText(canvas, 'players', KutipKelapaGame.minusButton.center.translate(118, 36), color: const Color(0xAAFFFFFF), size: 14);
    for (var i = 0; i < g.playerCount; i++) {
      final r = KutipKelapaGame.seatChip(i);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(16));
      canvas.drawRRect(rr, Paint()..color = const Color(0xFF263319));
      canvas.drawRRect(
        rr,
        Paint()
          ..color = KutipKelapaGame.seatColors[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      drawCenteredText(canvas, g.nameOf(i), r.center.translate(0, -11), size: 16);
      drawCenteredText(canvas, g.isFriend[i] ? '🙂 Friend' : '🤖 Computer', r.center.translate(0, 13), color: const Color(0xCCFFFFFF), size: 13, weight: FontWeight.w600);
    }
    drawCenteredText(canvas, 'Tap a seat to switch Friend / Computer', const Offset(0, 105), color: const Color(0x99FFFFFF), size: 13, weight: FontWeight.w600);
    _button(canvas, KutipKelapaGame.startButton, 'Start', fill: const Color(0xFFF9A825), text: const Color(0xFF3E2723), size: 24);
  }

  void _drawPass(Canvas canvas, KutipKelapaGame g) {
    final c = KutipKelapaGame.seatColors[g.passTo];
    final pulse = 1 + sin(_time * 4) * 0.04;
    canvas.drawCircle(const Offset(0, -80), 90 * pulse, Paint()..color = c.withAlpha(0x55));
    canvas.drawCircle(const Offset(0, -80), 66, Paint()..color = c);
    drawCenteredText(canvas, '📱', const Offset(0, -80), size: 50);
    drawCenteredText(canvas, 'Pass to', const Offset(0, 40), color: const Color(0xCCFFFFFF), size: 20, weight: FontWeight.w600);
    drawCenteredText(canvas, g.nameOf(g.passTo), const Offset(0, 80), color: c, size: 36);
    _button(canvas, KutipKelapaGame.readyButton, 'Ready', fill: c, size: 24);
  }

  void _drawTable(Canvas canvas, KutipKelapaGame g) {
    final m = g.match!;
    final actor = m.phase == KPhase.chooseTarget ? m.chooser! : m.actor;

    // Scores along the top.
    final w = 400 / m.players;
    for (var i = 0; i < m.players; i++) {
      final r = Rect.fromLTWH(-200 + i * w + 3, -360, w - 6, 50);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..color = i == actor ? KutipKelapaGame.seatColors[i] : const Color(0xFF263319));
      drawCenteredText(canvas, 'P${i + 1}${g.isFriend[i] ? '' : '🤖'}', r.center.translate(0, -11), size: 12, weight: FontWeight.w700);
      drawCenteredText(canvas, '${m.seats[i].total}', r.center.translate(0, 10), size: 18);
    }
    final bar = Rect.fromLTWH(-200, -304, 400 * min(1.0, m.seats.map((s) => s.total).reduce(max) / KutipKelapa.target), 4);
    canvas.drawRect(bar, Paint()..color = const Color(0xFFFFD447));

    // The actor's tree: their coconuts, big.
    final seat = m.seats[actor];
    final c = KutipKelapaGame.seatColors[actor];
    drawCenteredText(canvas, "${g.nameOf(actor)}'s tree", const Offset(0, -275), color: c, size: 20);
    final n = seat.numbers.length;
    for (var i = 0; i < n; i++) {
      final row = i ~/ 5;
      final inRow = min(5, n - row * 5);
      final x = (i % 5 - (inRow - 1) / 2) * 62.0;
      final bust = seat.state == SeatState.busted && i == n - 1;
      _coconut(canvas, Offset(x, -215 + row * 64.0), seat.numbers[i], 27, bust: bust);
    }
    var bx = -(seat.bonuses.length + (seat.hasTangga ? 1 : 0) - 1) * 28.0;
    for (final b in seat.bonuses) {
      _bonus(canvas, Offset(bx, -88), b.toString().replaceAll('x', '×'));
      bx += 56;
    }
    if (seat.hasTangga) _bonus(canvas, Offset(bx, -88), '🪜', fill: const Color(0xFF6D4C41));
    drawCenteredText(canvas, '${seat.roundScore} this round · ${seat.numbers.toSet().length}/7 different', const Offset(0, -45), color: const Color(0xDDFFFFFF), size: 14, weight: FontWeight.w600);

    // Everyone at the table.
    for (var i = 0; i < m.players; i++) {
      final r = KutipKelapaGame.seatRow(i);
      final s = m.seats[i];
      final choosable = m.phase == KPhase.chooseTarget && m.targetChoices.contains(i);
      final glow = choosable ? (0x55 + (sin(_time * 6) * 0x30).round()) : 0;
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), Paint()..color = choosable ? KutipKelapaGame.seatColors[i].withAlpha(glow) : const Color(0x44000000));
      if (i == actor) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(10)),
          Paint()
            ..color = KutipKelapaGame.seatColors[i]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      canvas.drawCircle(Offset(r.left + 16, r.center.dy), 8, Paint()..color = KutipKelapaGame.seatColors[i]);
      _leftText(canvas, 'P${i + 1}', Offset(r.left + 30, r.center.dy), 14);
      final nums = s.numbers.join(' ');
      _leftText(canvas, nums.isEmpty ? '–' : nums, Offset(r.left + 64, r.center.dy), 13, color: const Color(0xFFFFE0B2));
      final tag = switch (s.state) {
        SeatState.active => s.hasTangga ? '🪜 ${s.roundScore}' : '${s.roundScore}',
        SeatState.stayed => 'Turun ${s.roundScore}',
        SeatState.frozen => '🌧️ ${s.roundScore}',
        SeatState.busted => 'Jatuh',
      };
      drawCenteredText(canvas, tag, Offset(r.right - 46, r.center.dy), color: s.state == SeatState.busted ? const Color(0xFFFF8A80) : const Color(0xFFFFFFFF), size: 13);
    }

    // Buttons, or what's happening.
    final friendMove = g.isFriend[actor];
    if (m.phase == KPhase.chooseTarget) {
      drawCenteredText(canvas, friendMove ? '${_cardName(m.pendingAction!)}: tap a player' : '${g.nameOf(actor)} is choosing…', const Offset(0, 300), color: const Color(0xFFFFE082), size: 18);
    } else if (m.phase == KPhase.dealing && m.forcedSeat == null) {
      drawCenteredText(canvas, 'Dealing…', const Offset(0, 300), color: const Color(0xCCFFFFFF), size: 18);
    } else if (friendMove) {
      _button(canvas, KutipKelapaGame.petikButton, '🥥 Petik', fill: const Color(0xFF43A047), size: 22);
      _button(canvas, KutipKelapaGame.turunButton, '⬇ Turun', fill: const Color(0xFF8D6E3F), enabled: m.canStay, size: 22);
    } else {
      drawCenteredText(canvas, '${g.nameOf(actor)} is thinking…', const Offset(0, 300), color: const Color(0xCCFFFFFF), size: 18);
    }
  }

  String _cardName(KCard c) => switch (c.kind) {
    CardKind.hujan => '🌧️ Hujan',
    CardKind.ribut => '⛈️ Ribut',
    CardKind.tangga => '🪜 Give the Tangga',
    _ => '',
  };

  void _drawSummary(Canvas canvas, KutipKelapaGame g) {
    final m = g.match!;
    final over = m.phase == KPhase.gameOver;
    drawCenteredText(canvas, over ? '🏆 ${m.winners.map(g.nameOf).join(' & ')}' : 'Round ${m.round}', const Offset(0, -300), color: const Color(0xFFFFE082), size: 28);
    drawCenteredText(canvas, over ? (m.winners.length > 1 ? 'share the win!' : 'wins!') : 'Round scores', const Offset(0, -262), color: const Color(0xCCFFFFFF), size: 16, weight: FontWeight.w600);
    for (var i = 0; i < m.players; i++) {
      final r = Rect.fromLTWH(-190, -220 + i * 62.0, 380, 54);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)), Paint()..color = const Color(0xFF263319));
      canvas.drawCircle(Offset(r.left + 26, r.center.dy), 12, Paint()..color = KutipKelapaGame.seatColors[i]);
      _leftText(canvas, '${g.nameOf(i)}${g.isFriend[i] ? '' : ' 🤖'}', Offset(r.left + 48, r.center.dy), 16);
      final got = i < g.lastRoundScores.length ? g.lastRoundScores[i] : 0;
      drawCenteredText(canvas, got > 0 ? '+$got' : '0', Offset(r.right - 120, r.center.dy), color: got > 0 ? const Color(0xFFA5D6A7) : const Color(0xFFFF8A80), size: 16);
      drawCenteredText(canvas, '${m.seats[i].total}', Offset(r.right - 45, r.center.dy), size: 20);
    }
    drawCenteredText(canvas, over ? 'Tap to finish' : 'Tap for the next round', const Offset(0, 250), color: const Color(0xCCFFFFFF), size: 17, weight: FontWeight.w600);
  }

  void _coconut(Canvas canvas, Offset c, int value, double r, {bool bust = false}) {
    canvas.drawCircle(c.translate(0, 3), r, Paint()..color = const Color(0x55000000));
    canvas.drawCircle(c, r, Paint()..color = bust ? const Color(0xFFC62828) : const Color(0xFF6D4C2F));
    canvas.drawCircle(c.translate(-r * 0.3, -r * 0.3), r * 0.35, Paint()..color = const Color(0x22FFFFFF));
    for (final d in [const Offset(-6, -14), const Offset(6, -14), const Offset(0, -6)]) {
      canvas.drawCircle(c + d * (r / 27), 2.2, Paint()..color = const Color(0xFF3E2716));
    }
    drawCenteredText(canvas, '$value', c.translate(0, 6), color: const Color(0xFFFFF3E0), size: r * 0.8);
  }

  void _bonus(Canvas canvas, Offset c, String label, {Color fill = const Color(0xFFF9A825)}) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 48, height: 40), const Radius.circular(10));
    canvas.drawRRect(r, Paint()..color = fill);
    drawCenteredText(canvas, label, c, color: const Color(0xFF3E2723), size: 17);
  }

  void _leftText(Canvas canvas, String text, Offset left, double size, {Color color = const Color(0xFFFFFFFF)}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 230);
    tp.paint(canvas, left - Offset(0, tp.height / 2));
  }
}
