import 'dart:math';

import 'kelapa_cards.dart';

enum KPhase { dealing, turn, chooseTarget, peek, chooseCard, roundOver, gameOver }

enum DrawOutcome { added, bust, saved, seven, action, tanggaKept, kept, discarded }

/// What one draw did: who took which card, and what happened.
class KDraw {
  const KDraw(this.seat, this.card, this.outcome);

  final int seat;
  final KCard card;
  final DrawOutcome outcome;
}

/// The rules of Kutip Kelapa, with no drawing code. It moves one step at a
/// time (a draw, a stay or a target choice) so the screen can pause between
/// steps and pass the phone.
class KutipKelapa {
  KutipKelapa({required int players, this.target = defaultTarget, this.kampung = false, Random? rng})
    : _rng = rng ?? Random(),
      seats = [for (var i = 0; i < players; i++) KSeat()] {
    reset();
  }

  static const int defaultTarget = 200;

  /// Points needed to end the game.
  final int target;

  /// Kampung Rules: the deck also has Monyet, Intai, Panjat Laju, Bakul and
  /// Teh Tarik.
  final bool kampung;

  final Random _rng;
  final List<KSeat> seats;
  List<KCard> deck = [];
  List<KCard> discard = [];
  int dealer = 0;
  int round = 1;
  KPhase phase = KPhase.dealing;
  List<int> winners = [];

  /// Whose turn it is (or who is being dealt to).
  int _current = 0;

  /// Seats that have had their deal card (or any card) this round.
  final Set<int> _dealt = {};

  /// The seat being forced to take cards by a Ribut, and how many are left.
  int? forcedSeat;
  int forcedLeft = 0;

  /// Action cards drawn during Ribut flips, with who drew them, waiting to
  /// be used once the flips are done.
  final List<(int, KCard)> _setAside = [];

  /// While [phase] is [KPhase.chooseTarget]: who picks, which card, and the
  /// seats they may pick.
  int? chooser;
  KCard? pendingAction;
  List<int> targetChoices = [];
  KPhase _resumePhase = KPhase.turn;

  /// Intai: the cards being looked at (next to be drawn first).
  List<KCard> peekCards = [];

  /// Teh Tarik: the numbers the chooser may throw away.
  List<int> cardChoices = [];

  /// The seat climbing with Panjat Laju, paid +5 if it survives.
  int? _climbSeat;

  /// What the last Monyet / attack did, for the screen to show.
  bool lastBlocked = false;
  int? lastStolen;

  int get players => seats.length;

  /// Whoever must act now.
  int get actor => forcedSeat ?? _current;

  /// True when the actor must take a card (dealing or Ribut flips).
  bool get mustHit => phase == KPhase.dealing || forcedSeat != null;

  bool get canStay => phase == KPhase.turn && !mustHit;

  void reset() {
    for (final s in seats) {
      s
        ..clearRound()
        ..total = 0;
    }
    dealer = 0;
    round = 1;
    winners = [];
    deck = buildDeck(kampung: kampung)..shuffle(_rng);
    discard = [];
    startRound();
  }

  /// Gets the table ready for a new round. Draws nothing.
  void startRound() {
    for (final s in seats) {
      s.clearRound();
    }
    _dealt.clear();
    forcedSeat = null;
    forcedLeft = 0;
    discard.addAll(_setAside.map((e) => e.$2));
    _setAside.clear();
    chooser = null;
    pendingAction = null;
    targetChoices = [];
    peekCards = [];
    cardChoices = [];
    _climbSeat = null;
    phase = KPhase.dealing;
    _current = (dealer + 1) % players;
  }

  void nextRound() {
    if (phase != KPhase.roundOver) return;
    for (final s in seats) {
      discard.addAll(s.numbers.map(KCard.n));
      discard.addAll(s.bonuses);
      if (s.hasTangga) discard.add(const KCard.tangga());
      if (s.hasBakul) discard.add(const KCard.bakul());
    }
    dealer = (dealer + 1) % players;
    round++;
    startRound();
  }

  KCard _draw() {
    if (deck.isEmpty) {
      deck = discard..shuffle(_rng);
      discard = [];
    }
    if (deck.isEmpty) throw StateError('No cards left');
    return deck.removeLast();
  }

  /// The actor takes the next card.
  KDraw hit() {
    if (phase != KPhase.dealing && phase != KPhase.turn) {
      throw StateError('Nobody can take a card now');
    }
    final seat = actor;
    final forced = forcedSeat != null;
    lastBlocked = false;
    lastStolen = null;
    final card = _draw();
    _dealt.add(seat);
    final outcome = _take(seat, card, forced: forced);
    final draw = KDraw(seat, card, outcome);
    if (_roundDone) return draw;
    if (forced) forcedLeft--;
    // Waiting for a choice, or forced picks just started on someone.
    if (_waiting || (!forced && forcedSeat != null)) return draw;
    _continue();
    return draw;
  }

  /// The actor climbs down and banks this round's points.
  void stay() {
    if (!canStay) return;
    seats[_current].state = SeatState.stayed;
    _continue();
  }

  bool get _roundDone => phase == KPhase.roundOver || phase == KPhase.gameOver;

  /// True while someone has a choice to make.
  bool get _waiting => phase == KPhase.chooseTarget || phase == KPhase.peek || phase == KPhase.chooseCard;

  /// Intai: puts the peeked cards back so [order] (indexes into [peekCards])
  /// is the order they will be drawn. Ignored unless it's a full order.
  void arrangePeek(List<int> order) {
    if (phase != KPhase.peek) return;
    final n = peekCards.length;
    if (order.length != n || order.toSet().length != n || order.any((i) => i < 0 || i >= n)) return;
    for (final i in order.reversed) {
      deck.add(peekCards[i]);
    }
    peekCards = [];
    chooser = null;
    phase = _resumePhase;
    _continue();
  }

  /// Teh Tarik: throws away one [value] from the chooser's coconuts, or
  /// keeps them all when [value] is null.
  void throwAway(int? value) {
    if (phase != KPhase.chooseCard) return;
    if (value != null && !cardChoices.contains(value)) return;
    final s = seats[chooser!];
    if (value != null) {
      s.numbers.remove(value);
      discard.add(KCard.n(value));
    }
    discard.add(const KCard.tehTarik());
    cardChoices = [];
    chooser = null;
    phase = _resumePhase;
    _continue();
  }

  /// Picks the target for [pendingAction]. Ignored if [seat] isn't a choice.
  void chooseTarget(int seat) {
    if (phase != KPhase.chooseTarget || !targetChoices.contains(seat)) return;
    final card = pendingAction!;
    final from = chooser!;
    chooser = null;
    pendingAction = null;
    targetChoices = [];
    phase = _resumePhase;
    _resolve(from, card, seat);
    if (_roundDone || (forcedSeat != null && card.kind == CardKind.ribut && !lastBlocked)) return;
    _continue();
  }

  /// Uses an action card drawn by [drawer]: picks the target at once when
  /// there is only one choice, otherwise asks for one. Returns false when
  /// the card had nothing to do and was discarded.
  bool _startAction(int drawer, KCard card) {
    switch (card.kind) {
      case CardKind.intai:
        return _startPeek(drawer, card);
      case CardKind.laju:
        discard.add(card);
        forcedSeat = drawer;
        forcedLeft = 2;
        _climbSeat = drawer;
        return true;
      case CardKind.tehTarik:
        final nums = seats[drawer].numbers.toSet().toList();
        if (nums.isEmpty) {
          discard.add(card);
          return false;
        }
        _resumePhase = phase;
        phase = KPhase.chooseCard;
        chooser = drawer;
        cardChoices = nums;
        return true;
      default:
        break;
    }
    final held = seats[drawer].numbers.toSet();
    bool canPick(int i) => switch (card.kind) {
      CardKind.tangga => i != drawer && !seats[i].hasTangga,
      CardKind.monyet => i != drawer && seats[i].numbers.any((v) => !held.contains(v)),
      _ => true,
    };
    final choices = [
      for (var i = 0; i < players; i++)
        if (seats[i].inRound && canPick(i)) i,
    ];
    if (choices.isEmpty) {
      discard.add(card);
      return false;
    }
    if (choices.length == 1) {
      _resolve(drawer, card, choices.single);
    } else {
      _resumePhase = phase;
      phase = KPhase.chooseTarget;
      chooser = drawer;
      pendingAction = card;
      targetChoices = choices;
    }
    return true;
  }

  bool _startPeek(int drawer, KCard card) {
    discard.add(card);
    final cards = <KCard>[];
    while (cards.length < 3 && (deck.isNotEmpty || discard.isNotEmpty)) {
      cards.add(_draw());
    }
    if (cards.isEmpty) return false;
    _resumePhase = phase;
    phase = KPhase.peek;
    chooser = drawer;
    peekCards = cards;
    return true;
  }

  void _resolve(int drawer, KCard card, int target) {
    lastBlocked = false;
    lastStolen = null;
    final attack = card.kind == CardKind.hujan || card.kind == CardKind.ribut || card.kind == CardKind.monyet;
    if (attack && target != drawer && seats[target].hasBakul) {
      seats[target].hasBakul = false;
      discard.addAll([card, const KCard.bakul()]);
      lastBlocked = true;
      return;
    }
    switch (card.kind) {
      case CardKind.hujan:
        seats[target].state = SeatState.frozen;
        discard.add(card);
      case CardKind.ribut:
        discard.add(card);
        forcedSeat = target;
        forcedLeft = 3;
      case CardKind.tangga:
        seats[target].hasTangga = true;
      case CardKind.monyet:
        discard.add(card);
        final thief = seats[drawer];
        final victim = seats[target];
        final value = victim.numbers.where((v) => !thief.numbers.contains(v)).reduce(max);
        victim.numbers.remove(value);
        thief.numbers.add(value);
        lastStolen = value;
        if (thief.sevenUnique) _endRound();
      default:
        break;
    }
  }

  DrawOutcome _take(int seat, KCard card, {bool forced = false}) {
    final s = seats[seat];
    switch (card.kind) {
      case CardKind.number:
        if (s.numbers.contains(card.value)) {
          if (s.hasTangga) {
            s.hasTangga = false;
            discard.addAll([card, const KCard.tangga()]);
            return DrawOutcome.saved;
          }
          s.numbers.add(card.value);
          s.state = SeatState.busted;
          return DrawOutcome.bust;
        }
        s.numbers.add(card.value);
        if (s.sevenUnique) {
          if (_climbSeat == seat) {
            s.extraPoints += 5;
            _climbSeat = null;
          }
          _endRound();
          return DrawOutcome.seven;
        }
        return DrawOutcome.added;
      case CardKind.plus:
      case CardKind.times2:
        s.bonuses.add(card);
        return DrawOutcome.added;
      case CardKind.tangga:
        if (!s.hasTangga) {
          s.hasTangga = true;
          return DrawOutcome.tanggaKept;
        }
        if (forced) {
          _setAside.add((seat, card));
          return DrawOutcome.action;
        }
        return _startAction(seat, card) ? DrawOutcome.action : DrawOutcome.discarded;
      case CardKind.bakul:
        if (s.hasBakul) {
          discard.add(card);
          return DrawOutcome.discarded;
        }
        s.hasBakul = true;
        return DrawOutcome.kept;
      case CardKind.hujan:
      case CardKind.ribut:
      case CardKind.monyet:
      case CardKind.intai:
      case CardKind.laju:
      case CardKind.tehTarik:
        if (forced) {
          _setAside.add((seat, card));
          return DrawOutcome.action;
        }
        return _startAction(seat, card) ? DrawOutcome.action : DrawOutcome.discarded;
    }
  }

  /// Moves play on after a finished step: ends Ribut flips, uses set-aside
  /// actions, ends the round or passes the turn.
  void _continue() {
    final f = forcedSeat;
    if (f != null) {
      if (seats[f].inRound && forcedLeft > 0) return;
      forcedSeat = null;
      forcedLeft = 0;
      final climber = _climbSeat;
      if (climber != null) {
        if (seats[climber].state != SeatState.busted) seats[climber].extraPoints += 5;
        _climbSeat = null;
      }
    }
    while (_setAside.isNotEmpty) {
      final (owner, card) = _setAside.removeAt(0);
      if (!seats[owner].inRound) {
        discard.add(card);
        continue;
      }
      _startAction(owner, card);
      if (_roundDone || _waiting || forcedSeat != null) return;
    }
    if (!seats.any((s) => s.inRound)) {
      _endRound();
      return;
    }
    _advance();
  }

  void _advance() {
    if (phase == KPhase.dealing) {
      for (var k = 1; k <= players; k++) {
        final s = (dealer + k) % players;
        if (!_dealt.contains(s) && seats[s].inRound) {
          _current = s;
          return;
        }
      }
      phase = KPhase.turn;
      _current = _nextInRound(dealer)!;
      return;
    }
    _current = _nextInRound(_current)!;
  }

  int? _nextInRound(int from) {
    for (var k = 1; k <= players; k++) {
      final s = (from + k) % players;
      if (seats[s].inRound) return s;
    }
    return null;
  }

  void _endRound() {
    for (final s in seats) {
      s.total += s.roundScore;
    }
    phase = KPhase.roundOver;
    final best = seats.map((s) => s.total).reduce(max);
    if (best >= target) {
      winners = [for (var i = 0; i < players; i++) if (seats[i].total == best) i];
      phase = KPhase.gameOver;
    }
  }
}
