import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show AlertDialog, InputDecoration, Navigator, Text, TextButton, TextEditingController, TextField, showDialog;
import 'package:flutter/painting.dart' show TextAlign, TextPainter, TextSpan, TextStyle;
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/high_scores.dart';
import '../../services/sound.dart';
import '../../shared/burst.dart';
import '../../shared/canvas_text.dart';
import '../../shared/floating_text.dart';
import '../../shared/mini_game.dart';
import 'kelapa_bot.dart';
import 'kelapa_cards.dart';
import 'kelapa_logic.dart';
import 'kelapa_tips.dart';

enum KScreen { setup, pass, play, summary }

/// Kutip Kelapa: pick coconuts or climb down. Pick the same number twice and
/// you fall. A pass-the-phone game for 2–6 friends and computer players.
class KutipKelapaGame extends FlameGame with TapCallbacks, MiniGame<World> {
  /// [tips] forces the tutorial tips on or off (tests); left out, the
  /// phone's saved choice is used, on by default.
  KutipKelapaGame({Random? rng, bool? tips}) : _rng = rng ?? Random(), _tipsOverride = tips, tipsOn = tips ?? true;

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
  static const double dealPause = 0.9;
  static const double botPause = 1.4;
  static const double friendPause = 0.5;

  /// How long a new card takes to fly from the pile and flip over.
  static const double flyTime = 0.45;

  /// How long the pass screen and round summary ignore taps, so a quick
  /// extra tap from the last player can't skip them.
  static const double inputLock = 0.5;

  // Setup layout.
  static const Rect minusButton = Rect.fromLTWH(-150, -262, 64, 64);
  static const Rect plusButton = Rect.fromLTWH(86, -262, 64, 64);
  static Rect seatChip(int i) => Rect.fromLTWH(i.isEven ? -190 : 10, -178 + (i ~/ 2) * 80.0, 180, 70);

  /// The top half of a seat chip (tap to rename) and the bottom half (tap to
  /// switch Friend / Computer).
  static Rect seatName(int i) => Rect.fromLTWH(seatChip(i).left, seatChip(i).top, 180, 36);
  static Rect seatRole(int i) => Rect.fromLTWH(seatChip(i).left, seatChip(i).top + 36, 180, 34);
  static const List<int> targetChoices = [100, 200, 300];
  static Rect targetButton(int k) => Rect.fromLTWH(-165 + k * 115.0, 100, 100, 46);
  static const Rect riskButton = Rect.fromLTWH(-195, 160, 190, 44);
  static const Rect tipsButton = Rect.fromLTWH(5, 160, 190, 44);
  static const String tipsKey = 'kutip_kelapa_tips_on';
  static const String seenKey = 'kutip_kelapa_seen_tips';

  // Game-over summary buttons.
  static const Rect rematchButton = Rect.fromLTWH(-195, 262, 185, 62);
  static const Rect finishButton = Rect.fromLTWH(10, 262, 185, 62);

  /// How long a card's help bubble stays up.
  static const double infoTime = 3.0;
  static const Rect pileRect = Rect.fromLTWH(-32, -152, 64, 88);
  static const Rect startButton = Rect.fromLTWH(-110, 226, 220, 64);
  static const int maxNameLength = 10;
  static const String namesKey = 'kutip_kelapa_names';

  // Table layout.
  /// The middle of the round table, where the draw pile sits.
  static const Offset tableCenter = Offset(0, -110);

  /// Whoever's turn it is sits here, at the bottom, with big cards.
  static const Rect handPanel = Rect.fromLTWH(-200, 92, 400, 165);
  static const Size seatSize = Size(100, 88);

  /// Where [seat] sits when [focus] is at the bottom of an [n]-seat table.
  /// The others go round the table clockwise from the left.
  static Rect panelFor(int seat, int focus, int n) {
    if (seat == focus) return handPanel;
    final others = n - 1;
    final j = (seat - focus - 1) % n;
    final angle = others == 1 ? pi * 1.5 : pi * 0.95 + j / (others - 1) * pi * 1.1;
    final center = tableCenter + Offset(cos(angle) * 152, sin(angle) * 205);
    return Rect.fromCenter(center: center, width: seatSize.width, height: seatSize.height);
  }

  /// The seat shown at the bottom: whose turn it is, or while dealing, the
  /// first to play (so the table doesn't spin on every card dealt).
  int get focusSeat {
    final m = match;
    if (m == null) return 0;
    if (m.phase == KPhase.chooseTarget) return m.chooser!;
    if (m.phase == KPhase.dealing && m.forcedSeat == null) return (m.dealer + 1) % m.players;
    return m.actor;
  }

  Rect panelOf(int seat) => panelFor(seat, focusSeat, match!.players);
  static const Rect petikButton = Rect.fromLTWH(-195, 265, 185, 68);
  static const Rect turunButton = Rect.fromLTWH(10, 265, 185, 68);
  static const Rect readyButton = Rect.fromLTWH(-100, 150, 200, 64);

  final Random _rng;
  final ValueNotifier<String> status = ValueNotifier('');

  KScreen screen = KScreen.setup;
  int playerCount = 3;
  final List<bool> isFriend = [true, false, false, false, false, false];
  KutipKelapa? match;

  /// Points to win, chosen on the setup screen.
  int targetScore = KutipKelapa.defaultTarget;

  /// Whether friends see their chance of falling over the Petik button.
  bool showRisk = true;

  final bool? _tipsOverride;

  /// Whether tutorial tips show, and which have been seen on this phone.
  bool tipsOn;
  final Set<TipKind> seenTips = {};

  /// The tip on screen now, which pauses the game until dismissed.
  TipKind? tip;
  double _tipAge = 0;

  /// One line saying what just happened, shown above the hand.
  String lastMove = '';

  /// Card spots drawn this frame, for tap-a-card help.
  final List<(Rect, KCard)> cardSpots = [];
  KCard? infoCard;
  bool infoPile = false;
  Offset infoAt = Offset.zero;
  double _infoAge = 0;

  /// Typed seat names; empty means "Player N".
  final List<String> names = List.filled(maxSeats, '');
  List<KelapaBot?> bots = [];

  /// The friend who last had the phone, and the one it should go to next.
  int? _lastFriend;
  int passTo = 0;
  double _wait = 0;

  /// Time since the pass screen or summary appeared.
  double _screenAge = 0;

  /// The last card drawn and how long ago, for the fly-in animation.
  KDraw? lastDraw;
  double drawAge = 99;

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
    await loadSettings();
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

  String nameOf(int i) => names[i].isEmpty ? 'Player ${i + 1}' : names[i];

  /// Sets seat [i]'s name (trimmed, at most [maxNameLength] letters; blank
  /// goes back to "Player N") and saves the names on the phone.
  Future<void> setName(int i, String name) async {
    var n = name.trim();
    if (n.length > maxNameLength) n = n.substring(0, maxNameLength).trimRight();
    names[i] = n;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(namesKey, names);
    } catch (_) {
      // Names just won't be remembered.
    }
  }

  Future<void> loadNames() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(namesKey) ?? const [];
      for (var i = 0; i < maxSeats && i < saved.length; i++) {
        names[i] = saved[i];
      }
    } catch (_) {
      // Start with the default names.
    }
  }

  /// Loads names, and unless tests forced them, the tips settings.
  Future<void> loadSettings() async {
    await loadNames();
    if (_tipsOverride != null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      tipsOn = prefs.getBool(tipsKey) ?? true;
      seenTips
        ..clear()
        ..addAll([
          for (final n in prefs.getStringList(seenKey) ?? const <String>[])
            ...TipKind.values.where((t) => t.name == n),
        ]);
    } catch (_) {
      // Keep the defaults.
    }
  }

  Future<void> _saveTips() async {
    if (_tipsOverride != null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(tipsKey, tipsOn);
      await prefs.setStringList(seenKey, [for (final t in seenTips) t.name]);
    } catch (_) {
      // Tips just show again next time.
    }
  }

  void toggleTips() {
    if (screen != KScreen.setup) return;
    tipsOn = !tipsOn;
    // Turning them back on shows every tip again.
    if (tipsOn) seenTips.clear();
    sfx(Sfx.click, volume: 0.5);
    _saveTips();
  }

  /// Shows [kind]'s tip if tips are on and it hasn't been seen yet.
  void _maybeTip(TipKind kind) {
    if (!tipsOn || tip != null || seenTips.contains(kind)) return;
    tip = kind;
    _tipAge = 0;
    seenTips.add(kind);
    _saveTips();
  }

  void dismissTip() {
    if (tip == null) return;
    tip = null;
    sfx(Sfx.tap, volume: 0.5);
  }

  /// Opens a box to type seat [i]'s name.
  void editName(int i) {
    final context = buildContext;
    if (context == null || screen != KScreen.setup) return;
    final controller = TextEditingController(text: names[i]);
    showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Name for ${nameOf(i)}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: maxNameLength,
          decoration: const InputDecoration(hintText: 'e.g. Ali'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(controller.text), child: const Text('OK')),
        ],
      ),
    ).then((v) {
      if (v != null) setName(i, v);
    });
  }

  void setTarget(int t) {
    if (screen != KScreen.setup || !targetChoices.contains(t)) return;
    targetScore = t;
    sfx(Sfx.select, volume: 0.5);
  }

  void toggleRisk() {
    showRisk = !showRisk;
    sfx(Sfx.click, volume: 0.5);
  }

  /// The chance the friend about to pick falls, or null when hidden or it's
  /// not a friend's pick.
  double? get risk {
    final m = match;
    if (!showRisk || m == null || screen != KScreen.play || m.phase == KPhase.chooseTarget) return null;
    if (m.phase != KPhase.turn && m.forcedSeat == null) return null;
    if (!isFriend[m.actor]) return null;
    return bustChance(m, m.actor);
  }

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
    _beginMatch();
    _maybeTip(TipKind.start);
  }

  /// A new game with the same players, names and settings. Saves the best
  /// score first, since the game-over panel is skipped.
  void rematch() {
    final m = match;
    if (screen != KScreen.summary || m == null || m.phase != KPhase.gameOver || _screenAge < inputLock) return;
    if (score.value > best.value) {
      best.value = score.value;
      HighScores.save(scoreKey, score.value);
    }
    score.value = 0;
    newBest.value = false;
    _beginMatch();
  }

  void _beginMatch() {
    lastMove = '';
    lastDraw = null;
    infoCard = null;
    infoPile = false;
    match = KutipKelapa(players: playerCount, target: targetScore, rng: _rng);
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
  @visibleForTesting
  double get waitLeft => _wait;
  @visibleForTesting
  int? get lastFriend => _lastFriend;

  bool _friendCanAct(int who) =>
      screen == KScreen.play && tip == null && !isGameOver.value && !paused && _wait <= 0 && isFriend[who] && (friendCount < 2 || _lastFriend == who);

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
    lastDraw = null;
    lastMove = '';
    screen = KScreen.play;
    _wait = 0.4;
    sfx(Sfx.shuffle, volume: 0.6);
    _updateStatus();
  }

  // ---- Steps ----

  KDraw _doHit() {
    final m = match!;
    final d = m.hit();
    lastDraw = d;
    drawAge = 0;
    _feedback(d);
    lastMove = _describe(d);
    final t = tipFor(d);
    if (t != null) _maybeTip(t);
    _updateStatus();
    return d;
  }

  String _describe(KDraw d) {
    final n = nameOf(d.seat);
    final v = d.card.value;
    String actionName(KCard c) => switch (c.kind) {
      CardKind.hujan => 'Hujan',
      CardKind.ribut => 'Ribut',
      _ => 'a Tangga',
    };
    return switch (d.outcome) {
      DrawOutcome.bust => '$n fell on $v! 😱',
      DrawOutcome.seven => '$n: Panjat Juara! 🎉',
      DrawOutcome.saved => "$n's Tangga saved a $v",
      DrawOutcome.tanggaKept => '$n got a Tangga 🪜',
      DrawOutcome.action => '$n drew ${actionName(d.card)}',
      DrawOutcome.discarded => "$n's extra Tangga was discarded",
      DrawOutcome.added => switch (d.card.kind) {
        CardKind.plus => '$n got +$v',
        CardKind.times2 => '$n got Kelapa Emas ×2',
        _ => '$n picked $v',
      },
    };
  }

  void _doStay() {
    final m = match!;
    final who = m.actor;
    lastMove = '${nameOf(who)} climbed down with ${m.seats[who].roundScore}';
    m.stay();
    sfx(Sfx.slide, volume: 0.6);
    world.add(FloatingText('Turun! ${m.seats[who].roundScore}', at: Vector2(0, -150), color: seatColors[who], fontSize: 24));
    _updateStatus();
  }

  void _doPick(int seat) {
    final m = match!;
    final card = m.pendingAction;
    final from = m.chooser!;
    m.chooseTarget(seat);
    lastMove = switch (card?.kind) {
      CardKind.hujan => '${nameOf(from)} froze ${nameOf(seat)} 🌧️',
      CardKind.ribut => '${nameOf(from)} made ${nameOf(seat)} pick 3 ⛈️',
      CardKind.tangga => '${nameOf(from)} gave ${nameOf(seat)} a Tangga 🪜',
      _ => lastMove,
    };
    final c = panelOf(seat).center;
    final at = Vector2(c.dx, c.dy);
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
        final from = panelOf(d.seat).center;
        world.add(FallingCoconut(at: Vector2(from.dx, from.dy), value: d.card.value));
        world.add(FloatingText('Jatuh!', at: at, color: const Color(0xFFFF6B6B), fontSize: 34));
        if (match!.seats[d.seat].numbers.toSet().length >= 6) {
          world.add(FloatingText('So close!', at: at + Vector2(0, 44), color: const Color(0xFFFFCC80), fontSize: 22, life: 1.4));
        }
      case DrawOutcome.seven:
        sfx(Sfx.cheer);
        sfx(Sfx.levelup, volume: 0.6);
        shake(4);
        buzz(heavy: true);
        world.add(Confetti(seed: _rng.nextInt(1 << 30)));
        world.add(FloatingText('Panjat Juara! +15', at: at, color: const Color(0xFFFFD447), fontSize: 36, life: 2.2, rise: 30));
        world.add(Burst(at: at, color: const Color(0xFFFFD447), count: 40, speed: 260));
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
    drawAge += dt;
    _tipAge += dt;
    _infoAge += dt;
    if (_infoAge > infoTime) {
      infoCard = null;
      infoPile = false;
    }
    if (tip != null) return;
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
    handleTap(Offset(v.x, v.y));
  }

  /// A tap at [p] in world coordinates.
  void handleTap(Offset p) {
    switch (screen) {
      case KScreen.setup:
        if (minusButton.contains(p)) changePlayers(-1);
        if (plusButton.contains(p)) changePlayers(1);
        for (var i = 0; i < playerCount; i++) {
          if (seatName(i).contains(p)) editName(i);
          if (seatRole(i).contains(p)) toggleSeat(i);
        }
        for (var k = 0; k < targetChoices.length; k++) {
          if (targetButton(k).contains(p)) setTarget(targetChoices[k]);
        }
        if (riskButton.contains(p)) toggleRisk();
        if (tipsButton.contains(p)) toggleTips();
        if (startButton.contains(p)) startMatch();
      case KScreen.pass:
        if (readyButton.contains(p)) passReady();
      case KScreen.summary:
        if (match!.phase == KPhase.gameOver) {
          if (rematchButton.contains(p)) rematch();
          if (finishButton.contains(p)) continueRound();
        } else {
          continueRound();
        }
      case KScreen.play:
        final m = match!;
        if (tip != null) {
          if (_tipAge >= inputLock) dismissTip();
          return;
        }
        if (m.phase == KPhase.chooseTarget) {
          for (var i = 0; i < m.players; i++) {
            if (panelOf(i).contains(p)) pickTarget(i);
          }
          return;
        }
        if (petikButton.contains(p)) {
          petik();
          return;
        }
        if (turunButton.contains(p)) {
          turun();
          return;
        }
        _showInfoAt(p);
    }
  }

  /// Shows what the card (or pile) under [p] does; tapping elsewhere hides it.
  void _showInfoAt(Offset p) {
    infoCard = null;
    infoPile = false;
    for (final (rect, card) in cardSpots.reversed) {
      if (rect.inflate(4).contains(p)) {
        infoCard = card;
        break;
      }
    }
    if (infoCard == null && pileRect.contains(p)) infoPile = true;
    if (infoCard != null || infoPile) {
      infoAt = p;
      _infoAge = 0;
      sfx(Sfx.tap, volume: 0.4);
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
    if (g.screen == KScreen.play) {
      _drawInfo(canvas, g);
      _drawTip(canvas, g);
    }
  }

  /// The help bubble for a tapped card or the pile.
  void _drawInfo(Canvas canvas, KutipKelapaGame g) {
    final card = g.infoCard;
    if (card == null && !g.infoPile) return;
    final text = card != null ? cardHelp(card) : 'Draw pile: ${g.match!.deck.length} cards left. Used cards are shuffled back in when it runs out.';
    final tp = TextPainter(
      text: TextSpan(text: text, style: const TextStyle(color: Color(0xFF2E2416), fontSize: 14, fontWeight: FontWeight.w700, height: 1.3)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 230);
    final w = tp.width + 24, h = tp.height + 20;
    final x = (g.infoAt.dx - w / 2).clamp(-205.0, 205.0 - w);
    final above = g.infoAt.dy - h - 18 > -375;
    final y = above ? g.infoAt.dy - h - 18 : g.infoAt.dy + 18;
    final box = Rect.fromLTWH(x, y, w, h);
    canvas.drawRRect(RRect.fromRectAndRadius(box.shift(const Offset(0, 3)), const Radius.circular(12)), Paint()..color = const Color(0x66000000));
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(12)), Paint()..color = const Color(0xFFFFF8E7));
    tp.paint(canvas, box.topLeft + const Offset(12, 10));
  }

  /// A tutorial tip: dims the table and waits for a tap.
  void _drawTip(Canvas canvas, KutipKelapaGame g) {
    final t = g.tip;
    if (t == null) return;
    final view = g.camera.visibleWorldRect;
    canvas.drawRect(view, Paint()..color = const Color(0xAA000000));
    final body = TextPainter(
      text: TextSpan(text: tipBody(t), style: const TextStyle(color: Color(0xFF2E2416), fontSize: 16, fontWeight: FontWeight.w600, height: 1.35)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 290);
    final box = Rect.fromCenter(center: const Offset(0, -40), width: 330, height: body.height + 150);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(22)), Paint()..color = const Color(0xFFFFF8E7));
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(22)),
      Paint()
        ..color = const Color(0xFFF9A825)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    drawCenteredText(canvas, tipTitle(t), Offset(0, box.top + 34), color: const Color(0xFF5D4037), size: 24);
    body.paint(canvas, Offset(-body.width / 2, box.top + 62));
    final pulse = 0.7 + 0.3 * sin(_time * 4);
    drawCenteredText(canvas, 'Tap to continue', Offset(0, box.bottom - 28), color: Color.fromRGBO(0x8D, 0x6E, 0x3F, pulse), size: 15);
  }

  void _button(Canvas canvas, Rect r, String label, {Color fill = const Color(0xFF8D6E3F), Color text = const Color(0xFFFFFFFF), bool enabled = true, double size = 20}) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(18));
    canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(rr, Paint()..color = enabled ? fill : const Color(0xFF555555));
    drawCenteredText(canvas, label, r.center, color: enabled ? text : const Color(0xFF999999), size: size);
  }

  void _drawSetup(Canvas canvas, KutipKelapaGame g) {
    drawCenteredText(canvas, '🥥 Kutip Kelapa', const Offset(0, -338), color: const Color(0xFFFFE082), size: 32);
    drawCenteredText(canvas, 'Pass the phone · first to ${g.targetScore} wins', const Offset(0, -300), color: const Color(0xCCFFFFFF), size: 15, weight: FontWeight.w600);
    _button(canvas, KutipKelapaGame.minusButton, '−', size: 32);
    _button(canvas, KutipKelapaGame.plusButton, '+', size: 32);
    drawCenteredText(canvas, '${g.playerCount}', KutipKelapaGame.minusButton.center.translate(118, -6), size: 40);
    drawCenteredText(canvas, 'players', KutipKelapaGame.minusButton.center.translate(118, 26), color: const Color(0xAAFFFFFF), size: 13);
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
      canvas.drawLine(Offset(r.left + 12, r.top + 36), Offset(r.right - 12, r.top + 36), Paint()..color = const Color(0x33FFFFFF));
      drawCenteredText(canvas, '${g.nameOf(i)} ✏️', KutipKelapaGame.seatName(i).center, size: 16);
      drawCenteredText(canvas, g.isFriend[i] ? '🙂 Friend' : '🤖 Computer', KutipKelapaGame.seatRole(i).center, color: const Color(0xCCFFFFFF), size: 13, weight: FontWeight.w600);
    }
    drawCenteredText(canvas, 'Tap a name to change it · tap below it to switch', const Offset(0, 74), color: const Color(0x99FFFFFF), size: 12, weight: FontWeight.w600);
    for (var k = 0; k < KutipKelapaGame.targetChoices.length; k++) {
      final t = KutipKelapaGame.targetChoices[k];
      final on = g.targetScore == t;
      final label = switch (t) {
        100 => '100 quick',
        200 => '200',
        _ => '300 long',
      };
      _button(canvas, KutipKelapaGame.targetButton(k), label, fill: on ? const Color(0xFFF9A825) : const Color(0xFF3B4A2A), text: on ? const Color(0xFF3E2723) : const Color(0xFFFFFFFF), size: 15);
    }
    _button(canvas, KutipKelapaGame.riskButton, g.showRisk ? '🎲 Risk: On' : '🎲 Risk: Off', fill: g.showRisk ? const Color(0xFF00897B) : const Color(0xFF3B4A2A), size: 16);
    _button(canvas, KutipKelapaGame.tipsButton, g.tipsOn ? '📖 Tips: On' : '📖 Tips: Off', fill: g.tipsOn ? const Color(0xFF00897B) : const Color(0xFF3B4A2A), size: 16);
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

  /// Where the draw pile sits.
  static const Offset pileAt = KutipKelapaGame.tableCenter;

  void _drawTable(Canvas canvas, KutipKelapaGame g) {
    g.cardSpots.clear();
    final m = g.match!;
    final focus = g.focusSeat;
    final turn = m.phase == KPhase.chooseTarget ? m.chooser! : m.actor;

    // The round table: a wooden rim and green felt.
    const c = KutipKelapaGame.tableCenter;
    final felt = Rect.fromCenter(center: c, width: 250, height: 330);
    canvas.drawOval(felt.inflate(10).shift(const Offset(0, 6)), Paint()..color = const Color(0x66000000));
    canvas.drawOval(felt.inflate(10), Paint()..color = const Color(0xFF6D4C2F));
    canvas.drawOval(felt, Paint()..shader = Gradient.radial(c, 170, const [Color(0xFF4F8A3A), Color(0xFF2F5E25)]));
    drawCenteredText(canvas, 'Round ${m.round}', c.translate(0, -78), color: const Color(0xCCFFFFFF), size: 15);
    drawCenteredText(canvas, 'First to ${m.target}', c.translate(0, 72), color: const Color(0x99FFFFFF), size: 12, weight: FontWeight.w600);

    // The draw pile in the middle.
    for (var k = 3; k >= 0; k--) {
      _cardBack(canvas, Rect.fromCenter(center: pileAt.translate(k * 2.0, k * -2.0), width: 58, height: 82));
    }
    drawCenteredText(canvas, '${m.deck.length} left', pileAt.translate(0, 54), color: const Color(0xBBFFFFFF), size: 12);

    // Everyone round the table.
    for (var i = 0; i < m.players; i++) {
      if (i == focus) {
        _drawHand(canvas, g, m, i, isTurn: i == turn);
      } else {
        _drawSeat(canvas, g, m, i, isTurn: i == turn);
      }
    }

    // A drawn action card shows big over the pile for a moment.
    final last = g.lastDraw;
    if (last != null && last.card.isAction && last.card.kind != CardKind.tangga && g.drawAge < 1.2) {
      final t = min(1.0, g.drawAge / 0.25);
      if (t > 0.05) _card(canvas, Rect.fromCenter(center: pileAt, width: 110 * t, height: 156 * t), last.card);
    }

    // What just happened.
    if (g.lastMove.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(text: g.lastMove, style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 13, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 360);
      final pill = Rect.fromCenter(center: const Offset(0, 76), width: tp.width + 28, height: 24);
      canvas.drawRRect(RRect.fromRectAndRadius(pill, const Radius.circular(12)), Paint()..color = const Color(0xAA000000));
      tp.paint(canvas, pill.center - Offset(tp.width / 2, tp.height / 2));
    }

    // Buttons, or what's happening.
    final friendMove = g.isFriend[turn];
    if (m.phase == KPhase.chooseTarget) {
      drawCenteredText(canvas, friendMove ? '${_cardName(m.pendingAction!)}: tap a player' : '${g.nameOf(turn)} is choosing…', const Offset(0, 300), color: const Color(0xFFFFE082), size: 18);
    } else if (m.phase == KPhase.dealing && m.forcedSeat == null) {
      drawCenteredText(canvas, 'Dealing…', const Offset(0, 300), color: const Color(0xCCFFFFFF), size: 18);
    } else if (friendMove) {
      final risk = g.risk;
      if (risk == null) {
        _button(canvas, KutipKelapaGame.petikButton, '🥥 Petik', fill: const Color(0xFF43A047), size: 22);
      } else {
        _petikWithRisk(canvas, risk);
      }
      _button(canvas, KutipKelapaGame.turunButton, '⬇ Turun', fill: const Color(0xFF8D6E3F), enabled: m.canStay, size: 22);
    } else {
      final dots = '.' * (1 + (_time * 2).floor() % 3);
      drawCenteredText(canvas, '${g.nameOf(turn)} is thinking$dots', const Offset(0, 300), color: const Color(0xCCFFFFFF), size: 18);
    }
  }

  /// The Petik button with the chance of falling shown on it.
  void _petikWithRisk(Canvas canvas, double risk) {
    const r = KutipKelapaGame.petikButton;
    final color = risk < 0.2
        ? const Color(0xFF43A047)
        : risk < 0.4
        ? const Color(0xFFF9A825)
        : const Color(0xFFE53935);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(18));
    canvas.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF43A047));
    drawCenteredText(canvas, '🥥 Petik', r.center.translate(0, -12), size: 20);
    final bar = Rect.fromLTWH(r.left + 16, r.bottom - 20, r.width - 32, 8);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(4)), Paint()..color = const Color(0x44000000));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * risk.clamp(0.02, 1.0), bar.height), const Radius.circular(4)), Paint()..color = color);
    final pct = (risk * 100).round();
    drawCenteredText(canvas, pct == 0 ? 'Safe!' : 'Risk $pct%', r.center.translate(0, 10), color: const Color(0xFFFFFFFF), size: 12);
  }

  String _seatTag(KSeat s) => switch (s.state) {
    SeatState.active => '${s.roundScore}',
    SeatState.stayed => 'Turun ${s.roundScore}',
    SeatState.frozen => '🌧️ ${s.roundScore}',
    SeatState.busted => 'Jatuh!',
  };

  /// The panel outline: glows when it can be picked as a target.
  void _panel(Canvas canvas, KutipKelapaGame g, KutipKelapa m, int i, Rect r, {required bool isTurn}) {
    final color = KutipKelapaGame.seatColors[i];
    final choosable = m.phase == KPhase.chooseTarget && m.targetChoices.contains(i);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(14));
    canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(rr, Paint()..color = m.seats[i].state == SeatState.busted ? const Color(0xFF3A2020) : const Color(0xFF223018));
    if (choosable) {
      final a = 0x60 + (sin(_time * 6) * 0x40).round();
      canvas.drawRRect(rr, Paint()..color = color.withAlpha(a));
    }
    canvas.drawRRect(
      rr,
      Paint()
        ..color = isTurn || choosable ? color : color.withAlpha(0x88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isTurn || choosable ? 3 : 1.5,
    );
  }

  /// A seat round the table: name, total, mini cards and how they're doing.
  void _drawSeat(Canvas canvas, KutipKelapaGame g, KutipKelapa m, int i, {required bool isTurn}) {
    final r = g.panelOf(i);
    final s = m.seats[i];
    _panel(canvas, g, m, i, r, isTurn: isTurn);
    canvas.drawCircle(Offset(r.left + 12, r.top + 14), 6, Paint()..color = KutipKelapaGame.seatColors[i]);
    _leftText(canvas, '${g.nameOf(i)}${g.isFriend[i] ? '' : '🤖'}', Offset(r.left + 22, r.top + 14), 12, maxWidth: 52);
    drawCenteredText(canvas, '${s.total}', Offset(r.right - 18, r.top + 14), color: const Color(0xFFFFE082), size: 14);

    final cards = [for (final v in s.numbers) KCard.n(v), ...s.bonuses, if (s.hasTangga) const KCard.tangga()];
    final step = cards.length <= 5 ? 18.0 : 88 / cards.length;
    final startX = r.center.dx - (cards.length - 1) * step / 2;
    final last = g.lastDraw;
    for (var k = 0; k < cards.length; k++) {
      final rect = Rect.fromCenter(center: Offset(startX + k * step, r.top + 46), width: 17, height: 24);
      g.cardSpots.add((rect, cards[k]));
      final isNew = last != null && last.seat == i && g.drawAge < KutipKelapaGame.flyTime && k == _newIndex(s, last.card);
      if (isNew) {
        _flyingCard(canvas, g, rect, cards[k], true, mini: true);
      } else {
        _card(canvas, rect, cards[k], mini: true, bust: s.state == SeatState.busted && k == s.numbers.length - 1);
      }
    }
    drawCenteredText(canvas, _seatTag(s), Offset(r.center.dx, r.bottom - 13), color: s.state == SeatState.busted ? const Color(0xFFFF8A80) : const Color(0xDDFFFFFF), size: 12);
  }

  /// Where the newest card sits in a seat's card list, or -1.
  int _newIndex(KSeat s, KCard card) {
    if (card.kind == CardKind.number) return s.numbers.length - 1;
    if (card.kind == CardKind.tangga) return s.hasTangga ? s.numbers.length + s.bonuses.length : -1;
    if (card.kind == CardKind.plus || card.kind == CardKind.times2) return s.numbers.length + s.bonuses.length - 1;
    return -1;
  }

  /// The bottom seat: whoever's turn it is, with big cards.
  void _drawHand(Canvas canvas, KutipKelapaGame g, KutipKelapa m, int i, {required bool isTurn}) {
    const r = KutipKelapaGame.handPanel;
    final s = m.seats[i];
    final color = KutipKelapaGame.seatColors[i];
    _panel(canvas, g, m, i, r, isTurn: isTurn);
    canvas.drawCircle(Offset(r.left + 18, r.top + 18), 8, Paint()..color = color);
    _leftText(canvas, '${g.nameOf(i)}${g.isFriend[i] ? '' : ' 🤖'}', Offset(r.left + 32, r.top + 18), 17, color: color);
    drawCenteredText(canvas, 'Total ${s.total}', Offset(r.right - 52, r.top + 18), color: const Color(0xFFFFE082), size: 14);
    drawCenteredText(canvas, '${_seatTag(s)} · ${s.numbers.toSet().length}/7', Offset(r.center.dx, r.top + 18), color: s.state == SeatState.busted ? const Color(0xFFFF8A80) : const Color(0xDDFFFFFF), size: 13);

    final last = g.lastDraw;
    final flying = last != null && last.seat == i && g.drawAge < KutipKelapaGame.flyTime;
    final n = s.numbers.length;
    const cw = 50.0, ch = 70.0;
    final gap = n <= 7 ? 54.0 : 380 / n;
    for (var k = 0; k < n; k++) {
      final center = Offset((k - (n - 1) / 2) * gap, r.top + 78);
      final isNew = flying && last.card.kind == CardKind.number && k == n - 1;
      final bust = s.state == SeatState.busted && k == n - 1;
      final rect = Rect.fromCenter(center: center, width: cw, height: ch);
      g.cardSpots.add((rect, KCard.n(s.numbers[k])));
      _flyingCard(canvas, g, rect, KCard.n(s.numbers[k]), isNew, bust: bust);
    }
    if (n == 0) drawCenteredText(canvas, 'No coconuts yet', Offset(0, r.top + 78), color: const Color(0x66FFFFFF), size: 14, weight: FontWeight.w600);

    final extras = [...s.bonuses, if (s.hasTangga) const KCard.tangga()];
    for (var k = 0; k < extras.length; k++) {
      final center = Offset((k - (extras.length - 1) / 2) * 42.0, r.top + 140);
      final isNew = flying && k == extras.length - 1 && last.card == extras[k];
      final rect = Rect.fromCenter(center: center, width: 36, height: 44);
      g.cardSpots.add((rect, extras[k]));
      _flyingCard(canvas, g, rect, extras[k], isNew);
    }
  }

  /// Draws [card] in [r]; if [isNew], it flies in from the pile and flips.
  void _flyingCard(Canvas canvas, KutipKelapaGame g, Rect r, KCard card, bool isNew, {bool bust = false, bool mini = false}) {
    if (!isNew) {
      _card(canvas, r, card, bust: bust, mini: mini);
      return;
    }
    final t = Curves.easeOutCubic.transform((g.drawAge / KutipKelapaGame.flyTime).clamp(0.0, 1.0));
    final center = Offset.lerp(pileAt, r.center, t)!;
    // Flip: shrink to an edge half way, then open up face first.
    final flip = (t * 2 - 1).abs();
    final rr = Rect.fromCenter(center: center, width: max(1.0, r.width * flip), height: r.height * (0.85 + 0.15 * t));
    if (t < 0.5) {
      _cardBack(canvas, rr);
    } else {
      _card(canvas, rr, card, bust: bust, mini: mini);
    }
  }

  static const List<Color> _numberColors = [
    Color(0xFF7B5E57), Color(0xFF8D6E63), Color(0xFFC0A060), Color(0xFF9E9D24), Color(0xFF558B2F), Color(0xFF00897B), Color(0xFF0277BD),
    Color(0xFF3949AB), Color(0xFF6A1B9A), Color(0xFFAD1457), Color(0xFFC62828), Color(0xFFEF6C00), Color(0xFF4E342E),
  ];

  void _cardBack(Canvas canvas, Rect r) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(r.shortestSide * 0.16));
    canvas.drawRRect(rr.shift(const Offset(0, 2)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF5D4037));
    canvas.drawRRect(rr.deflate(3), Paint()
      ..color = const Color(0xFFD7B57A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    if (r.width > 14) drawCenteredText(canvas, '🥥', r.center, size: r.width * 0.42);
  }

  /// A face-up card. [mini] is the small version used in the seat rows.
  void _card(Canvas canvas, Rect r, KCard card, {bool mini = false, bool bust = false}) {
    final radius = Radius.circular(r.shortestSide * 0.16);
    final rr = RRect.fromRectAndRadius(r, radius);
    final (Color face, Color ink, String icon, String label) = switch (card.kind) {
      CardKind.number => (const Color(0xFFFFF8E7), _numberColors[card.value.clamp(0, 12)], '🥥', '${card.value}'),
      CardKind.plus => (const Color(0xFFFFE082), const Color(0xFF6D4C00), '🍈', '+${card.value}'),
      CardKind.times2 => (const Color(0xFFFFD54F), const Color(0xFF8D5A00), '✨', '×2'),
      CardKind.hujan => (const Color(0xFF64B5F6), const Color(0xFF0D2A4A), '🌧️', 'Hujan'),
      CardKind.ribut => (const Color(0xFFB39DDB), const Color(0xFF2A1458), '⛈️', 'Ribut'),
      CardKind.tangga => (const Color(0xFFA5D6A7), const Color(0xFF1B4D20), '🪜', 'Tangga'),
    };
    if (!mini) canvas.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = const Color(0x66000000));
    canvas.drawRRect(rr, Paint()..color = bust ? const Color(0xFFFFCDD2) : face);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = bust ? const Color(0xFFD32F2F) : ink.withAlpha(0xAA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = mini ? 1.2 : 2,
    );
    if (r.width < 8) return;
    if (mini) {
      final short = card.kind == CardKind.number ? label : (card.isAction ? icon : label);
      drawCenteredText(canvas, short, r.center, color: ink, size: r.width * (short.length > 2 ? 0.42 : 0.6));
      return;
    }
    final big = card.kind == CardKind.number || card.kind == CardKind.plus || card.kind == CardKind.times2;
    if (big) {
      // Corner marks, then the big value with its icon above.
      if (r.width > 36) {
        drawCenteredText(canvas, label, r.topLeft.translate(r.width * 0.2, r.height * 0.13), color: ink, size: r.width * 0.2);
        drawCenteredText(canvas, label, r.bottomRight.translate(-r.width * 0.2, -r.height * 0.13), color: ink, size: r.width * 0.2);
      }
      drawCenteredText(canvas, icon, r.center.translate(0, -r.height * 0.17), size: r.width * 0.3);
      drawCenteredText(canvas, label, r.center.translate(0, r.height * 0.14), color: ink, size: r.width * (label.length > 2 ? 0.34 : 0.46));
    } else {
      drawCenteredText(canvas, icon, r.center.translate(0, -r.height * 0.1), size: r.width * 0.42);
      drawCenteredText(canvas, label, r.center.translate(0, r.height * 0.26), color: ink, size: r.width * 0.2);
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
    if (over) {
      _button(canvas, KutipKelapaGame.rematchButton, '🔁 Rematch', fill: const Color(0xFFF9A825), text: const Color(0xFF3E2723), size: 20);
      _button(canvas, KutipKelapaGame.finishButton, 'Finish', fill: const Color(0xFF8D6E3F), size: 20);
    } else {
      drawCenteredText(canvas, 'Tap for the next round', const Offset(0, 250), color: const Color(0xCCFFFFFF), size: 17, weight: FontWeight.w600);
    }
  }

  void _leftText(Canvas canvas, String text, Offset left, double size, {Color color = const Color(0xFFFFFFFF), double maxWidth = 230}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    tp.paint(canvas, left - Offset(0, tp.height / 2));
  }
}


/// Coconut-coloured confetti raining down for a Panjat Juara.
class Confetti extends Component with HasGameReference<KutipKelapaGame> {
  Confetti({int? seed}) : _rng = Random(seed);

  static const double life = 2.4;
  static const List<Color> colors = [Color(0xFFFFD447), Color(0xFF8BC34A), Color(0xFFFF7043), Color(0xFF6D4C2F), Color(0xFFFFF8E7), Color(0xFF42A5F5)];

  final Random _rng;
  final List<Offset> _pos = [];
  final List<Offset> _vel = [];
  final List<double> _spin = [];
  final List<Color> _color = [];
  double _t = 0;

  @override
  void onMount() {
    super.onMount();
    for (var i = 0; i < 70; i++) {
      _pos.add(Offset(-210 + _rng.nextDouble() * 420, -420 - _rng.nextDouble() * 200));
      _vel.add(Offset(-40 + _rng.nextDouble() * 80, 260 + _rng.nextDouble() * 220));
      _spin.add(_rng.nextDouble() * pi * 2);
      _color.add(colors[i % colors.length]);
    }
  }

  @override
  void update(double dt) {
    _t += dt;
    for (var i = 0; i < _pos.length; i++) {
      _pos[i] += _vel[i] * dt;
      _spin[i] += dt * 6;
    }
    if (_t >= life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final fade = _t < life - 0.5 ? 1.0 : (life - _t) / 0.5;
    for (var i = 0; i < _pos.length; i++) {
      canvas.save();
      canvas.translate(_pos[i].dx, _pos[i].dy);
      canvas.rotate(_spin[i]);
      final w = 6 + 4 * sin(_spin[i]).abs();
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: w, height: 12), Paint()..color = _color[i].withAlpha((255 * fade).round().clamp(0, 255)));
      canvas.restore();
    }
  }
}

/// A coconut falling off the tree when someone falls, with a thud.
class FallingCoconut extends Component with HasGameReference<KutipKelapaGame> {
  FallingCoconut({required Vector2 at, required this.value}) : _pos = at.toOffset();

  final int value;
  Offset _pos;
  double _vy = -220;
  double _t = 0;
  bool _thudded = false;

  @override
  void update(double dt) {
    _t += dt;
    _vy += 1400 * dt;
    _pos = _pos.translate(30 * dt, _vy * dt);
    if (!_thudded && _t > 0.55) {
      _thudded = true;
      game.sfx(Sfx.thud, volume: 0.8);
    }
    if (_t > 1.4) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    canvas.translate(_pos.dx, _pos.dy);
    canvas.rotate(_t * 7);
    canvas.drawCircle(Offset.zero, 22, Paint()..color = const Color(0xFF6D4C2F));
    canvas.drawCircle(const Offset(-7, -7), 7, Paint()..color = const Color(0x33FFFFFF));
    for (final d in const [Offset(-5, -10), Offset(5, -10), Offset(0, -3)]) {
      canvas.drawCircle(d, 2, Paint()..color = const Color(0xFF3E2716));
    }
    drawCenteredText(canvas, '$value', const Offset(0, 6), color: const Color(0xFFFFF3E0), size: 14);
    canvas.restore();
  }
}
