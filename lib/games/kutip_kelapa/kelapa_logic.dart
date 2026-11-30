import 'dart:math';

import 'kelapa_cards.dart';

enum KPhase { dealing, turn, chooseTarget, roundOver, gameOver }

enum DrawOutcome { added, bust, saved, seven, action, tanggaKept, discarded }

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
  KutipKelapa({required int players, this.target = defaultTarget, Random? rng})
    : _rng = rng ?? Random(),
      seats = [for (var i = 0; i < players; i++) KSeat()] {
    reset();
  }

  static const int defaultTarget = 200;

  /// Points needed to end the game.
  final int target;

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
    deck = buildDeck()..shuffle(_rng);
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
    phase = KPhase.dealing;
    _current = (dealer + 1) % players;
  }

  void nextRound() {
    if (phase != KPhase.roundOver) return;
    for (final s in seats) {
      discard.addAll(s.numbers.map(KCard.n));
      discard.addAll(s.bonuses);
      if (s.hasTangga) discard.add(const KCard.tangga());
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
    final card = _draw();
    _dealt.add(seat);
    final outcome = _take(seat, card, forced: forced);
    final draw = KDraw(seat, card, outcome);
    if (_roundDone) return draw;
    if (forced) forcedLeft--;
    // Waiting for a target, or a Ribut just started on someone.
    if (phase == KPhase.chooseTarget || (!forced && forcedSeat != null)) return draw;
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
    if (_roundDone || (forcedSeat != null && card.kind == CardKind.ribut)) return;
    _continue();
  }

  /// Uses an action card drawn by [drawer]: picks the target at once when
  /// there is only one choice, otherwise asks for one.
  void _startAction(int drawer, KCard card) {
    final choices = [
      for (var i = 0; i < players; i++)
        if (seats[i].inRound && (card.kind != CardKind.tangga || (i != drawer && !seats[i].hasTangga))) i,
    ];
    if (choices.isEmpty) {
      discard.add(card);
    } else if (choices.length == 1) {
      _resolve(drawer, card, choices.single);
    } else {
      _resumePhase = phase;
      phase = KPhase.chooseTarget;
      chooser = drawer;
      pendingAction = card;
      targetChoices = choices;
    }
  }

  void _resolve(int drawer, KCard card, int target) {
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
        final before = discard.length;
        _startAction(seat, card);
        return discard.length > before ? DrawOutcome.discarded : DrawOutcome.action;
      case CardKind.hujan:
      case CardKind.ribut:
        if (forced) {
          _setAside.add((seat, card));
        } else {
          _startAction(seat, card);
        }
        return DrawOutcome.action;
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
    }
    while (_setAside.isNotEmpty) {
      final (owner, card) = _setAside.removeAt(0);
      if (!seats[owner].inRound) {
        discard.add(card);
        continue;
      }
      _startAction(owner, card);
      if (phase == KPhase.chooseTarget || forcedSeat != null) return;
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
