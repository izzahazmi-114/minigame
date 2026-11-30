import 'dart:math';

/// The roles, with their original names.
enum Role { werewolf, seer, doctor, hunter, villager, tanner }

enum Team { village, wolves, tanner }

extension RoleInfo on Role {
  String get title => switch (this) {
    Role.werewolf => 'Werewolf',
    Role.seer => 'Seer',
    Role.doctor => 'Doctor',
    Role.hunter => 'Hunter',
    Role.villager => 'Villager',
    Role.tanner => 'Tanner',
  };

  /// What the role does, in one line.
  String get power => switch (this) {
    Role.werewolf => 'Each night, choose someone to kill with the other werewolves. By day, pretend to be a villager.',
    Role.seer => 'Each night, choose one player and learn if they are a werewolf.',
    Role.doctor => 'Each night, choose one player to save from the werewolves. You can save yourself.',
    Role.hunter => 'If you die, you take one player down with you.',
    Role.villager => 'No power. Talk, watch closely and vote out the werewolves.',
    Role.tanner => 'You hate your job. You win only if the village votes you out!',
  };

  Team get team => switch (this) {
    Role.werewolf => Team.wolves,
    Role.tanner => Team.tanner,
    _ => Team.village,
  };
}

const int minPlayers = 5;
const int maxPlayers = 12;

int defaultWolves(int players) => players <= 6 ? 1 : (players <= 9 ? 2 : 3);

/// Werewolves must be fewer than half the players.
int maxWolves(int players) => (players - 1) ~/ 2;

/// Which roles go in the game.
class RoleSetup {
  int wolves = 1;
  bool seer = true;
  bool doctor = true;
  bool hunter = false;
  bool tanner = false;

  List<Role> get specials => [if (seer) Role.seer, if (doctor) Role.doctor, if (hunter) Role.hunter, if (tanner) Role.tanner];

  /// Every role for [players] players: werewolves, then the special roles,
  /// then villagers.
  List<Role> roles(int players) => [
    for (var i = 0; i < wolves; i++) Role.werewolf,
    ...specials,
    for (var i = wolves + specials.length; i < players; i++) Role.villager,
  ];

  /// Why these roles can't be played with [players] players, or null.
  String? problem(int players) {
    if (players < minPlayers) return 'You need at least $minPlayers players.';
    if (players > maxPlayers) return 'At most $maxPlayers players can play.';
    if (wolves < 1) return 'There must be at least 1 werewolf.';
    if (wolves > maxWolves(players)) return 'Too many werewolves: at most ${maxWolves(players)} for $players players.';
    if (wolves + specials.length > players) return 'Too many roles for $players players. Switch some off.';
    return null;
  }
}

class WPlayer {
  WPlayer(this.name, this.role);

  final String name;
  final Role role;
  bool alive = true;
}

/// Where the game is. The role reveal happens before, on the screen only.
enum WPhase { night, morning, hunter, day, over }

enum NightStep { wolves, doctor, seer }

enum Winner { village, wolves, tanner }

/// The rules of Werewolf, with no screen code. It moves one narrator step
/// at a time: a night pick, the morning news, the Hunter's shot, the vote.
class WerewolfGame {
  /// Deals the roles from [setup] to [names] at random.
  WerewolfGame({required List<String> names, required RoleSetup setup, bool skipDeadRoles = false, Random? rng})
    : this.dealt(names, setup.roles(names.length)..shuffle(rng ?? Random()), skipDeadRoles: skipDeadRoles);

  /// Gives [roles] to [names] in order (for tests).
  WerewolfGame.dealt(List<String> names, List<Role> roles, {this.skipDeadRoles = false})
    : players = [for (var i = 0; i < names.length; i++) WPlayer(names[i], roles[i])] {
    steps = [
      NightStep.wolves,
      if (roles.contains(Role.doctor)) NightStep.doctor,
      if (roles.contains(Role.seer)) NightStep.seer,
    ];
    _startNight();
  }

  final List<WPlayer> players;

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

  /// The Seer's answer this night: true when they checked a werewolf.
  bool? seerSawWolf;

  /// Who died this morning, or in the last vote or shot.
  List<int> lastDeaths = [];

  /// The seat of a dead Hunter who must shoot now.
  int? hunter;
  WPhase _afterHunter = WPhase.day;
  Winner? winner;

  List<int> get wolfSeats => [for (var i = 0; i < players.length; i++) if (players[i].role == Role.werewolf) i];

  bool _alive(int i) => i >= 0 && i < players.length && players[i].alive;

  static Role _roleOf(NightStep s) => switch (s) {
    NightStep.wolves => Role.werewolf,
    NightStep.doctor => Role.doctor,
    NightStep.seer => Role.seer,
  };

  bool _roleDead(NightStep s) => !players.any((p) => p.role == _roleOf(s) && p.alive);

  /// True when this night step's role is dead: the narrator still calls it.
  bool get stepRoleDead {
    final s = step;
    return s != null && _roleDead(s);
  }

  /// The players who may be picked right now.
  List<int> get choices {
    final living = [for (var i = 0; i < players.length; i++) if (players[i].alive) i];
    if (phase == WPhase.hunter) return living.where((i) => i != hunter).toList();
    if (phase == WPhase.day) return living;
    if (phase != WPhase.night) return const [];
    return switch (step) {
      NightStep.wolves => living.where((i) => players[i].role != Role.werewolf).toList(),
      NightStep.seer => living.where((i) => players[i].role != Role.seer).toList(),
      _ => living,
    };
  }

  void _startNight() {
    night++;
    phase = WPhase.night;
    step = steps.first;
    _wolfPick = null;
    _doctorPick = null;
    seerSawWolf = null;
  }

  /// The pick for this night step. [seat] is null only when the step's role
  /// is dead; other picks outside [choices] are ignored.
  void chooseNight(int? seat) {
    if (phase != WPhase.night) return;
    if (seat == null ? !stepRoleDead : !choices.contains(seat)) return;
    switch (step!) {
      case NightStep.wolves:
        _wolfPick = seat;
      case NightStep.doctor:
        _doctorPick = seat;
      case NightStep.seer:
        if (seat != null) seerSawWolf = players[seat].role == Role.werewolf;
    }
    var next = steps.indexOf(step!) + 1;
    while (next < steps.length && skipDeadRoles && _roleDead(steps[next])) {
      next++;
    }
    if (next < steps.length) {
      step = steps[next];
    } else {
      _dawn();
    }
  }

  void _dawn() {
    step = null;
    final pick = _wolfPick;
    lastDeaths = pick != null && pick != _doctorPick ? [pick] : [];
    for (final i in lastDeaths) {
      players[i].alive = false;
    }
    phase = WPhase.morning;
  }

  /// After the morning news: the Hunter shoots if they died, then the day.
  void finishMorning() {
    if (phase != WPhase.morning) return;
    _afterDeaths(then: WPhase.day);
  }

  /// A dead Hunter's last shot.
  void hunterShoot(int seat) {
    if (phase != WPhase.hunter || !choices.contains(seat)) return;
    players[seat].alive = false;
    lastDeaths = [seat];
    hunter = null;
    if (_checkWin()) return;
    _goTo(_afterHunter);
  }

  /// The day vote: [seat] is voted out, or nobody when null.
  void vote(int? seat) {
    if (phase != WPhase.day) return;
    if (seat == null) {
      lastDeaths = [];
      _startNight();
      return;
    }
    if (!_alive(seat)) return;
    players[seat].alive = false;
    lastDeaths = [seat];
    if (players[seat].role == Role.tanner) {
      winner = Winner.tanner;
      phase = WPhase.over;
      return;
    }
    _afterDeaths(then: WPhase.night);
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

  bool _checkWin() {
    final wolves = players.where((p) => p.alive && p.role == Role.werewolf).length;
    final others = players.where((p) => p.alive && p.role != Role.werewolf).length;
    if (wolves == 0) {
      winner = Winner.village;
    } else if (wolves >= others) {
      winner = Winner.wolves;
    } else {
      return false;
    }
    phase = WPhase.over;
    return true;
  }
}
