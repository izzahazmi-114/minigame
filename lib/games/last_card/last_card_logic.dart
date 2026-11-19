import 'dart:math';

/// Which set of rules a table plays by.
enum LcVariant {
  /// The standard game.
  classic,

  /// Classic deck; a 7 swaps hands with a chosen player, a 0 passes every
  /// hand along.
  swap70,

  /// Every card is wild and can go on anything.
  allWild,

  /// Harsh cards, stacking, draw-until-you-can-play, 25-card knockout and
  /// the 7-0 rule.
  savage,

  /// Two-sided cards: a Flip card turns the whole game to the dark side.
  lightDark,

  /// Classic, but anyone holding an identical copy of the top card can
  /// play it straight away, even out of turn.
  jumpIn,

  /// Classic, but +2 and +4 stack onto the next player.
  stacking,

  /// Classic, but when you can't play you keep drawing until you can.
  drawUntil,
}

enum CardColour { red, yellow, green, blue, pink, teal, orange, purple, wild }

enum CardKind {
  number,
  skip,
  reverse,
  drawTwo,
  wild,
  wildDrawFour,
  // Light & Dark.
  drawOne,
  drawFive,
  skipEveryone,
  flip,
  wildDrawTwo,
  wildDrawColour,
  // Savage.
  drawFour,
  discardAll,
  wildReverseDrawFour,
  wildDrawSix,
  wildDrawTen,
  // Wild Frenzy.
  doubleSkip,
  targetedDrawTwo,
  swapHands,
}

/// One side of a card.
class CardFace {
  const CardFace(this.colour, this.kind, [this.number = -1]);

  final CardColour colour;
  final CardKind kind;

  /// 0–9 for number cards, -1 otherwise.
  final int number;

  bool get isWild => colour == CardColour.wild;

  /// How many cards this face makes someone draw (0 for none).
  int get drawValue => switch (kind) {
    CardKind.drawOne => 1,
    CardKind.drawTwo || CardKind.wildDrawTwo || CardKind.targetedDrawTwo => 2,
    CardKind.wildDrawFour || CardKind.drawFour || CardKind.wildReverseDrawFour => 4,
    CardKind.drawFive => 5,
    CardKind.wildDrawSix => 6,
    CardKind.wildDrawTen => 10,
    _ => 0,
  };

  /// Points this face is worth when left in a loser's hand.
  int get points => switch (kind) {
    CardKind.number => number,
    CardKind.drawOne => 10,
    CardKind.skipEveryone || CardKind.targetedDrawTwo || CardKind.swapHands => 30,
    CardKind.wild || CardKind.wildDrawTwo || CardKind.wildDrawFour || CardKind.wildReverseDrawFour => 50,
    CardKind.wildDrawColour || CardKind.wildDrawSix => 60,
    CardKind.wildDrawTen => 80,
    _ => 20,
  };

  @override
  String toString() => '${colour.name}:${kind == CardKind.number ? number : kind.name}';
}

class PlayCard {
  /// A one-sided card.
  PlayCard(this.id, CardColour colour, CardKind kind, [int number = -1]) : light = CardFace(colour, kind, number), dark = null;

  /// A card with a light side and a dark side.
  PlayCard.twoSided(this.id, this.light, CardFace this.dark);

  /// Unique within a deck, so two identical-looking cards can be told apart.
  final int id;
  final CardFace light;
  final CardFace? dark;

  CardFace face(bool darkSide) => darkSide && dark != null ? dark! : light;

  // The light side, for one-sided decks.
  CardColour get colour => light.colour;
  CardKind get kind => light.kind;
  int get number => light.number;
  bool get isWild => light.isWild;
  int get points => light.points;

  @override
  String toString() => dark == null ? '$light' : '$light/$dark';
}

/// What a play did, for animation and messages.
class PlayResult {
  PlayResult(this.player, this.card, this.face);

  final int player;
  final PlayCard card;

  /// The side of the card that was played.
  final CardFace face;

  /// Who was made to draw, and how many cards.
  int? victim;
  int victimDrew = 0;
  int? skipped;
  bool reversed = false;
  bool skipEveryone = false;
  bool flipped = false;

  /// The running total of a draw stack after this play.
  int stacked = 0;

  /// Extra cards dropped by Discard All.
  int discarded = 0;
  int? swappedWith;
  bool rotated = false;

  /// Cards drawn as a penalty for not calling "Last Card".
  int penalty = 0;
  bool calledLastCard = false;
  bool won = false;
}

/// The rules of Last Card and its variations, with no drawing code.
///
/// Four players; player 0 is you, then 1 (left), 2 (top) and 3 (right),
/// going clockwise until a Reverse is played.
///  * Play a card matching the top card's colour, or its number or symbol.
///    Wilds can always be played and choose the next colour.
///  * Skip misses the next player; Reverse changes direction; draw cards
///    make the next player draw and miss their turn.
///  * If you can't (or won't) play, draw. If the card fits you may play it.
///  * Say "Last Card" as you play your second-last card, or draw 2.
///  * First to empty their hand wins. See [LcVariant] for the variations.
class LastCard {
  LastCard({this.variant = LcVariant.classic, Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  final LcVariant variant;
  final Random _rng;

  static const int players = 4;
  static const int handSize = 7;
  static const int penaltyCards = 2;
  static const int knockoutSize = 25;
  static const List<CardColour> colours = [CardColour.red, CardColour.yellow, CardColour.green, CardColour.blue];
  static const List<CardColour> darkColours = [CardColour.pink, CardColour.teal, CardColour.orange, CardColour.purple];

  final List<List<PlayCard>> hands = List.generate(players, (_) => []);
  final List<PlayCard> drawPile = [];
  final List<PlayCard> discard = [];

  int current = 0;
  int direction = 1;
  CardColour activeColour = CardColour.red;

  /// A card the current player just drew that they may still play.
  PlayCard? drawnCard;

  /// Cards drawn by the last draw action, for animation.
  List<PlayCard> lastDrawn = [];

  /// Whether each player has called "Last Card" this turn.
  final List<bool> called = List.filled(players, false);
  final List<bool> eliminated = List.filled(players, false);

  /// Players knocked out since the game last looked. The game clears it.
  final List<int> knockedOut = [];
  int? winner;

  /// True once a Flip card has turned the game to the dark side.
  bool darkSide = false;

  /// Cards waiting for whoever can't stack another draw card on top.
  int stackAmount = 0;
  int stackMin = 0;

  bool get sevenZero => variant == LcVariant.swap70 || variant == LcVariant.savage;
  bool get stacking => variant == LcVariant.savage || variant == LcVariant.stacking;
  bool get drawUntilPlayable => variant == LcVariant.savage || variant == LcVariant.drawUntil;
  bool get jumpIns => variant == LcVariant.jumpIn;
  bool get knockouts => variant == LcVariant.savage;

  List<CardColour> get activeColours => darkSide ? darkColours : colours;

  PlayCard get top => discard.last;
  CardFace face(PlayCard c) => c.face(darkSide);
  CardFace get topFace => face(top);

  int get activePlayers => eliminated.where((e) => !e).length;

  // ---- Decks ----

  static List<PlayCard> buildDeck([LcVariant variant = LcVariant.classic, Random? rng]) {
    return switch (variant) {
      LcVariant.classic || LcVariant.swap70 || LcVariant.jumpIn || LcVariant.stacking || LcVariant.drawUntil => _classicDeck(),
      LcVariant.allWild => _allWildDeck(),
      LcVariant.savage => _savageDeck(),
      LcVariant.lightDark => _lightDarkDeck(rng ?? Random()),
    };
  }

  static List<PlayCard> _classicDeck() {
    final deck = <PlayCard>[];
    var id = 0;
    for (final c in colours) {
      deck.add(PlayCard(id++, c, CardKind.number, 0));
      for (var n = 1; n <= 9; n++) {
        deck.add(PlayCard(id++, c, CardKind.number, n));
        deck.add(PlayCard(id++, c, CardKind.number, n));
      }
      for (final k in [CardKind.skip, CardKind.reverse, CardKind.drawTwo]) {
        deck.add(PlayCard(id++, c, k));
        deck.add(PlayCard(id++, c, k));
      }
    }
    for (var i = 0; i < 4; i++) {
      deck.add(PlayCard(id++, CardColour.wild, CardKind.wild));
      deck.add(PlayCard(id++, CardColour.wild, CardKind.wildDrawFour));
    }
    return deck;
  }

  static List<PlayCard> _allWildDeck() {
    final deck = <PlayCard>[];
    var id = 0;
    for (final (k, n) in const [
      (CardKind.wild, 30),
      (CardKind.skip, 12),
      (CardKind.doubleSkip, 8),
      (CardKind.reverse, 12),
      (CardKind.drawTwo, 12),
      (CardKind.wildDrawFour, 8),
      (CardKind.targetedDrawTwo, 10),
      (CardKind.swapHands, 8),
    ]) {
      for (var i = 0; i < n; i++) {
        deck.add(PlayCard(id++, CardColour.wild, k));
      }
    }
    return deck;
  }

  static List<PlayCard> _savageDeck() {
    final deck = <PlayCard>[];
    var id = 0;
    for (final c in colours) {
      for (var n = 0; n <= 9; n++) {
        deck.add(PlayCard(id++, c, CardKind.number, n));
        deck.add(PlayCard(id++, c, CardKind.number, n));
      }
      for (final (k, n) in const [
        (CardKind.skip, 3),
        (CardKind.reverse, 3),
        (CardKind.drawTwo, 3),
        (CardKind.drawFour, 2),
        (CardKind.skipEveryone, 2),
        (CardKind.discardAll, 3),
      ]) {
        for (var i = 0; i < n; i++) {
          deck.add(PlayCard(id++, c, k));
        }
      }
    }
    for (final (k, n) in const [
      (CardKind.wildReverseDrawFour, 8),
      (CardKind.wildDrawSix, 4),
      (CardKind.wildDrawTen, 4),
      (CardKind.wildDrawColour, 8),
    ]) {
      for (var i = 0; i < n; i++) {
        deck.add(PlayCard(id++, CardColour.wild, k));
      }
    }
    return deck;
  }

  /// 112 two-sided cards. Flip cards always pair with a Flip of the
  /// matching colour, so the top card still makes sense after a flip.
  static List<PlayCard> _lightDarkDeck(Random rng) {
    final light = <CardFace>[], dark = <CardFace>[];
    final flipsLight = <CardFace>[], flipsDark = <CardFace>[];
    for (var i = 0; i < 4; i++) {
      for (final (side, colour, kinds, flips) in [
        (light, colours[i], const [CardKind.drawOne, CardKind.reverse, CardKind.skip], flipsLight),
        (dark, darkColours[i], const [CardKind.drawFive, CardKind.reverse, CardKind.skipEveryone], flipsDark),
      ]) {
        for (var n = 1; n <= 9; n++) {
          side.add(CardFace(colour, CardKind.number, n));
          side.add(CardFace(colour, CardKind.number, n));
        }
        for (final k in kinds) {
          side.add(CardFace(colour, k));
          side.add(CardFace(colour, k));
        }
        flips.add(CardFace(colour, CardKind.flip));
        flips.add(CardFace(colour, CardKind.flip));
      }
    }
    for (var i = 0; i < 4; i++) {
      light.add(const CardFace(CardColour.wild, CardKind.wild));
      light.add(const CardFace(CardColour.wild, CardKind.wildDrawTwo));
      dark.add(const CardFace(CardColour.wild, CardKind.wild));
      dark.add(const CardFace(CardColour.wild, CardKind.wildDrawColour));
    }
    dark.shuffle(rng);
    final deck = <PlayCard>[];
    var id = 0;
    for (var i = 0; i < light.length; i++) {
      deck.add(PlayCard.twoSided(id++, light[i], dark[i]));
    }
    for (var i = 0; i < flipsLight.length; i++) {
      deck.add(PlayCard.twoSided(id++, flipsLight[i], flipsDark[i]));
    }
    return deck;
  }

  void reset() {
    for (final h in hands) {
      h.clear();
    }
    discard.clear();
    drawPile
      ..clear()
      ..addAll(buildDeck(variant, _rng))
      ..shuffle(_rng);
    darkSide = false;
    for (var k = 0; k < handSize; k++) {
      for (final h in hands) {
        h.add(drawPile.removeLast());
      }
    }
    // Start on a plain number card (or a plain wild when every card is wild).
    final startKind = variant == LcVariant.allWild ? CardKind.wild : CardKind.number;
    final i = drawPile.lastIndexWhere((c) => face(c).kind == startKind);
    discard.add(drawPile.removeAt(i));
    activeColour = topFace.colour;
    current = 0;
    direction = 1;
    drawnCard = null;
    lastDrawn = [];
    called.fillRange(0, players, false);
    eliminated.fillRange(0, players, false);
    knockedOut.clear();
    winner = null;
    stackAmount = 0;
    stackMin = 0;
  }

  // ---- Rules ----

  /// The player [steps] seats on in the direction of play, skipping anyone
  /// knocked out. 0 means the current player.
  int nextPlayer([int steps = 1]) {
    var p = current;
    for (var k = 0; k < steps; k++) {
      do {
        p = ((p + direction) % players + players) % players;
      } while (eliminated[p] && p != current);
    }
    return p;
  }

  /// Whether playing [c] needs a colour to be chosen.
  bool needsColour(PlayCard c) => variant != LcVariant.allWild && face(c).isWild;

  /// Whether playing [c] needs another player to be chosen.
  bool needsTarget(PlayCard c) {
    final f = face(c);
    if (f.kind == CardKind.targetedDrawTwo || f.kind == CardKind.swapHands) return true;
    return sevenZero && f.kind == CardKind.number && f.number == 7;
  }

  bool canPlay(PlayCard c) {
    final f = face(c);
    if (stackAmount > 0) return f.drawValue >= stackMin && f.kind != CardKind.targetedDrawTwo;
    if (variant == LcVariant.allWild) return true;
    if (f.isWild) return true;
    if (f.colour == activeColour) return true;
    final t = topFace;
    if (f.kind != t.kind) return false;
    return f.kind != CardKind.number || f.number == t.number;
  }

  /// Cards the current player may play right now.
  List<PlayCard> get playable {
    final d = drawnCard;
    if (d != null) return canPlay(d) ? [d] : [];
    return hands[current].where(canPlay).toList();
  }

  /// Whether [c] is an exact copy of the top card (same colour and
  /// symbol, not a wild), which is what a jump-in needs.
  bool isIdentical(PlayCard c) {
    final f = face(c), t = topFace;
    return !f.isWild && f.colour == t.colour && f.kind == t.kind && f.number == t.number;
  }

  /// Cards [player] could jump in with right now.
  List<PlayCard> jumpCards(int player) {
    if (!jumpIns || winner != null || eliminated[player] || stackAmount > 0) return const [];
    return hands[player].where(isIdentical).toList();
  }

  /// [player] plays an identical copy of the top card out of turn. Play
  /// carries on from them, as if it had been their turn.
  PlayResult jumpIn(int player, PlayCard card) {
    if (!jumpCards(player).contains(card)) throw ArgumentError('$card is not a jump-in');
    if (player != current) {
      called[current] = false;
      drawnCard = null;
      current = player;
    }
    // Jump-ins happen in a flash, so they count as calling "Last Card".
    if (hands[player].length == 2) called[player] = true;
    return play(card);
  }

  /// Draws [n] cards into [player]'s hand, reshuffling the discards when
  /// the pile runs out. Returns the cards drawn.
  List<PlayCard> draw(int player, int n) {
    final out = <PlayCard>[];
    for (var k = 0; k < n; k++) {
      final c = _drawOne();
      if (c == null) break;
      hands[player].add(c);
      out.add(c);
    }
    return out;
  }

  PlayCard? _drawOne() {
    if (drawPile.isEmpty) {
      if (discard.length <= 1) return null;
      final keep = discard.removeLast();
      drawPile
        ..addAll(discard)
        ..shuffle(_rng);
      discard
        ..clear()
        ..add(keep);
    }
    return drawPile.removeLast();
  }

  /// Knocks [p] out if their hand has grown too big.
  void _checkKnockout(int p) {
    if (!knockouts || eliminated[p] || hands[p].length < knockoutSize) return;
    eliminated[p] = true;
    drawPile.insertAll(0, hands[p]);
    hands[p].clear();
    knockedOut.add(p);
    if (activePlayers == 1) winner = eliminated.indexOf(false);
  }

  /// The current player draws instead of playing. Usually one card; in
  /// Savage, until something fits. If the card fits they may play it (or
  /// [pass]); otherwise the turn moves on. With a draw stack waiting, this
  /// takes the stack instead.
  PlayCard? drawForTurn() {
    if (stackAmount > 0) {
      takeStack();
      return lastDrawn.isEmpty ? null : lastDrawn.last;
    }
    final drawn = <PlayCard>[];
    while (true) {
      final got = draw(current, 1);
      if (got.isEmpty) break;
      drawn.add(got.first);
      if (canPlay(got.first) || !drawUntilPlayable) break;
    }
    lastDrawn = drawn;
    final who = current;
    _checkKnockout(who);
    if (eliminated[who]) {
      _advance(1);
      return drawn.isEmpty ? null : drawn.last;
    }
    if (drawn.isNotEmpty && canPlay(drawn.last)) {
      drawnCard = drawn.last;
    } else {
      _advance(1);
    }
    return drawn.isEmpty ? null : drawn.last;
  }

  /// Takes the whole draw stack and loses the turn.
  int takeStack() {
    final who = current;
    lastDrawn = draw(who, stackAmount);
    stackAmount = 0;
    stackMin = 0;
    _checkKnockout(who);
    _advance(1);
    return lastDrawn.length;
  }

  /// Ends the turn after drawing a card that could have been played.
  void pass() => _advance(1);

  /// Calls "Last Card" for the current player. Only counts with two cards.
  bool callLastCard() {
    if (hands[current].length != 2) return false;
    called[current] = true;
    return true;
  }

  /// Plays [card] for the current player. Wilds need a [colour]; swaps and
  /// targeted cards need a [target] player.
  PlayResult play(PlayCard card, {CardColour? colour, int? target}) {
    if (winner != null) throw StateError('The round is over');
    if (!playable.contains(card)) throw ArgumentError('$card cannot be played now');
    if (needsColour(card) && (colour == null || !activeColours.contains(colour))) throw ArgumentError('Choose a colour');
    if (needsTarget(card) && (target == null || target == current || eliminated[target])) throw ArgumentError('Choose a player');

    final player = current;
    final f = face(card);
    final result = PlayResult(player, card, f);
    final hand = hands[player];
    // The call only applies when you could have made it: holding two cards.
    final couldCall = hand.length == 2;
    hand.remove(card);
    discard.add(card);
    drawnCard = null;
    if (needsColour(card)) {
      activeColour = colour!;
    } else if (!f.isWild) {
      activeColour = f.colour;
    }

    if (f.kind == CardKind.discardAll) {
      final extra = hand.where((c) => face(c).colour == f.colour).toList();
      for (final c in extra) {
        hand.remove(c);
        discard.insert(discard.length - 1, c);
      }
      result.discarded = extra.length;
    }

    if (hand.isEmpty) {
      winner = player;
      result.won = true;
      return result;
    }
    if (hand.length == 1 && couldCall) {
      if (called[player]) {
        result.calledLastCard = true;
      } else {
        result.penalty = draw(player, penaltyCards).length;
      }
    }

    switch (f.kind) {
      case CardKind.number:
        if (sevenZero && f.number == 7) {
          _swap(player, target!);
          result.swappedWith = target;
        } else if (sevenZero && f.number == 0) {
          _rotateHands();
          result.rotated = true;
        }
        _advance(1);
      case CardKind.skip:
        result.skipped = nextPlayer();
        _advance(2);
      case CardKind.doubleSkip:
        _advance(3);
      case CardKind.skipEveryone:
        result.skipEveryone = true;
        _advance(0);
      case CardKind.reverse:
        direction = -direction;
        result.reversed = true;
        _advance(activePlayers == 2 ? 2 : 1);
      case CardKind.flip:
        darkSide = !darkSide;
        result.flipped = true;
        activeColour = topFace.colour;
        _advance(1);
      case CardKind.targetedDrawTwo:
        result.victim = target;
        result.victimDrew = draw(target!, 2).length;
        _checkKnockout(target);
        _advance(1);
      case CardKind.swapHands:
        _swap(player, target!);
        result.swappedWith = target;
        _advance(1);
      case CardKind.wildDrawColour:
        final v = nextPlayer();
        result.victim = v;
        result.skipped = v;
        var n = 0;
        while (n < 40) {
          final got = draw(v, 1);
          if (got.isEmpty) break;
          n++;
          if (face(got.first).colour == activeColour) break;
        }
        result.victimDrew = n;
        _checkKnockout(v);
        _advance(2);
      case CardKind.wild || CardKind.discardAll:
        _advance(1);
      default:
        // Every kind of draw card.
        if (f.kind == CardKind.wildReverseDrawFour) {
          direction = -direction;
          result.reversed = true;
        }
        if (stacking) {
          stackAmount += f.drawValue;
          stackMin = f.drawValue;
          result.stacked = stackAmount;
          _advance(1);
        } else {
          final v = nextPlayer();
          result.victim = v;
          result.skipped = v;
          result.victimDrew = draw(v, f.drawValue).length;
          _checkKnockout(v);
          _advance(2);
        }
    }
    _checkKnockout(player);
    return result;
  }

  void _swap(int a, int b) {
    final tmp = hands[a].toList();
    hands[a]
      ..clear()
      ..addAll(hands[b]);
    hands[b]
      ..clear()
      ..addAll(tmp);
  }

  /// Everyone passes their hand to the next player in the direction of play.
  void _rotateHands() {
    final active = [for (var p = 0; p < players; p++) if (!eliminated[p]) p];
    final old = {for (final p in active) p: hands[p].toList()};
    for (final p in active) {
      var q = p;
      do {
        q = ((q + direction) % players + players) % players;
      } while (eliminated[q]);
      hands[q]
        ..clear()
        ..addAll(old[p]!);
    }
  }

  void _advance(int steps) {
    called[current] = false;
    drawnCard = null;
    current = nextPlayer(steps);
  }

  /// Points left in everyone else's hand: the winner's prize.
  int pointsAgainst(int player) {
    var total = 0;
    for (var p = 0; p < players; p++) {
      if (p == player) continue;
      total += hands[p].fold(0, (s, c) => s + face(c).points);
    }
    return total;
  }
}

/// How a computer player picks its move.
class LastCardAi {
  LastCardAi({Random? rng}) : _rng = rng ?? Random();

  final Random _rng;

  /// The card to play, or null to draw.
  PlayCard? choose(LastCard g) {
    final options = g.playable;
    if (options.isEmpty) return null;
    final me = g.hands[g.current].length;
    final nextHand = g.hands[g.nextPlayer()].length;
    final smallest = _smallestOpponent(g);

    int score(PlayCard c) {
      final f = g.face(c);
      var s = f.points;
      // Hold wilds back unless they're all we have.
      if (g.needsColour(c)) s -= 60;
      final attack = f.drawValue > 0 || f.kind == CardKind.skip || f.kind == CardKind.doubleSkip || f.kind == CardKind.skipEveryone;
      if (nextHand <= 2 && attack) s += 100;
      if (f.kind == CardKind.skipEveryone) s += 40;
      if (f.kind == CardKind.discardAll) s += 15 * g.hands[g.current].where((h) => g.face(h).colour == f.colour).length;
      if (g.needsTarget(c) && f.kind != CardKind.targetedDrawTwo) {
        // Only swap when it helps.
        s += g.hands[smallest].length < me - 1 ? 80 : -80;
      }
      if (g.stackAmount > 0) s = -f.drawValue; // Stack with the smallest card that works.
      return s;
    }

    options.shuffle(_rng);
    options.sort((a, b) => score(b).compareTo(score(a)));
    return options.first;
  }

  int _smallestOpponent(LastCard g) {
    var best = -1;
    for (var p = 0; p < LastCard.players; p++) {
      if (p == g.current || g.eliminated[p]) continue;
      if (best < 0 || g.hands[p].length < g.hands[best].length) best = p;
    }
    return best;
  }

  /// Who to swap with or target: whoever holds the fewest cards.
  int pickTarget(LastCard g) => _smallestOpponent(g);

  /// The colour to call for a wild: whatever we hold most of.
  CardColour pickColour(LastCard g, List<PlayCard> hand) {
    final counts = {for (final c in g.activeColours) c: 0};
    for (final c in hand) {
      final f = g.face(c);
      if (counts.containsKey(f.colour)) counts[f.colour] = counts[f.colour]! + 1;
    }
    final best = counts.values.reduce(max);
    final top = counts.entries.where((e) => e.value == best).map((e) => e.key).toList();
    return top[_rng.nextInt(top.length)];
  }

  /// Computers usually remember to call "Last Card", but not always.
  bool remembersToCall() => _rng.nextDouble() < 0.85;
}
