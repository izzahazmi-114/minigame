import 'dart:math';

/// The rules of Hot Potato, without any drawing.
///
/// Players take turns holding the potato. The holder shouts an answer to the
/// prompt and taps the potato a few times, then it passes on. A hidden fuse
/// burns the whole time; whoever holds the potato when it runs out loses a
/// heart. The last player with hearts left wins.
class PotatoMatch {
  PotatoMatch({Random? rng}) : rng = rng ?? Random();

  static const int minPlayers = 2;
  static const int maxPlayers = 8;
  static const int startLives = 3;
  static const double minFuse = 12;
  static const double maxFuse = 28;

  final Random rng;

  List<int> lives = [];
  int holder = 0;

  /// Taps the holder still needs before the potato passes.
  int tapsLeft = 0;

  /// Taps this holder needed in total.
  int tapsNeeded = 0;

  String prompt = '';

  /// Seconds the current fuse lasts, and how long it has burned.
  double fuse = 0;
  double burned = 0;

  int passes = 0;
  int round = 0;

  /// Who held the potato at the last explosion.
  int? burnedPlayer;

  int get players => lives.length;

  bool alive(int p) => lives[p] > 0;

  int get aliveCount => lives.where((l) => l > 0).length;

  /// The last player standing, once there is only one.
  int? get winner => aliveCount == 1 ? lives.indexWhere((l) => l > 0) : null;

  /// 0 at the start of the fuse, 1 when it goes off.
  double get heat => fuse == 0 ? 0 : (burned / fuse).clamp(0.0, 1.0);

  void start(int playerCount) {
    lives = List.filled(playerCount.clamp(minPlayers, maxPlayers), startLives);
    passes = 0;
    round = 0;
    burnedPlayer = null;
    newRound(rng.nextInt(players));
  }

  /// Lights a new fuse with [first] holding the potato.
  void newRound(int first) {
    round++;
    holder = alive(first) ? first : nextAlive(first);
    fuse = minFuse + rng.nextDouble() * (maxFuse - minFuse);
    burned = 0;
    _newTurn();
  }

  void _newTurn() {
    tapsNeeded = 3 + rng.nextInt(4);
    tapsLeft = tapsNeeded;
    var next = potatoPrompts[rng.nextInt(potatoPrompts.length)];
    // Avoid the same prompt twice in a row.
    while (next == prompt && potatoPrompts.length > 1) {
      next = potatoPrompts[rng.nextInt(potatoPrompts.length)];
    }
    prompt = next;
  }

  /// The next player after [p] who still has hearts.
  int nextAlive(int p) {
    for (var i = 1; i <= players; i++) {
      final q = (p + i) % players;
      if (alive(q)) return q;
    }
    return p;
  }

  /// The holder taps the potato. Returns true when that passes it on.
  bool tap() {
    if (tapsLeft <= 0) return false;
    tapsLeft--;
    if (tapsLeft > 0) return false;
    passes++;
    holder = nextAlive(holder);
    _newTurn();
    return true;
  }

  /// Burns the fuse. Returns true if the potato explodes.
  bool burn(double dt) {
    if (burned >= fuse) return false;
    burned += dt;
    if (burned < fuse) return false;
    burnedPlayer = holder;
    lives[holder] = max(0, lives[holder] - 1);
    return true;
  }

  /// Seconds between ticks: slow at first, frantic near the end.
  double get tickGap => 0.9 - 0.75 * heat * heat;
}

/// Things to shout while holding the potato.
const potatoPrompts = <String>[
  'Name a Malaysian food!',
  'Name a fruit!',
  'Name an animal!',
  'Name a state in Malaysia!',
  'Name a colour!',
  'Name something yellow!',
  'Name a country!',
  'Name a sport!',
  'Name a drink!',
  'Name something in a kitchen!',
  'Name a cartoon character!',
  'Name a job!',
  'Name something with wheels!',
  'Name a body part!',
  'Name something cold!',
  'Name a song!',
  'Name a vegetable!',
  'Name something at the beach!',
  'Name a school subject!',
  'Name a bird!',
  'Name a sea creature!',
  'Name something round!',
  'Name a kuih!',
  'Name a festival!',
  'Name something you wear!',
  'Name a number bigger than 100!',
  'Name a word that rhymes with "cat"!',
  'Name something in the sky!',
  'Name a famous person!',
  'Name a pasar malam snack!',
  'Name an insect!',
  'Name something that is loud!',
  'Name a game!',
  'Name a city!',
  'Name something sticky!',
  'Name a shape!',
  'Name a superhero!',
  'Name a musical instrument!',
  'Name something you find in a bag!',
  'Name a flower!',
];
