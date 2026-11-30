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
  KutipKelapa({required int players, Random? rng})
    : _rng = rng ?? Random(),
      seats = [for (var i = 0; i < players; i++) KSeat()] {
    reset();
  }

  /// Points needed to end the game.
  static const int target = 200;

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

  int get players => seats.length;

  /// Whoever must act now.
  int get actor => _current;

  /// True when the actor must take a card (dealing).
  bool get mustHit => phase == KPhase.dealing;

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
    final card = _draw();
    _dealt.add(seat);
    final outcome = _take(seat, card);
    if (phase == KPhase.roundOver || phase == KPhase.gameOver) return KDraw(seat, card, outcome);
    _continue();
    return KDraw(seat, card, outcome);
  }

  /// The actor climbs down and banks this round's points.
  void stay() {
    if (!canStay) return;
    seats[_current].state = SeatState.stayed;
    _continue();
  }

  DrawOutcome _take(int seat, KCard card) {
    final s = seats[seat];
    switch (card.kind) {
      case CardKind.number:
        if (s.numbers.contains(card.value)) {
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
      case CardKind.hujan:
      case CardKind.ribut:
      case CardKind.tangga:
        discard.add(card);
        return DrawOutcome.discarded;
    }
  }

  /// Moves play on after a finished step.
  void _continue() {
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
