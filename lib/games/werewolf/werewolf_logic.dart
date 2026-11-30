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
