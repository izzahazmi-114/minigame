import 'dart:math';

import 'imposter_words.dart';

enum IRole { civilian, imposter, blank }

extension IRoleInfo on IRole {
  String get title => switch (this) {
    IRole.civilian => 'Civilian',
    IRole.imposter => 'Imposter',
    IRole.blank => 'Blank',
  };

  /// Imposters and the Blank win together.
  bool get hidden => this != IRole.civilian;
}

const int minPlayers = 3;
const int maxPlayers = 10;

/// Players needed before a Blank can join.
const int minBlankPlayers = 5;

int defaultImposters(int players) => players < 7 ? 1 : 2;

int maxImposters(int players) => players < 7 ? 1 : 2;

/// The setup choices, kept between games.
class IpSetup {
  int imposters = 1;
  bool blank = false;
  LangChoice lang = LangChoice.english;
  Set<Pack> packs = {...Pack.values};
  int talkMinutes = 2;

  /// When on, each player is told their role along with their word.
  bool imposterKnows = false;

  /// Why this setup can't be played with [players] players, or null.
  String? problem(int players) {
    if (players < minPlayers) return 'You need at least $minPlayers players.';
    if (players > maxPlayers) return 'At most $maxPlayers players can play.';
    if (imposters < 1) return 'There must be at least 1 imposter.';
    if (imposters > maxImposters(players)) {
      return '2 imposters need at least 7 players.';
    }
    if (blank && players < minBlankPlayers) {
      return 'A Blank player needs at least $minBlankPlayers players.';
    }
    final hidden = imposters + (blank ? 1 : 0);
    if (players - hidden <= hidden) {
      return 'Too few civilians. Add players or switch something off.';
    }
    if (packs.isEmpty) return 'Choose at least one word pack.';
    return null;
  }
}

class IPlayer {
  IPlayer(this.name, this.role);

  final String name;
  final IRole role;
  bool alive = true;
}

enum IPhase { clues, discuss, vote, votedOut, blankGuess, over }

enum IWinner { civilians, imposters, blank }

/// The rules of Imposter Word, with no screen code.
class ImposterGame {
  /// Deals the roles at random and picks which word the civilians get.
  factory ImposterGame({
    required List<String> names,
    required IpSetup setup,
    required WordPair pair,
    Random? rng,
  }) {
    final r = rng ?? Random();
    final roles = [
      for (var i = 0; i < setup.imposters; i++) IRole.imposter,
      if (setup.blank) IRole.blank,
      for (var i = setup.imposters + (setup.blank ? 1 : 0); i < names.length; i++) IRole.civilian,
    ]..shuffle(r);
    final swap = r.nextBool();
    return ImposterGame.dealt(
      names,
      roles,
      civilianWord: swap ? pair.b : pair.a,
      imposterWord: swap ? pair.a : pair.b,
      rng: r,
    );
  }

  /// Roles in name order, for tests.
  ImposterGame.dealt(
    List<String> names,
    List<IRole> roles, {
    required this.civilianWord,
    required this.imposterWord,
    Random? rng,
  }) : _rng = rng ?? Random(),
       players = [for (var i = 0; i < names.length; i++) IPlayer(names[i], roles[i])] {
    _startRound();
  }

  final Random _rng;
  final List<IPlayer> players;
  final String civilianWord;
  final String imposterWord;

  int round = 1;
  IPhase phase = IPhase.clues;
  List<int> clueOrder = const [];
  int clueIndex = 0;
  int? lastOut;
  IWinner? winner;

  /// True once the Blank voted out has made their guess.
  bool _guessed = false;

  List<int> get living => [
    for (var i = 0; i < players.length; i++)
      if (players[i].alive) i,
  ];

  int get clueSeat => clueOrder[clueIndex];

  String? wordOf(int seat) => switch (players[seat].role) {
    IRole.civilian => civilianWord,
    IRole.imposter => imposterWord,
    IRole.blank => null,
  };

  void _startRound() {
    final alive = living;
    final starters = alive.where((i) => players[i].role != IRole.blank).toList();
    final first = starters[_rng.nextInt(starters.length)];
    final at = alive.indexOf(first);
    clueOrder = [...alive.sublist(at), ...alive.sublist(0, at)];
    clueIndex = 0;
    phase = IPhase.clues;
  }

  void nextClue() {
    if (phase != IPhase.clues) return;
    clueIndex++;
    if (clueIndex >= clueOrder.length) {
      clueIndex = clueOrder.length - 1;
      phase = IPhase.discuss;
    }
  }

  void startVote() {
    if (phase == IPhase.discuss) phase = IPhase.vote;
  }

  /// [seat] is the player with the most votes; null means a tie.
  void vote(int? seat) {
    if (phase != IPhase.vote) return;
    if (seat == null) {
      _nextRound();
      return;
    }
    if (seat < 0 || seat >= players.length || !players[seat].alive) return;
    players[seat].alive = false;
    lastOut = seat;
    _guessed = false;
    phase = IPhase.votedOut;
  }

  void continueAfterVote() {
    if (phase != IPhase.votedOut) return;
    if (players[lastOut!].role == IRole.blank && !_guessed) {
      phase = IPhase.blankGuess;
      return;
    }
    _afterOut();
  }

  void blankGuess(bool right) {
    if (phase != IPhase.blankGuess) return;
    _guessed = true;
    if (right) {
      winner = IWinner.blank;
      phase = IPhase.over;
      return;
    }
    _afterOut();
  }

  void _afterOut() {
    final alive = living;
    final hidden = alive.where((i) => players[i].role.hidden).length;
    final civilians = alive.length - hidden;
    if (hidden == 0) {
      winner = IWinner.civilians;
      phase = IPhase.over;
    } else if (civilians <= hidden) {
      winner = IWinner.imposters;
      phase = IPhase.over;
    } else {
      _nextRound();
    }
  }

  void _nextRound() {
    round++;
    _startRound();
  }

  /// Seat to points won this game; empty until the game is over.
  Map<int, int> points() {
    final w = winner;
    if (w == null) return const {};
    return {
      for (var i = 0; i < players.length; i++)
        if (_wins(w, players[i].role)) i: w == IWinner.civilians ? 1 : 2,
    };
  }

  static bool _wins(IWinner w, IRole role) => switch (w) {
    IWinner.civilians => role == IRole.civilian,
    IWinner.imposters => role.hidden,
    IWinner.blank => role == IRole.blank,
  };
}
