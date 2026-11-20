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
import 'last_card_logic.dart';

/// A card gliding across the table.
class CardFlight {
  CardFlight(this.face, this.from, this.to, {this.delay = 0, this.onDone, this.duration = 0.3});

  /// The face to show, or null to show a card back.
  final CardFace? face;
  final Vector2 from;
  final Vector2 to;
  double delay;
  final void Function()? onDone;
  double t = 0;
  final double duration;
  bool get done => t >= duration;
  Vector2 get position => from + (to - from) * Curves.easeOutCubic.transform((t / duration).clamp(0.0, 1.0));
}

/// Last Card and its variations: match colours and numbers, use action
/// cards, and be first to empty your hand. You against three computers.
class LastCardGame extends FlameGame with TapCallbacks, MiniGame<World> {
  LastCardGame({this.variant = LcVariant.classic, Random? rng}) : table = LastCard(variant: variant, rng: rng), ai = LastCardAi(rng: rng);

  static final Vector2 viewSize = Vector2(420, 760);
  static const double cardW = 60, cardH = 88;
  static const double handY = 282;
  static final Vector2 drawPos = Vector2(-50, -30);
  static final Vector2 discardPos = Vector2(50, -30);
  static final Vector2 passButton = Vector2(-105, 178);
  static final Vector2 callButton = Vector2(105, 178);
  static final List<Vector2> seats = [Vector2(0, handY), Vector2(-160, -40), Vector2(0, -250), Vector2(160, -40)];
  static const List<String> names = ['You', 'Ali', 'Mei', 'Siva'];

  final LcVariant variant;
  final LastCard table;
  final LastCardAi ai;
  final ValueNotifier<String> status = ValueNotifier('');

  final List<CardFlight> flights = [];

  /// The card being played, hidden from its hand while it flies.
  int? hiddenId;

  /// A wild waiting for you to choose its colour.
  PlayCard? pendingWild;

  /// A card waiting for you to choose a player (a swap or a targeted +2).
  PlayCard? pendingTarget;

  /// Who last added to the draw stack, for scoring.
  int? _lastStacker;
  double _aiTimer = 0;

  /// Seconds left of a pause after a big moment (a swap, a flip, a +4), so
  /// you can see what happened before the next computer moves.
  double hold = 0;

  /// How long a computer thinks before its move, and how long its card takes
  /// to reach the pile.
  static const double thinkTime = 1.15;
  static const double computerFlight = 0.6;

  /// A line describing the last move, shown on the table until the next one.
  String lastMove = '';
  double lastMoveAge = 9;
  double? _endTimer;
  String banner = '';
  int cardsPlayed = 0;
  double time = 0;

  /// Seconds since the last flip, for the flash.
  double flipFlash = 9;

  /// A computer waiting to jump in: who, with what, and how long until
  /// they react.
  (int, PlayCard)? _jumper;
  double _jumpTimer = 0;
  int jumpIns = 0;

  @override
  String get scoreKey => scoreKeyFor(variant);

  static String scoreKeyFor(LcVariant variant) => switch (variant) {
    LcVariant.classic => 'last_card',
    LcVariant.swap70 => 'last_card_swap',
    LcVariant.allWild => 'last_card_wild',
    LcVariant.savage => 'last_card_savage',
    LcVariant.lightDark => 'last_card_dual',
    LcVariant.jumpIn => 'last_card_jump',
    LcVariant.stacking => 'last_card_stack',
    LcVariant.drawUntil => 'last_card_draw',
  };

  @override
  Color backgroundColor() => const Color(0xFF0B5D3B);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(LastCardView());
    await loadBest();
    resetGame();
  }

  @override
  void resetGame() {
    table.reset();
    flights.clear();
    hiddenId = null;
    pendingWild = null;
    pendingTarget = null;
    _lastStacker = null;
    _aiTimer = 0;
    hold = 0;
    lastMove = '';
    lastMoveAge = 9;
    _endTimer = null;
    banner = '';
    cardsPlayed = 0;
    flipFlash = 9;
    _jumper = null;
    jumpIns = 0;
    _announce();
  }

  /// Cards in your hand you could jump in with right now.
  Set<int> get yourJumpCards {
    if (busy || choosing || _endTimer != null || isGameOver.value || table.current == 0 && table.drawnCard != null) return {};
    return table.jumpCards(0).map((c) => c.id).toSet();
  }

  bool get busy => flights.any((f) => f.onDone != null);
  bool get choosing => pendingWild != null || pendingTarget != null;
  bool get yourTurn => table.current == 0 && table.winner == null && !table.eliminated[0] && !busy && _endTimer == null && !isGameOver.value;

  bool get canCall => yourTurn && !choosing && table.hands[0].length == 2 && !table.called[0] && table.playable.isNotEmpty;
  bool get canPass => yourTurn && !choosing && table.drawnCard != null;

  void _announce() {
    if (table.winner != null || _endTimer != null) return;
    if (table.current == 0) {
      if (pendingWild != null) {
        status.value = 'Choose a colour';
      } else if (pendingTarget != null) {
        status.value = table.face(pendingTarget!).kind == CardKind.targetedDrawTwo ? 'Tap a player to give +2' : 'Tap a player to swap hands with';
      } else if (table.stackAmount > 0) {
        status.value = table.playable.isEmpty ? '+${table.stackAmount} coming! Tap the deck to take it' : '+${table.stackAmount} coming! Stack or take it';
      } else if (table.drawnCard != null) {
        status.value = 'Play the card you drew, or pass';
      } else if (table.playable.isEmpty) {
        status.value = table.drawUntilPlayable ? 'No match: tap the deck to draw until one fits' : 'No match: tap the deck to draw';
      } else {
        status.value = 'Your turn';
      }
    } else {
      status.value = '${names[table.current]} is thinking…';
    }
  }

  /// Where each card in your hand sits, left to right.
  List<Vector2> handPositions() {
    final n = table.hands[0].length;
    if (n == 0) return [];
    final spacing = n == 1 ? 0.0 : min(52.0, (390 - cardW) / (n - 1));
    final left = -(n - 1) * spacing / 2;
    final raised = yourTurn && !choosing ? table.playable.map((c) => c.id).toSet() : yourJumpCards;
    return [
      for (var i = 0; i < n; i++) Vector2(left + i * spacing, handY - (raised.contains(table.hands[0][i].id) ? 16 : 0)),
    ];
  }

  static bool _inside(Vector2 p, Vector2 c, double w, double h) => (p.x - c.x).abs() <= w / 2 && (p.y - c.y).abs() <= h / 2;

  /// Centre of colour button [i] in the picker.
  static Vector2 colourChoice(int i) => Vector2((i - 1.5) * 64, 90);

  @override
  void onTapUp(TapUpEvent event) {
    if (paused) return;
    final p = camera.globalToLocal(event.canvasPosition);

    // Jump in with an identical card, whoever's turn it is.
    final jumps = yourJumpCards;
    if (jumps.isNotEmpty) {
      final pos = handPositions();
      for (var i = pos.length - 1; i >= 0; i--) {
        if (!_inside(p, pos[i], cardW, cardH)) continue;
        final c = table.hands[0][i];
        if (jumps.contains(c.id) && table.current != 0) {
          _jump(0, c);
          return;
        }
        break;
      }
    }
    if (!yourTurn) return;

    final wild = pendingWild;
    if (wild != null) {
      for (var i = 0; i < 4; i++) {
        if (p.distanceTo(colourChoice(i)) < 30) {
          pendingWild = null;
          _play(0, wild, colour: table.activeColours[i]);
          return;
        }
      }
      return;
    }
    final targeted = pendingTarget;
    if (targeted != null) {
      for (var s = 1; s < LastCard.players; s++) {
        if (!table.eliminated[s] && p.distanceTo(seats[s]) < 70) {
          pendingTarget = null;
          _play(0, targeted, target: s);
          return;
        }
      }
      return;
    }

    if (canCall && _inside(p, callButton, 130, 44)) {
      table.callLastCard();
      buzz();
      sfx(Sfx.ding);
      world.add(FloatingText('Last Card!', at: seats[0] - Vector2(0, 80), color: const Color(0xFFFFD447), fontSize: 26));
      _announce();
      return;
    }
    if (canPass && _inside(p, passButton, 110, 44)) {
      table.pass();
      _announce();
      return;
    }
    if (table.drawnCard == null && _inside(p, drawPos, cardW + 8, cardH + 8)) {
      _drawForTurn();
      return;
    }

    // Topmost card under the finger.
    final pos = handPositions();
    for (var i = pos.length - 1; i >= 0; i--) {
      if (!_inside(p, pos[i], cardW, cardH)) continue;
      final c = table.hands[0][i];
      if (!table.playable.contains(c)) {
        buzz();
        sfx(Sfx.error, volume: 0.4);
        return;
      }
      if (table.needsColour(c)) {
        pendingWild = c;
      } else if (table.needsTarget(c)) {
        pendingTarget = c;
      } else {
        _play(0, c);
      }
      _announce();
      return;
    }
  }

  void _jump(int who, PlayCard c) {
    _jumper = null;
    hiddenId = c.id;
    final from = who == 0 ? handPositions()[table.hands[0].indexOf(c)] : seats[who];
    sfx(Sfx.punch);
    world.add(FloatingText('Jump in!', at: _labelSpot(who), color: const Color(0xFFFFD447), fontSize: 24));
    if (who == 0) {
      jumpIns++;
      addScore(10);
      buzz(heavy: true);
    }
    flights.add(CardFlight(table.face(c), from.clone(), discardPos.clone(), duration: who == 0 ? 0.3 : computerFlight, onDone: () {
      hiddenId = null;
      // Someone else may have played first while it flew; then it's too late.
      if (!table.jumpCards(who).contains(c)) {
        _announce();
        return;
      }
      _effects(table.jumpIn(who, c));
      lastMove = lastMove.replaceFirst(' played ', ' jumped in with ');
    }));
  }

  void _drawForTurn() {
    final who = table.current;
    final stack = table.stackAmount;
    table.drawForTurn();
    final drawn = table.lastDrawn;
    sfx(drawn.length > 2 ? Sfx.shuffle : Sfx.card);
    for (var k = 0; k < drawn.length; k++) {
      flights.add(CardFlight(who == 0 ? table.face(drawn[k]) : null, drawPos.clone(), seats[who].clone(), delay: 0.07 * k));
    }
    if (stack > 0) {
      world.add(FloatingText('+${drawn.length}', at: _labelSpot(who), color: const Color(0xFFFFFFFF), fontSize: 26));
      if (who == 0) {
        shake(7);
      } else if (_lastStacker == 0) {
        addScore(drawn.length * 5);
      }
      _lastStacker = null;
    } else if (drawn.length > 2) {
      world.add(FloatingText('Drew ${drawn.length}', at: _labelSpot(who), color: const Color(0xFFFFFFFF), fontSize: 18));
    }
    final n = drawn.length;
    _log('${names[who]} drew $n card${n == 1 ? '' : 's'}${stack > 0 ? ' from the stack' : ''}');
    if (stack > 0 || n > 2) hold = max(hold, 0.6 + 0.08 * n);
    _aiTimer = 0;
    _afterAction();
  }

  void _play(int who, PlayCard c, {CardColour? colour, int? target}) {
    hiddenId = c.id;
    final from = who == 0 ? handPositions()[table.hands[0].indexOf(c)] : seats[who];
    flights.add(CardFlight(table.face(c), from.clone(), discardPos.clone(), duration: who == 0 ? 0.3 : computerFlight, onDone: () => _land(c, colour, target)));
  }

  /// Where to put a message about player [p].
  Vector2 _labelSpot(int p) => seats[p] - Vector2(0, p == 0 ? 90 : -50);

  void _land(PlayCard c, CardColour? colour, int? target) {
    hiddenId = null;
    final r = table.play(c, colour: colour, target: target);
    _effects(r);
  }

  void _effects(PlayResult r) {
    final victim = r.victim;
    final c = r.card;
    final who = r.player;
    sfx(Sfx.card);
    _log(_describePlay(r));
    if (who != 0) hold = max(hold, 0.35);
    if (who == 0) {
      cardsPlayed++;
      addScore(2);
      buzz();
    }
    if (r.calledLastCard && who != 0) {
      world.add(FloatingText('Last Card!', at: _labelSpot(who), color: const Color(0xFFFFD447), fontSize: 20));
    }
    if (r.penalty > 0) {
      world.add(FloatingText(who == 0 ? 'Forgot to call! +2' : '${names[who]} forgot! +2', at: _labelSpot(who), color: const Color(0xFFFF8A80), fontSize: 18));
      for (var k = 0; k < r.penalty; k++) {
        flights.add(CardFlight(null, drawPos.clone(), seats[who].clone(), delay: 0.1 * k));
      }
      if (who == 0) shake(5);
    }
    if (table.needsColour(c) || r.flipped) {
      world.add(Burst(at: discardPos.clone(), color: LastCardView.colourOf(table.activeColour), count: 18, speed: 160));
    }
    if (r.flipped) {
      flipFlash = 0;
      shake(6);
      sfx(Sfx.powerup);
      world.add(FloatingText(table.darkSide ? 'Dark side!' : 'Back to light!', at: Vector2(0, -130), color: const Color(0xFFFFFFFF), fontSize: 26));
    }
    if (r.stacked > 0) {
      _lastStacker = who;
      sfx(Sfx.hit);
      world.add(FloatingText('Stack +${r.stacked}', at: Vector2(0, -130), color: const Color(0xFFFFD447), fontSize: 24));
    }
    if (victim != null) {
      sfx(Sfx.shuffle);
      world.add(FloatingText('+${r.victimDrew}', at: _labelSpot(victim), color: const Color(0xFFFFFFFF), fontSize: 26));
      for (var k = 0; k < r.victimDrew; k++) {
        flights.add(CardFlight(null, drawPos.clone(), seats[victim].clone(), delay: 0.06 * k));
      }
      if (victim == 0) {
        shake(6);
      } else if (who == 0) {
        addScore(r.victimDrew * 5);
      }
    } else if (r.skipped != null) {
      sfx(Sfx.swing, volume: 0.6);
      world.add(FloatingText('Skipped!', at: _labelSpot(r.skipped!), color: const Color(0xFFFFFFFF), fontSize: 20));
    }
    if (r.skipEveryone) world.add(FloatingText('Skip everyone!', at: Vector2(0, -130), color: const Color(0xFFFFFFFF), fontSize: 22));
    if (r.reversed && r.stacked == 0) sfx(Sfx.whoosh, volume: 0.6);
    if (r.reversed && r.stacked == 0) world.add(FloatingText('Reverse!', at: Vector2(0, -160), color: const Color(0xFFFFFFFF), fontSize: 22));
    if (r.discarded > 0) world.add(FloatingText('Dropped ${r.discarded} more!', at: _labelSpot(who), color: const Color(0xFFB9F6CA), fontSize: 18));
    if (r.swappedWith != null) {
      sfx(Sfx.shuffle);
      final other = r.swappedWith!;
      world.add(FloatingText('${names[who]} swapped with ${names[other]}', at: Vector2(0, -130), color: const Color(0xFFFFFFFF), fontSize: 22, rise: 20, life: 2.2));
      _swapFlights(who, other);
      hold = max(hold, 1.8);
      shake(4);
    }
    if (r.rotated) {
      sfx(Sfx.shuffle);
      world.add(FloatingText('Hands passed on!', at: Vector2(0, -130), color: const Color(0xFFFFFFFF), fontSize: 22, rise: 20, life: 2.2));
      for (var p = 0; p < LastCard.players; p++) {
        _swapFlights(p, (p + table.direction + LastCard.players) % LastCard.players, oneWay: true);
      }
      hold = max(hold, 1.8);
    }
    if (r.flipped) hold = max(hold, 1.2);
    if (victim != null || r.penalty > 0 || r.stacked > 0) hold = max(hold, 0.9);
    if (r.skipped != null || r.skipEveryone || r.reversed) hold = max(hold, 0.7);
    _aiTimer = 0;
    _afterAction();
  }

  void _log(String text) {
    lastMove = text;
    lastMoveAge = 0;
  }

  /// Card backs flying between two seats, so a swap can be seen.
  void _swapFlights(int a, int b, {bool oneWay = false}) {
    for (var k = 0; k < 4; k++) {
      flights.add(CardFlight(null, seats[a].clone(), seats[b].clone(), delay: 0.08 * k, duration: 0.7));
      if (!oneWay) flights.add(CardFlight(null, seats[b].clone(), seats[a].clone(), delay: 0.08 * k, duration: 0.7));
    }
  }

  String _describePlay(PlayResult r) {
    final who = r.player;
    final f = table.face(r.card);
    var text = '${names[who]} played ${cardName(f)}';
    if (table.needsColour(r.card)) text += ' → ${table.activeColour.name.toUpperCase()}';
    final v = r.victim;
    if (r.swappedWith != null) {
      text = '${names[who]} swapped hands with ${names[r.swappedWith!]}!';
    } else if (r.rotated) {
      text = '${names[who]} played 0: everyone passed their hand on';
    } else if (v != null) {
      text += ' · ${names[v]} ${v == 0 ? 'draw' : 'draws'} ${r.victimDrew}';
    } else if (r.skipped != null) {
      text += ' · ${names[r.skipped!]} ${r.skipped == 0 ? 'are' : 'is'} skipped';
    }
    return text;
  }

  /// A readable name for a card, like "Red 7" or "Wild +4".
  static String cardName(CardFace f) {
    final colour = f.isWild ? '' : '${f.colour.name[0].toUpperCase()}${f.colour.name.substring(1)} ';
    final kind = switch (f.kind) {
      CardKind.number => '${f.number}',
      CardKind.skip => 'Skip',
      CardKind.reverse => 'Reverse',
      CardKind.drawTwo => '+2',
      CardKind.wild => 'Wild',
      CardKind.wildDrawFour => 'Wild +4',
      CardKind.drawOne => '+1',
      CardKind.drawFive => '+5',
      CardKind.skipEveryone => 'Skip Everyone',
      CardKind.flip => 'Flip',
      CardKind.wildDrawTwo => 'Wild +2',
      CardKind.wildDrawColour => 'Wild Draw Colour',
      CardKind.drawFour => '+4',
      CardKind.discardAll => 'Discard All',
      CardKind.wildReverseDrawFour => 'Wild Reverse +4',
      CardKind.wildDrawSix => 'Wild +6',
      CardKind.wildDrawTen => 'Wild +10',
      CardKind.doubleSkip => 'Double Skip',
      CardKind.targetedDrawTwo => 'Targeted +2',
      CardKind.swapHands => 'Swap Hands',
    };
    return '$colour$kind';
  }

  /// Gives a computer holding a copy of the new top card the chance to
  /// jump in, after a human-ish reaction time.
  void _watchForJumps() {
    _jumper = null;
    if (!table.jumpIns || table.winner != null) return;
    final rng = Random();
    for (var p = 1; p < LastCard.players; p++) {
      if (p == table.current) continue;
      final cards = table.jumpCards(p);
      if (cards.isNotEmpty && rng.nextDouble() < 0.7) {
        _jumper = (p, cards.first);
        _jumpTimer = 0.45 + rng.nextDouble() * 0.6;
        return;
      }
    }
  }

  /// Checks for knockouts and the end of the round after any move.
  void _afterAction() {
    _watchForJumps();
    for (final p in table.knockedOut) {
      world.add(FloatingText(p == 0 ? 'Knocked out!' : '${names[p]} is out!', at: _labelSpot(p), color: const Color(0xFFFF5252), fontSize: 24));
      world.add(Burst(at: seats[p].clone(), color: const Color(0xFFFF5252), count: 26, speed: 200, size: 5));
      if (p != 0) addScore(50);
      sfx(p == 0 ? Sfx.lose : Sfx.explosion, volume: 0.7);
    }
    final playerOut = table.knockedOut.contains(0);
    table.knockedOut.clear();
    final w = table.winner;
    if (w != null) {
      _finish(w);
    } else if (playerOut) {
      banner = 'Knocked out!';
      status.value = banner;
      shake(12);
      _endTimer = 0;
    } else {
      _announce();
    }
  }

  void _finish(int who) {
    if (who == 0) {
      final prize = table.pointsAgainst(0) + 50;
      addScore(prize);
      sfx(Sfx.win);
      banner = 'You win! +$prize';
      world.add(Burst(at: discardPos.clone(), color: const Color(0xFFFFD447), count: 50, speed: 280, size: 6));
    } else {
      banner = '${names[who]} wins';
      sfx(Sfx.lose);
    }
    status.value = banner;
    _endTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    flipFlash += dt;
    lastMoveAge += dt;
    if (isGameOver.value) return;

    for (final f in flights.toList()) {
      if (f.delay > 0) {
        f.delay -= dt;
        continue;
      }
      f.t += dt;
      if (f.done) {
        flights.remove(f);
        f.onDone?.call();
      }
    }

    final end = _endTimer;
    if (end != null) {
      _endTimer = end + dt;
      if (_endTimer! > 2.2) endGame();
      return;
    }
    if (busy || table.winner != null) return;
    if (hold > 0) {
      hold -= dt;
      return;
    }

    final j = _jumper;
    if (j != null) {
      _jumpTimer -= dt;
      if (_jumpTimer <= 0) {
        _jumper = null;
        if (table.jumpCards(j.$1).contains(j.$2)) {
          _jump(j.$1, j.$2);
          return;
        }
      }
    }
    if (table.current == 0) return;

    // A computer's turn.
    _aiTimer += dt;
    if (_aiTimer < thinkTime) return;
    _aiTimer = 0;
    final who = table.current;
    final hand = table.hands[who];
    if (hand.length == 2 && ai.remembersToCall()) table.callLastCard();
    final pick = ai.choose(table);
    if (pick != null) {
      _play(
        who,
        pick,
        colour: table.needsColour(pick) ? ai.pickColour(table, hand.where((c) => c != pick).toList()) : null,
        target: table.needsTarget(pick) ? ai.pickTarget(table) : null,
      );
    } else if (table.drawnCard == null) {
      _drawForTurn();
    } else {
      table.pass();
      _announce();
    }
  }
}

class LastCardView extends Component with HasGameReference<LastCardGame> {
  static Color colourOf(CardColour c) => switch (c) {
    CardColour.red => const Color(0xFFE53935),
    CardColour.yellow => const Color(0xFFFBC02D),
    CardColour.green => const Color(0xFF43A047),
    CardColour.blue => const Color(0xFF1E88E5),
    CardColour.pink => const Color(0xFFEC407A),
    CardColour.teal => const Color(0xFF00ACC1),
    CardColour.orange => const Color(0xFFFF7043),
    CardColour.purple => const Color(0xFF7E57C2),
    CardColour.wild => const Color(0xFF263238),
  };

  @override
  void render(Canvas canvas) {
    final g = game;
    final t = g.table;
    final view = g.camera.visibleWorldRect;
    final dark = t.darkSide;

    // Felt with a soft spotlight; the dark side turns the table purple.
    final felt = dark ? const [Color(0xFF1E1035), Color(0xFF2A1748), Color(0xFF35205A)] : const [Color(0xFF0B5D3B), Color(0xFF0E6B45), Color(0xFF117A4F)];
    canvas.drawRect(view, Paint()..color = felt[0]);
    canvas.drawCircle(const Offset(0, -30), 230, Paint()..color = felt[1]);
    canvas.drawCircle(const Offset(0, -30), 150, Paint()..color = felt[2]);
    if (g.flipFlash < 0.4) canvas.drawRect(view, Paint()..color = Color.fromRGBO(255, 255, 255, 0.5 * (1 - g.flipFlash / 0.4)));

    _direction(canvas, t.direction, g.time);

    // Draw pile. Two-sided cards show their other side on the back.
    for (var k = 3; k >= 0; k--) {
      final at = LastCardGame.drawPos.toOffset().translate(-k * 1.5, -k * 1.5);
      if (t.variant == LcVariant.lightDark && t.drawPile.isNotEmpty) {
        drawCardFace(canvas, at, t.drawPile.last.face(!dark), LastCardGame.cardW, LastCardGame.cardH, dark: !dark, corners: false);
      } else {
        drawCardBack(canvas, at, LastCardGame.cardW, LastCardGame.cardH);
      }
    }
    final mustDraw = g.yourTurn && t.drawnCard == null && !g.choosing && t.playable.isEmpty;
    if (mustDraw || (g.yourTurn && t.stackAmount > 0 && !g.choosing)) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: LastCardGame.drawPos.toOffset(), width: LastCardGame.cardW + 10, height: LastCardGame.cardH + 10), const Radius.circular(12)),
        Paint()
          ..color = const Color(0xFFFFD447).withValues(alpha: 0.5 + 0.4 * sin(g.time * 6))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // Discard pile with a glow in the colour to match.
    final glow = colourOf(t.activeColour);
    canvas.drawCircle(LastCardGame.discardPos.toOffset(), 58, Paint()..color = glow.withValues(alpha: t.variant == LcVariant.allWild ? 0.15 : 0.35));
    if (t.discard.length > 1) {
      drawCardFace(canvas, LastCardGame.discardPos.toOffset().translate(-4, 3), t.face(t.discard[t.discard.length - 2]), LastCardGame.cardW, LastCardGame.cardH, dark: dark, angle: -0.12);
    }
    drawCardFace(canvas, LastCardGame.discardPos.toOffset(), t.topFace, LastCardGame.cardW, LastCardGame.cardH, dark: dark, angle: 0.05);
    if (t.topFace.isWild && t.variant != LcVariant.allWild) {
      drawCenteredText(canvas, t.activeColour.name.toUpperCase(), LastCardGame.discardPos.toOffset().translate(0, 60), color: glow, size: 13);
    }
    if (t.stackAmount > 0) {
      final at = LastCardGame.discardPos.toOffset().translate(34, -44);
      canvas.drawCircle(at, 20, Paint()..color = const Color(0xFFD50000));
      drawCenteredText(canvas, '+${t.stackAmount}', at, size: 15);
    }

    for (var p = 1; p < LastCard.players; p++) {
      _opponent(canvas, p);
    }

    // Your hand.
    final pos = g.handPositions();
    final jumps = g.yourJumpCards;
    final playable = g.yourTurn && !g.choosing ? t.playable.map((c) => c.id).toSet() : <int>{};
    for (var i = 0; i < pos.length; i++) {
      final c = t.hands[0][i];
      if (c.id == g.hiddenId) continue;
      final dim = g.yourTurn && !g.choosing && !playable.contains(c.id);
      final chosen = c.id == t.drawnCard?.id || c.id == g.pendingWild?.id || c.id == g.pendingTarget?.id;
      final jump = t.current != 0 && jumps.contains(c.id);
      drawCardFace(canvas, pos[i].toOffset(), t.face(c), LastCardGame.cardW, LastCardGame.cardH, dark: dark, dim: dim, highlight: chosen || jump);
      if (jump) {
        drawCenteredText(canvas, 'JUMP!', pos[i].toOffset().translate(0, -LastCardGame.cardH / 2 - 12), color: const Color(0xFFFFD447), size: 13 + sin(g.time * 8));
      }
    }
    if (t.eliminated[0]) {
      drawCenteredText(canvas, 'OUT', Offset(0, LastCardGame.handY), color: const Color(0xFFFF5252), size: 30);
    } else if (t.current == 0 && t.winner == null) {
      drawCenteredText(canvas, 'Your turn', Offset(0, LastCardGame.handY + 60), color: const Color(0xFFFFD447), size: 14);
    }

    if (g.canPass) _button(canvas, LastCardGame.passButton, 'Pass', const Color(0xFF546E7A), 110);
    if (g.canCall) _button(canvas, LastCardGame.callButton, 'Last Card!', const Color(0xFFE53935), 130, pulse: g.time);

    for (final f in g.flights) {
      if (f.delay > 0) continue;
      final at = f.position.toOffset();
      final face = f.face;
      if (face != null) {
        drawCardFace(canvas, at, face, LastCardGame.cardW, LastCardGame.cardH, dark: dark);
      } else {
        drawCardBack(canvas, at, LastCardGame.cardW * 0.8, LastCardGame.cardH * 0.8);
      }
    }

    // The last move, so nothing a computer does goes unseen.
    if (g.lastMove.isNotEmpty && g.pendingWild == null) {
      const at = Offset(0, 122);
      final fresh = (1 - g.lastMoveAge / 0.6).clamp(0.0, 1.0);
      final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 384, height: 30), const Radius.circular(15));
      canvas.drawRRect(pill, Paint()..color = Color.lerp(const Color(0x66000000), const Color(0xCC3E2723), fresh)!);
      canvas.drawRRect(pill, Paint()
        ..color = Color.fromRGBO(255, 212, 71, 0.25 + 0.75 * fresh)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
      drawCenteredText(canvas, g.lastMove, at, size: g.lastMove.length > 44 ? 12 : 14, color: const Color(0xFFFFFFFF), weight: FontWeight.w800);
    }

    if (g.pendingWild != null) _colourPicker(canvas, t.activeColours);
    if (g.banner.isNotEmpty) drawBanner(canvas, g.banner, const Offset(0, -130), fill: const Color(0xEE0B3D28));
  }

  void _opponent(Canvas canvas, int p) {
    final g = game;
    final t = g.table;
    final seat = LastCardGame.seats[p].toOffset();
    final labelY = p == 2 ? seat.dy + 46 : seat.dy + 62;
    if (t.eliminated[p]) {
      drawCenteredText(canvas, '${LastCardGame.names[p]} · OUT', Offset(seat.dx, labelY), color: const Color(0xFFFF8A80), size: 13);
      return;
    }
    final n = t.hands[p].length;
    final active = t.current == p && t.winner == null;
    const w = 34.0, h = 50.0;
    final shown = min(n, 8);
    final vertical = p != 2;
    for (var k = 0; k < shown; k++) {
      final off = (k - (shown - 1) / 2) * 9.0;
      final at = vertical ? seat.translate(0, off) : seat.translate(off * 1.6, 0);
      if (t.variant == LcVariant.lightDark) {
        // You can see the other side of everyone's cards.
        drawCardFace(canvas, at, t.hands[p][k].face(!t.darkSide), vertical ? h : w, vertical ? w : h, dark: !t.darkSide, corners: false);
      } else {
        drawCardBack(canvas, at, vertical ? h : w, vertical ? w : h);
      }
    }
    if (g.pendingTarget != null) {
      canvas.drawCircle(seat, 54 + sin(g.time * 6) * 3, Paint()
        ..color = const Color(0xFFFFD447)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
    final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(seat.dx, labelY), width: 84, height: 24), const Radius.circular(12));
    canvas.drawRRect(pill, Paint()..color = active ? const Color(0xFFFFD447) : const Color(0x55000000));
    drawCenteredText(canvas, '${LastCardGame.names[p]} · $n', Offset(seat.dx, labelY), color: active ? const Color(0xFF3E2723) : const Color(0xFFFFFFFF), size: 13);
    if (n == 1) {
      drawCenteredText(canvas, 'LAST CARD', Offset(seat.dx, labelY + 20), color: const Color(0xFFFF8A80), size: 11);
    } else if (t.knockouts && n >= 18) {
      drawCenteredText(canvas, '${LastCard.knockoutSize - n} to knockout', Offset(seat.dx, labelY + 20), color: const Color(0xFFFFAB91), size: 11);
    }
  }

  void _direction(Canvas canvas, int dir, double time) {
    final paint = Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    const r = 110.0;
    const c = Offset(0, -30);
    canvas.drawCircle(c, r, paint);
    for (var k = 0; k < 4; k++) {
      // Screen angles grow clockwise; play goes bottom → left → top → right.
      final a = k * pi / 2 + time * 0.6 * dir;
      final p = c + Offset(cos(a) * r, sin(a) * r);
      final tangent = Offset(-sin(a), cos(a)) * dir.toDouble();
      final normal = Offset(cos(a), sin(a));
      final tip = p + tangent * 9;
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo((p - tangent * 4 + normal * 7).dx, (p - tangent * 4 + normal * 7).dy)
          ..lineTo((p - tangent * 4 - normal * 7).dx, (p - tangent * 4 - normal * 7).dy)
          ..close(),
        Paint()..color = const Color(0x66FFFFFF),
      );
    }
  }

  void _button(Canvas canvas, Vector2 at, String text, Color colour, double width, {double? pulse}) {
    final grow = pulse == null ? 0.0 : sin(pulse * 6) * 3;
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at.toOffset(), width: width + grow, height: 42 + grow / 2), const Radius.circular(21));
    canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(r, Paint()..color = colour);
    drawCenteredText(canvas, text, at.toOffset(), size: 17);
  }

  void _colourPicker(Canvas canvas, List<CardColour> colours) {
    final mid = LastCardGame.colourChoice(0).toOffset().translate(96, 0);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: mid.translate(0, -8), width: 290, height: 92), const Radius.circular(20)), Paint()..color = const Color(0xE6102A1E));
    drawCenteredText(canvas, 'Pick a colour', mid.translate(0, -40), size: 13, color: const Color(0xFFE0E0E0));
    for (var i = 0; i < 4; i++) {
      final c = LastCardGame.colourChoice(i).toOffset();
      canvas.drawCircle(c, 26, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(c, 22, Paint()..color = colourOf(colours[i]));
    }
  }
}

/// Draws a card face centred on [c]. [dark] picks the dark-side palette
/// for the wild wheel.
void drawCardFace(
  Canvas canvas,
  Offset c,
  CardFace face,
  double w,
  double h, {
  bool dark = false,
  double angle = 0,
  bool dim = false,
  bool highlight = false,
  bool corners = true,
}) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
  final s = min(w, h);
  final radius = Radius.circular(s * 0.14);
  canvas.drawRRect(RRect.fromRectAndRadius(rect.shift(const Offset(2, 4)), radius), Paint()..color = const Color(0x55000000));
  canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), Paint()..color = dark ? const Color(0xFF2B2140) : const Color(0xFFFFF8E7));
  final inner = rect.deflate(s * 0.07);
  canvas.drawRRect(RRect.fromRectAndRadius(inner, Radius.circular(s * 0.1)), Paint()..color = LastCardView.colourOf(face.colour));

  // A lighter diamond behind the symbol.
  final dw = inner.width * 0.46, dh = inner.height * 0.36;
  canvas.drawPath(
    Path()
      ..moveTo(0, -dh)
      ..lineTo(dw, 0)
      ..lineTo(0, dh)
      ..lineTo(-dw, 0)
      ..close(),
    Paint()..color = const Color(0x33FFFFFF),
  );

  _symbol(canvas, Offset.zero, s * 0.42, face, dark);
  if (corners) {
    _symbol(canvas, Offset(inner.left + s * 0.13, inner.top + s * 0.15), s * 0.15, face, dark, small: true);
    canvas.save();
    canvas.translate(inner.right - s * 0.13, inner.bottom - s * 0.15);
    canvas.rotate(pi);
    _symbol(canvas, Offset.zero, s * 0.15, face, dark, small: true);
    canvas.restore();
  }

  if (dim) canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), Paint()..color = const Color(0x77000000));
  if (highlight) {
    canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(3), radius), Paint()
      ..color = const Color(0xFFFFD447)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
  }
  canvas.restore();
}

/// The card's symbol. [s] is roughly its half-size.
void _symbol(Canvas canvas, Offset c, double s, CardFace face, bool dark, {bool small = false}) {
  const white = Color(0xFFFFFFFF);
  void label(String text, double size, [Offset at = Offset.zero]) {
    drawCenteredText(canvas, text, c + at + const Offset(1, 1.5), color: const Color(0x66000000), size: size);
    drawCenteredText(canvas, text, c + at, color: white, size: size);
  }

  void wheel(double r) {
    final palette = dark ? LastCard.darkColours : LastCard.colours;
    for (var i = 0; i < 4; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -pi / 2 + i * pi / 2, pi / 2, true, Paint()..color = LastCardView.colourOf(palette[i]));
    }
    canvas.drawCircle(c, r, Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, r * 0.12));
  }

  Paint stroke(double width) => Paint()
    ..color = white
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.5, width)
    ..strokeCap = StrokeCap.round;

  void skipIcon(Offset at, double r) {
    final p = stroke(r * 0.32);
    canvas.drawCircle(c + at, r, p);
    canvas.drawLine(c + at + Offset(-r * 0.7, r * 0.7), c + at + Offset(r * 0.7, -r * 0.7), p);
  }

  void arrows(double r) {
    final p = stroke(r * 0.3);
    for (final dir in [-1.0, 1.0]) {
      final y = dir * r * 0.45;
      final a = c + Offset(-r * dir, y), b = c + Offset(r * dir, y);
      canvas.drawLine(a, b, p);
      canvas.drawLine(b, b + Offset(-r * 0.45 * dir, -r * 0.38), p);
      canvas.drawLine(b, b + Offset(-r * 0.45 * dir, r * 0.38), p);
    }
  }

  // Small corner marks are kept to short text so they stay readable.
  if (small) {
    final text = switch (face.kind) {
      CardKind.number => '${face.number}',
      CardKind.skip || CardKind.reverse => '',
      CardKind.flip => 'F',
      CardKind.skipEveryone => 'S!',
      CardKind.discardAll => 'D',
      CardKind.doubleSkip => '2S',
      CardKind.swapHands => 'SW',
      CardKind.targetedDrawTwo => '+2',
      CardKind.wild => 'W',
      CardKind.wildDrawColour => '+?',
      CardKind.wildReverseDrawFour => '+4',
      _ => '+${face.drawValue}',
    };
    if (face.kind == CardKind.skip) {
      skipIcon(Offset.zero, s * 0.55);
    } else if (face.kind == CardKind.reverse) {
      arrows(s * 0.6);
    } else {
      label(text, s * (text.length > 1 ? 1.1 : 1.5));
    }
    return;
  }

  switch (face.kind) {
    case CardKind.number:
      label('${face.number}', s * 1.35);
    case CardKind.drawOne || CardKind.drawTwo || CardKind.drawFour || CardKind.drawFive:
      label('+${face.drawValue}', s * 1.0);
    case CardKind.skip:
      skipIcon(Offset.zero, s * 0.6);
    case CardKind.reverse:
      arrows(s * 0.55);
    case CardKind.skipEveryone:
      skipIcon(Offset(0, -s * 0.15), s * 0.45);
      label('ALL', s * 0.42, Offset(0, s * 0.62));
    case CardKind.doubleSkip:
      skipIcon(Offset(-s * 0.3, -s * 0.2), s * 0.32);
      skipIcon(Offset(s * 0.3, s * 0.2), s * 0.32);
    case CardKind.flip:
      // Two curved arrows chasing each other.
      final p = stroke(s * 0.16);
      final r = Rect.fromCircle(center: c, radius: s * 0.5);
      canvas.drawArc(r, -pi * 0.9, pi * 0.75, false, p);
      canvas.drawArc(r, pi * 0.1, pi * 0.75, false, p);
      label('FLIP', s * 0.34, Offset(0, s * 0.85));
    case CardKind.discardAll:
      for (var k = 2; k >= 0; k--) {
        final r = Rect.fromCenter(center: c + Offset(k * s * 0.18 - s * 0.18, -k * s * 0.18 + s * 0.18), width: s * 0.6, height: s * 0.85);
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(s * 0.08)), Paint()..color = white.withValues(alpha: 0.5 + k * 0.2));
      }
      label('ALL', s * 0.4, Offset(0, s * 0.85));
    case CardKind.swapHands:
      arrows(s * 0.55);
      label('SWAP', s * 0.36, Offset(0, s * 0.85));
    case CardKind.targetedDrawTwo:
      final p = stroke(s * 0.1);
      canvas.drawCircle(c, s * 0.62, p);
      canvas.drawCircle(c, s * 0.32, p);
      label('+2', s * 0.62);
    case CardKind.wild:
      wheel(s * 0.7);
    case CardKind.wildDrawTwo || CardKind.wildDrawFour || CardKind.wildDrawSix || CardKind.wildDrawTen:
      wheel(s * 0.55);
      label('+${face.drawValue}', s * (face.drawValue >= 10 ? 0.6 : 0.7));
    case CardKind.wildReverseDrawFour:
      wheel(s * 0.55);
      label('R+4', s * 0.5);
    case CardKind.wildDrawColour:
      wheel(s * 0.55);
      label('+?', s * 0.7);
  }
}

/// Draws the back of a card centred on [c].
void drawCardBack(Canvas canvas, Offset c, double w, double h) {
  final rect = Rect.fromCenter(center: c, width: w, height: h);
  final radius = Radius.circular(min(w, h) * 0.14);
  canvas.drawRRect(RRect.fromRectAndRadius(rect.shift(const Offset(1.5, 3)), radius), Paint()..color = const Color(0x44000000));
  canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), Paint()..color = const Color(0xFFFFF8E7));
  final inner = rect.deflate(min(w, h) * 0.07);
  canvas.drawRRect(RRect.fromRectAndRadius(inner, Radius.circular(min(w, h) * 0.1)), Paint()..color = const Color(0xFF1A237E));
  final d = min(inner.width, inner.height) * 0.36;
  canvas.drawPath(
    Path()
      ..moveTo(c.dx, c.dy - d)
      ..lineTo(c.dx + d, c.dy)
      ..lineTo(c.dx, c.dy + d)
      ..lineTo(c.dx - d, c.dy)
      ..close(),
    Paint()
      ..color = const Color(0xFFFFC107)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, d * 0.15),
  );
  canvas.drawCircle(c, d * 0.3, Paint()..color = const Color(0xFFFFC107));
}
