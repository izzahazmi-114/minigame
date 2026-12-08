import 'dart:math';

/// The roles, with their original names.
/// The roles. Godfather, Silencer, Vigilante and Bodyguard are Mafia's;
/// the Mayor, White Werewolf and Serial Killer are Werewolf's; the Cursed
/// (Mafia's Recruit) is in both.
enum Role {
  werewolf,
  seer,
  doctor,
  hunter,
  villager,
  tanner,
  godfather,
  silencer,
  vigilante,
  bodyguard,
  mayor,
  whiteWerewolf,
  serialKiller,
  cursed,
}

/// Teams. [solo] is the Serial Killer, who plays for nobody but itself.
enum Team { village, wolves, tanner, solo }

extension RoleInfo on Role {
  String get title => switch (this) {
    Role.werewolf => 'Werewolf',
    Role.seer => 'Seer',
    Role.doctor => 'Doctor',
    Role.hunter => 'Hunter',
    Role.villager => 'Villager',
    Role.tanner => 'Tanner',
    Role.godfather => 'Godfather',
    Role.silencer => 'Silencer',
    Role.vigilante => 'Vigilante',
    Role.bodyguard => 'Bodyguard',
    Role.mayor => 'Mayor',
    Role.whiteWerewolf => 'White Werewolf',
    Role.serialKiller => 'Serial Killer',
    Role.cursed => 'Cursed',
  };

  /// What the role does, in one line.
  String get power => switch (this) {
    Role.werewolf => 'Each night, choose someone to kill with the other werewolves. By day, pretend to be a villager.',
    Role.seer => 'Each night, choose one player and learn if they are a werewolf.',
    Role.doctor => 'Each night, choose one player to save from the werewolves. You can save yourself.',
    Role.hunter => 'If you die, you take one player down with you.',
    Role.villager => 'No power. Talk, watch closely and vote out the werewolves.',
    Role.tanner => 'You hate your job. You win only if the village votes you out!',
    Role.godfather => 'You kill with your team, and you look innocent if investigated.',
    Role.silencer => 'You kill with your team. Each night, choose someone who may not speak the next day.',
    Role.vigilante => 'Each night you may shoot one player. Your shots are limited.',
    Role.bodyguard => 'Each night, guard one player. If they are attacked, you die instead.',
    Role.mayor => 'Any day, you may reveal yourself. From then on your vote counts as two.',
    Role.whiteWerewolf =>
      'You kill with the werewolves each night. Every second night you may also kill one of them. You win alone.',
    Role.serialKiller => "Each night, kill anyone you like. The werewolves can't kill you. You win alone.",
    Role.cursed => "You start as a villager. If the werewolves attack you, you don't die: you join them.",
  };

  Team get team => switch (this) {
    Role.werewolf || Role.godfather || Role.silencer || Role.whiteWerewolf => Team.wolves,
    Role.tanner => Team.tanner,
    Role.serialKiller => Team.solo,
    _ => Team.village,
  };
}

/// The roles Werewolf deals; the rest are Mafia's.
const List<Role> werewolfRoles = [Role.werewolf, Role.seer, Role.doctor, Role.hunter, Role.villager, Role.tanner];

const int minPlayers = 5;
const int maxPlayers = 20;

int defaultWolves(int players) => switch (players) {
  <= 6 => 1,
  <= 9 => 2,
  <= 12 => 3,
  <= 16 => 4,
  _ => 5,
};

/// Werewolves must be fewer than half the players.
int maxWolves(int players) => (players - 1) ~/ 2;

/// Werewolf's suggested roles for [players]: the Seer and Doctor always,
/// then more roles as the group grows, every role from 12.
RoleSetup werewolfSuggestion(int players) {
  final n = players.clamp(minPlayers, maxPlayers);
  return RoleSetup()
    ..wolves = defaultWolves(n)
    ..hunter = n >= 6
    ..cursed = n >= 8
    ..mayor = n >= 9
    ..tanner = n >= 10
    ..serialKiller = n >= 11
    ..whiteWerewolf = n >= 12;
}

/// Mafia's suggested roles for [players]: the Detective and Doctor always,
/// then more roles as the group grows, every role from 10.
RoleSetup mafiaSuggestion(int players) {
  final n = players.clamp(minPlayers, maxPlayers);
  return RoleSetup()
    ..wolves = defaultWolves(n)
    ..vigilante = n >= 6
    ..godfather = n >= 7
    ..bodyguard = n >= 8
    ..cursed = n >= 9
    ..silencer = n >= 10;
}

/// Which roles go in the game.
class RoleSetup {
  RoleSetup();

  factory RoleSetup.fromJson(Map<String, Object?> j) => RoleSetup()
    ..wolves = j['wolves'] as int
    ..seer = j['seer'] as bool
    ..doctor = j['doctor'] as bool
    ..hunter = j['hunter'] as bool
    ..tanner = j['tanner'] as bool
    ..godfather = j['godfather'] as bool
    ..silencer = j['silencer'] as bool
    ..vigilante = j['vigilante'] as bool
    ..bodyguard = j['bodyguard'] as bool
    ..mayor = j['mayor'] as bool
    ..vigilanteShots = j['vigilanteShots'] as int
    // Missing in setups saved before these roles existed.
    ..whiteWerewolf = j['whiteWerewolf'] as bool? ?? false
    ..serialKiller = j['serialKiller'] as bool? ?? false
    ..cursed = j['cursed'] as bool? ?? false
    // Setups saved before suggestions keep their roles.
    ..suggested = j['suggested'] as bool? ?? false;

  int wolves = 1;
  bool seer = true;
  bool doctor = true;
  bool hunter = false;
  bool tanner = false;
  bool godfather = false;
  bool silencer = false;
  bool vigilante = false;
  bool bodyguard = false;
  bool mayor = false;
  bool whiteWerewolf = false;
  bool serialKiller = false;
  bool cursed = false;

  /// True while setup follows the suggested roles for the group size;
  /// false once the narrator picks roles by hand.
  bool suggested = true;

  /// Shots the Vigilante has for the whole game.
  int vigilanteShots = 1;

  Map<String, Object?> toJson() => {
    'wolves': wolves,
    'seer': seer,
    'doctor': doctor,
    'hunter': hunter,
    'tanner': tanner,
    'godfather': godfather,
    'silencer': silencer,
    'vigilante': vigilante,
    'bodyguard': bodyguard,
    'mayor': mayor,
    'vigilanteShots': vigilanteShots,
    'whiteWerewolf': whiteWerewolf,
    'serialKiller': serialKiller,
    'cursed': cursed,
    'suggested': suggested,
  };

  /// Takes the werewolf count and every role switch from [from]; keeps the
  /// Vigilante's shots and [suggested].
  void useRoles(RoleSetup from) {
    wolves = from.wolves;
    seer = from.seer;
    doctor = from.doctor;
    hunter = from.hunter;
    tanner = from.tanner;
    godfather = from.godfather;
    silencer = from.silencer;
    vigilante = from.vigilante;
    bodyguard = from.bodyguard;
    mayor = from.mayor;
    whiteWerewolf = from.whiteWerewolf;
    serialKiller = from.serialKiller;
    cursed = from.cursed;
  }

  /// Special roles on the werewolf (Mafia) team; they count among [wolves].
  List<Role> get wolfSpecials => [
    if (godfather) Role.godfather,
    if (silencer) Role.silencer,
    if (whiteWerewolf) Role.whiteWerewolf,
  ];

  /// Special roles on the other teams.
  List<Role> get specials => [
    if (seer) Role.seer,
    if (doctor) Role.doctor,
    if (hunter) Role.hunter,
    if (tanner) Role.tanner,
    if (vigilante) Role.vigilante,
    if (bodyguard) Role.bodyguard,
    if (mayor) Role.mayor,
    if (cursed) Role.cursed,
    if (serialKiller) Role.serialKiller,
  ];

  /// Every role for [players] players: the werewolf team (its specials
  /// first), then the other special roles, then villagers.
  List<Role> roles(int players) => [
    ...wolfSpecials,
    for (var i = wolfSpecials.length; i < wolves; i++) Role.werewolf,
    ...specials,
    for (var i = wolves + specials.length; i < players; i++) Role.villager,
  ];

  /// Why these roles can't be played with [players] players, or null.
  /// [one] and [many] name the werewolf team in the game's own words.
  String? problem(int players, {String one = 'werewolf', String many = 'werewolves'}) {
    if (players < minPlayers) return 'You need at least $minPlayers players.';
    if (players > maxPlayers) return 'At most $maxPlayers players can play.';
    if (wolves < 1) return 'There must be at least 1 $one.';
    final most = maxWolves(players);
    if (wolves > most) return 'Too many $many: at most $most for $players players.';
    if (whiteWerewolf && wolves < 2) return 'The White Werewolf needs at least 2 $many.';
    if (wolfSpecials.length > wolves) return 'Too few $many for the roles switched on.';
    if (wolves + specials.length > players) return 'Too many roles for $players players. Switch some off.';
    return null;
  }
}

class WPlayer {
  WPlayer(this.name, this.role);

  final String name;
  final Role role;
  bool alive = true;

  /// The night the pack bit this Cursed player and turned them; null if
  /// they never turned.
  int? turnedNight;

  /// The player's team now: a turned Cursed is on the werewolf team.
  Team get team => turnedNight != null ? Team.wolves : role.team;
}

/// Where the game is. The role reveal happens before, on the screen only.
enum WPhase { night, morning, hunter, day, over }

/// The night steps, in the order they are called.
/// [whiteWolf] is called only on even nights.
enum NightStep { wolves, whiteWolf, serialKiller, silencer, bodyguard, doctor, seer, vigilante }

enum Winner { village, wolves, tanner, whiteWerewolf, serialKiller, nobody }

/// What happened, for the narrator's notebook.
enum LogKind {
  target,
  silence,
  guard,
  save,
  check,
  shot,
  pass,
  died,
  nobodyDied,
  votedOut,
  revote,
  tie,
  skipped,
  mayor,
  hunterShot,
  whiteKill,
  whitePass,
  killerKill,
  turned,
}

/// The kinds of host tap that move the game.
enum TapKind { night, morning, hunter, vote, revote, tie, mayor }

/// One host tap, kept so a game can be rebuilt by replaying them.
class Tap {
  const Tap.night(NightStep this.step, this.seat) : kind = TapKind.night, seats = const [];
  const Tap.morning() : kind = TapKind.morning, step = null, seat = null, seats = const [];
  const Tap.hunter(int this.seat) : kind = TapKind.hunter, step = null, seats = const [];
  const Tap.vote(this.seat) : kind = TapKind.vote, step = null, seats = const [];
  const Tap.revote(this.seats) : kind = TapKind.revote, step = null, seat = null;
  const Tap.tie() : kind = TapKind.tie, step = null, seat = null, seats = const [];
  const Tap.mayor() : kind = TapKind.mayor, step = null, seat = null, seats = const [];

  factory Tap.fromJson(Map<String, Object?> j) {
    final kind = TapKind.values.byName(j['k'] as String);
    final seat = j['s'] as int?;
    return switch (kind) {
      TapKind.night => Tap.night(NightStep.values.byName(j['n'] as String), seat),
      TapKind.morning => const Tap.morning(),
      TapKind.hunter => Tap.hunter(seat!),
      TapKind.vote => Tap.vote(seat),
      TapKind.revote => Tap.revote([for (final i in j['t'] as List) i as int]),
      TapKind.tie => const Tap.tie(),
      TapKind.mayor => const Tap.mayor(),
    };
  }

  final TapKind kind;

  /// The night step picked for, for [TapKind.night].
  final NightStep? step;

  /// The seat picked; null for a night step with nobody, or for nobody voted out.
  final int? seat;

  /// The tied players, for [TapKind.revote].
  final List<int> seats;

  Map<String, Object?> toJson() => {
    'k': kind.name,
    if (step != null) 'n': step!.name,
    if (seat != null) 's': seat,
    if (kind == TapKind.revote) 't': seats,
  };
}

class LogLine {
  const LogLine(this.kind, {this.seat, this.sawWolf, this.shotsLeft, this.seats = const []});

  final LogKind kind;
  final int? seat;

  /// The tied players, for [LogKind.revote].
  final List<int> seats;

  /// The Seer's (Detective's) answer, for [LogKind.check].
  final bool? sawWolf;

  /// The Vigilante's shots left after a [LogKind.shot] or [LogKind.pass].
  final int? shotsLeft;
}

/// One night or one day of the log.
class LogBlock {
  LogBlock({required this.night, required this.number});

  final bool night;
  final int number;
  final List<LogLine> lines = [];
}

/// The rules of Werewolf, with no screen code. It moves one narrator step
/// at a time: a night pick, the morning news, the Hunter's shot, the vote.
class WerewolfGame {
  /// Deals the roles from [setup] to [names] at random.
  WerewolfGame({required List<String> names, required RoleSetup setup, bool skipDeadRoles = false, Random? rng})
    : this.dealt(
        names,
        setup.roles(names.length)..shuffle(rng ?? Random()),
        skipDeadRoles: skipDeadRoles,
        vigilanteShots: setup.vigilanteShots,
      );

  /// Gives [roles] to [names] in order (for tests).
  WerewolfGame.dealt(List<String> names, List<Role> roles, {this.skipDeadRoles = false, int vigilanteShots = 1})
    : players = [for (var i = 0; i < names.length; i++) WPlayer(names[i], roles[i])],
      dealtRoles = List.unmodifiable(roles),
      startingShots = vigilanteShots,
      shotsLeft = vigilanteShots {
    steps = [
      for (final s in NightStep.values)
        if (s == NightStep.wolves || roles.contains(_roleOf(s))) s,
    ];
    _startNight();
  }

  final List<WPlayer> players;

  /// The roles as dealt, in seat order.
  final List<Role> dealtRoles;

  /// The Vigilante's shots at the start of the game.
  final int startingShots;

  final List<Tap> _taps = [];

  /// The host taps that changed the game, oldest first.
  List<Tap> get taps => List.unmodifiable(_taps);

  /// Runs [tap]; returns true and records it only if the game changed.
  bool apply(Tap tap) {
    final changed = switch (tap.kind) {
      TapKind.night => tap.step == step && chooseNight(tap.seat),
      TapKind.morning => finishMorning(),
      TapKind.hunter => hunterShoot(tap.seat!),
      TapKind.vote => vote(tap.seat),
      TapKind.revote => startRevote(tap.seats),
      TapKind.tie => this.tie(),
      TapKind.mayor => revealMayor(),
    };
    if (changed) _taps.add(tap);
    return changed;
  }

  /// A game dealt the same way, with [taps] applied in order.
  static WerewolfGame replay(
    List<String> names,
    List<Role> roles,
    List<Tap> taps, {
    bool skipDeadRoles = false,
    int vigilanteShots = 1,
  }) {
    final game = WerewolfGame.dealt(names, roles, skipDeadRoles: skipDeadRoles, vigilanteShots: vigilanteShots);
    for (final t in taps) {
      game.apply(t);
    }
    return game;
  }

  /// A new game one tap earlier. Throws [StateError] with no taps.
  WerewolfGame undone() {
    if (_taps.isEmpty) throw StateError('Nothing to undo');
    return replay(
      [for (final p in players) p.name],
      dealtRoles,
      _taps.sublist(0, _taps.length - 1),
      skipDeadRoles: skipDeadRoles,
      vigilanteShots: startingShots,
    );
  }

  /// When roles are revealed on death, everyone knows who is dead, so dead
  /// roles are not called at night. When roles are secret they still are,
  /// with the narrator pretending to wait.
  final bool skipDeadRoles;
  late final List<NightStep> steps;
  int night = 0;
  WPhase phase = WPhase.night;
  NightStep? step;
  int? _wolfPick;
  int? _doctorPick;
  int? _guardPick;
  int? _silencePick;
  int? _shotPick;
  int? _whitePick;
  int? _killerPick;

  /// Shots the Vigilante has left.
  int shotsLeft;

  /// Who may not speak today (the Silencer's pick, if they survived the
  /// night); cleared when the next night starts.
  int? silenced;

  /// The Seer's answer this night: true when they checked a werewolf.
  bool? seerSawWolf;

  /// Who died this morning, or in the last vote or shot.
  List<int> lastDeaths = [];

  /// The seat of a dead Hunter who must shoot now.
  int? hunter;
  WPhase _afterHunter = WPhase.day;
  Winner? winner;

  /// Every night and day so far, oldest first.
  final List<LogBlock> log = [];

  void _note(LogKind kind, {int? seat, bool? sawWolf, int? shotsLeft, List<int> seats = const []}) {
    if (log.isNotEmpty) log.last.lines.add(LogLine(kind, seat: seat, sawWolf: sawWolf, shotsLeft: shotsLeft, seats: seats));
  }

  /// The tied players being voted on again, during a re-vote.
  List<int>? revote;

  /// Starts a re-vote between [tied] (at least two living players).
  bool startRevote(List<int> tied) {
    final seats = tied.toSet().where(_alive).toList()..sort();
    if (phase != WPhase.day || revote != null || seats.length < 2) return false;
    revote = seats;
    _note(LogKind.revote, seats: seats);
    return true;
  }

  /// A tie the group settles with nobody out, without a re-vote.
  bool tie() {
    if (phase != WPhase.day) return false;
    revote = null;
    _note(LogKind.tie);
    lastDeaths = [];
    _startNight();
    return true;
  }

  /// Nobody is voted out today, without a tie.
  void skipVote() {
    if (phase != WPhase.day) return;
    revote = null;
    _note(LogKind.skipped);
    lastDeaths = [];
    _startNight();
  }

  /// The Mayor's seat once they have revealed themselves.
  int? _mayor;

  /// True when the narrator may reveal the Mayor: by day, alive, not yet.
  bool get canRevealMayor =>
      phase == WPhase.day && _mayor == null && players.any((p) => p.role == Role.mayor && p.alive);

  bool revealMayor() {
    if (!canRevealMayor) return false;
    _mayor = players.indexWhere((p) => p.role == Role.mayor);
    _note(LogKind.mayor, seat: _mayor);
    return true;
  }

  /// The revealed Mayor's seat while they live; their hand counts as two.
  int? get revealedMayor {
    final m = _mayor;
    return m != null && players[m].alive ? m : null;
  }

  /// The Cursed the pack bit last night, at this night's wolf turn: the
  /// narrator taps them on the shoulder to join the pack. Otherwise null.
  int? get newlyTurned {
    if (phase != WPhase.night || step != NightStep.wolves) return null;
    final i = players.indexWhere((p) => p.alive && p.turnedNight == night - 1);
    return i >= 0 ? i : null;
  }

  /// Every seat on the werewolf (Mafia) team.
  List<int> get wolfSeats => [for (var i = 0; i < players.length; i++) if (players[i].team == Team.wolves) i];

  bool _alive(int i) => i >= 0 && i < players.length && players[i].alive;

  static Role _roleOf(NightStep s) => switch (s) {
    NightStep.wolves => Role.werewolf,
    NightStep.doctor => Role.doctor,
    NightStep.seer => Role.seer,
    NightStep.silencer => Role.silencer,
    NightStep.bodyguard => Role.bodyguard,
    NightStep.vigilante => Role.vigilante,
    NightStep.whiteWolf => Role.whiteWerewolf,
    NightStep.serialKiller => Role.serialKiller,
  };

  bool _roleDead(NightStep s) => s == NightStep.wolves
      ? !players.any((p) => p.team == Team.wolves && p.alive)
      : !players.any((p) => p.role == _roleOf(s) && p.alive);

  /// True when the Vigilante is alive but out of shots: still called, with
  /// the narrator pretending to wait, so nobody learns it.
  bool get stepNoShots => step == NightStep.vigilante && !stepRoleDead && shotsLeft <= 0;

  /// True when this step may choose nobody (the Vigilante holding fire, or
  /// the White Werewolf sparing the pack).
  bool get stepCanPass =>
      (step == NightStep.vigilante && !stepRoleDead && shotsLeft > 0) ||
      (step == NightStep.whiteWolf && !stepRoleDead);

  /// True when a living killer has nobody it may pick: the pack when only
  /// werewolves are alive, or the White Werewolf when no other werewolf is.
  /// The narrator pretends to wait, so the turn sounds like any other.
  bool get stepNoTargets =>
      !stepRoleDead &&
      ((step == NightStep.wolves && _packHasNoTargets) || (step == NightStep.whiteWolf && choices.isEmpty));

  bool get _packHasNoTargets => !players.any((p) => p.alive && p.team != Team.wolves);

  /// Steps not called tonight: the White Werewolf on odd nights; and, when
  /// dead roles are skipped, dead roles and a pack with nobody to kill.
  bool _skipStep(NightStep s) =>
      (s == NightStep.whiteWolf && night.isOdd) ||
      (skipDeadRoles && (_roleDead(s) || (s == NightStep.wolves && _packHasNoTargets)));

  /// True when this night step's role is dead: the narrator still calls it.
  bool get stepRoleDead {
    final s = step;
    return s != null && _roleDead(s);
  }

  /// The players who may be picked right now.
  List<int> get choices {
    final living = [for (var i = 0; i < players.length; i++) if (players[i].alive) i];
    if (phase == WPhase.hunter) return living.where((i) => i != hunter).toList();
    if (phase == WPhase.day) return revote ?? living;
    if (phase != WPhase.night) return const [];
    return switch (step) {
      _ when stepNoShots => const [],
      NightStep.wolves => living.where((i) => players[i].team != Team.wolves).toList(),
      NightStep.seer => living.where((i) => players[i].role != Role.seer).toList(),
      NightStep.bodyguard => living.where((i) => players[i].role != Role.bodyguard).toList(),
      NightStep.vigilante => living.where((i) => players[i].role != Role.vigilante).toList(),
      NightStep.whiteWolf =>
        living.where((i) => players[i].team == Team.wolves && players[i].role != Role.whiteWerewolf).toList(),
      NightStep.serialKiller => living.where((i) => players[i].role != Role.serialKiller).toList(),
      _ => living,
    };
  }

  void _startNight() {
    night++;
    phase = WPhase.night;
    revote = null;
    log.add(LogBlock(night: true, number: night));
    _wolfPick = null;
    _whitePick = null;
    _killerPick = null;
    _doctorPick = null;
    _guardPick = null;
    _silencePick = null;
    _shotPick = null;
    silenced = null;
    seerSawWolf = null;
    _stepFrom(0);
  }

  /// Moves to the first step from [index] on that is called tonight, or to
  /// dawn when none is left.
  void _stepFrom(int index) {
    var next = index;
    while (next < steps.length && _skipStep(steps[next])) {
      next++;
    }
    if (next < steps.length) {
      step = steps[next];
    } else {
      _dawn();
    }
  }

  /// The pick for this night step. [seat] is null only when the step's role
  /// is dead; other picks outside [choices] are ignored.
  bool chooseNight(int? seat) {
    if (phase != WPhase.night) return false;
    if (seat == null ? !(stepRoleDead || stepNoShots || stepCanPass || stepNoTargets) : !choices.contains(seat)) {
      return false;
    }
    switch (step!) {
      case NightStep.wolves:
        _wolfPick = seat;
        if (seat != null) _note(LogKind.target, seat: seat);
      case NightStep.doctor:
        _doctorPick = seat;
        if (seat != null) _note(LogKind.save, seat: seat);
      case NightStep.seer:
        if (seat != null) {
          final p = players[seat];
          seerSawWolf = p.team == Team.wolves && p.role != Role.godfather;
          _note(LogKind.check, seat: seat, sawWolf: seerSawWolf);
        }
      case NightStep.silencer:
        _silencePick = seat;
        if (seat != null) _note(LogKind.silence, seat: seat);
      case NightStep.bodyguard:
        _guardPick = seat;
        if (seat != null) _note(LogKind.guard, seat: seat);
      case NightStep.whiteWolf:
        _whitePick = seat;
        if (seat != null) {
          _note(LogKind.whiteKill, seat: seat);
        } else if (stepCanPass) {
          _note(LogKind.whitePass);
        }
      case NightStep.serialKiller:
        _killerPick = seat;
        if (seat != null) _note(LogKind.killerKill, seat: seat);
      case NightStep.vigilante:
        if (seat != null) {
          _shotPick = seat;
          shotsLeft--;
          _note(LogKind.shot, seat: seat, shotsLeft: shotsLeft);
        } else if (stepCanPass) {
          _note(LogKind.pass, shotsLeft: shotsLeft);
        }
    }
    _stepFrom(steps.indexOf(step!) + 1);
    return true;
  }

  void _dawn() {
    step = null;
    final deaths = <int>[];
    final pick = _wolfPick;
    // The werewolves can't kill the Serial Killer.
    if (pick != null && pick != _doctorPick && players[pick].role != Role.serialKiller) {
      final guard = players.indexWhere((p) => p.role == Role.bodyguard && p.alive);
      final victim = guard >= 0 && _guardPick == pick ? guard : pick;
      final others = [_whitePick, _killerPick, _shotPick];
      // The Doctor can also save a Bodyguard who takes the hit.
      if (victim != _doctorPick) {
        final p = players[victim];
        // The bite turns the Cursed instead of killing them, unless another
        // killer picked them too.
        if (p.role == Role.cursed && p.turnedNight == null && !others.contains(victim)) {
          p.turnedNight = night;
          _note(LogKind.turned, seat: victim);
        } else {
          deaths.add(victim);
        }
      }
    }
    for (final other in [_whitePick, _killerPick, _shotPick]) {
      if (other != null && other != _doctorPick && !deaths.contains(other)) deaths.add(other);
    }
    lastDeaths = deaths;
    for (final i in lastDeaths) {
      players[i].alive = false;
      _note(LogKind.died, seat: i);
    }
    if (deaths.isEmpty) _note(LogKind.nobodyDied);
    final quiet = _silencePick;
    silenced = quiet != null && players[quiet].alive ? quiet : null;
    phase = WPhase.morning;
  }

  /// After the morning news: the Hunter shoots if they died, then the day.
  bool finishMorning() {
    if (phase != WPhase.morning) return false;
    log.add(LogBlock(night: false, number: night));
    _afterDeaths(then: WPhase.day);
    return true;
  }

  /// A dead Hunter's last shot.
  bool hunterShoot(int seat) {
    if (phase != WPhase.hunter || !choices.contains(seat)) return false;
    players[seat].alive = false;
    lastDeaths = [seat];
    hunter = null;
    _note(LogKind.hunterShot, seat: seat);
    if (!_checkWin()) _goTo(_afterHunter);
    return true;
  }

  /// The day vote: [seat] is voted out, or nobody when null.
  bool vote(int? seat) {
    if (phase != WPhase.day) return false;
    if (seat == null) {
      _note(revote == null ? LogKind.skipped : LogKind.tie);
      lastDeaths = [];
      _startNight();
      return true;
    }
    if (!choices.contains(seat)) return false;
    revote = null;
    players[seat].alive = false;
    lastDeaths = [seat];
    _note(LogKind.votedOut, seat: seat);
    if (players[seat].role == Role.tanner) {
      winner = Winner.tanner;
      phase = WPhase.over;
      return true;
    }
    _afterDeaths(then: WPhase.night);
    return true;
  }

  /// A Hunter among [lastDeaths] shoots first; then check for a win, then
  /// go on to [then].
  void _afterDeaths({required WPhase then}) {
    final shooter = lastDeaths.where((i) => players[i].role == Role.hunter).firstOrNull;
    if (shooter != null && players.any((p) => p.alive)) {
      hunter = shooter;
      _afterHunter = then;
      phase = WPhase.hunter;
      return;
    }
    if (_checkWin()) return;
    _goTo(then);
  }

  void _goTo(WPhase p) => p == WPhase.night ? _startNight() : phase = p;

  /// Checks for a winner after deaths (the Tanner's win is in [vote]):
  /// nobody left; the White Werewolf or Serial Killer alone, or 1 against 1
  /// with a helpless player; the village once every werewolf and the Serial
  /// Killer are dead; the werewolves once both solo killers are dead and they
  /// are at least as many as everyone else.
  bool _checkWin() {
    final living = [for (final p in players) if (p.alive) p];
    bool alive(Role r) => living.any((p) => p.role == r);
    // A player who can't get rid of a solo killer in a final 1 against 1:
    // anyone but the Hunter (shoots when they die) and the Mayor (two votes).
    bool helpless(WPlayer p) => p.role != Role.hunter && p.role != Role.mayor;
    bool soloWins(Role killer, Role rival) {
      if (!alive(killer) || alive(rival)) return false;
      final others = living.where((p) => p.role != killer).toList();
      return others.isEmpty || (others.length == 1 && helpless(others.single));
    }

    final wolves = living.where((p) => p.team == Team.wolves).length;
    final others = living.length - wolves;
    if (living.isEmpty) {
      winner = Winner.nobody;
    } else if (soloWins(Role.whiteWerewolf, Role.serialKiller)) {
      winner = Winner.whiteWerewolf;
    } else if (soloWins(Role.serialKiller, Role.whiteWerewolf)) {
      winner = Winner.serialKiller;
    } else if (wolves == 0 && !alive(Role.serialKiller)) {
      winner = Winner.village;
    } else if (!alive(Role.whiteWerewolf) && !alive(Role.serialKiller) && wolves >= others) {
      winner = Winner.wolves;
    } else {
      return false;
    }
    phase = WPhase.over;
    return true;
  }
}
