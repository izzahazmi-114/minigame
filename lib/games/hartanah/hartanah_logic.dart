import 'dart:math';

/// The rules of Hartanah Tycoon, with no drawing code.
///
/// Four players go round a 24-space board of Malaysian towns, buying them,
/// charging rent and building houses. Owning every town in a colour group
/// doubles its rent and lets you build. Players can trade towns for cash.
/// After [maxRounds] rounds the richest player wins; anyone who can't pay is
/// out.

enum SpaceKind { start, town, luck, tax, jam, rest, flood }

class Space {
  const Space(this.kind, this.name, {this.short = '', this.group = -1, this.price = 0});

  final SpaceKind kind;
  final String name;

  /// A name short enough for a board square.
  final String short;
  final int group;

  /// Price for towns, amount for taxes.
  final int price;

  bool get isTown => kind == SpaceKind.town;
}

/// The board, clockwise from Start.
const List<Space> hartanahBoard = [
  Space(SpaceKind.start, 'Start', short: 'START'),
  Space(SpaceKind.town, 'Kangar', short: 'Kangar', group: 0, price: 60),
  Space(SpaceKind.luck, 'Nasib', short: 'NASIB'),
  Space(SpaceKind.town, 'Alor Setar', short: 'A. Setar', group: 0, price: 70),
  Space(SpaceKind.tax, 'Cukai Pintu', short: 'CUKAI', price: 80),
  Space(SpaceKind.town, 'Kota Bharu', short: 'K. Bharu', group: 1, price: 100),
  Space(SpaceKind.jam, 'Traffic Jam', short: 'JAM'),
  Space(SpaceKind.town, 'Kuala Terengganu', short: 'K. Trg', group: 1, price: 100),
  Space(SpaceKind.town, 'Kuantan', short: 'Kuantan', group: 1, price: 120),
  Space(SpaceKind.luck, 'Nasib', short: 'NASIB'),
  Space(SpaceKind.town, 'Seremban', short: 'Seremban', group: 2, price: 140),
  Space(SpaceKind.town, 'Melaka', short: 'Melaka', group: 2, price: 160),
  Space(SpaceKind.rest, 'R&R Rest Stop', short: 'R&R'),
  Space(SpaceKind.town, 'Ipoh', short: 'Ipoh', group: 3, price: 180),
  Space(SpaceKind.town, 'Kuching', short: 'Kuching', group: 3, price: 180),
  Space(SpaceKind.luck, 'Nasib', short: 'NASIB'),
  Space(SpaceKind.town, 'Kota Kinabalu', short: 'K. K.', group: 3, price: 200),
  Space(SpaceKind.town, 'Johor Bahru', short: 'J. B.', group: 4, price: 220),
  Space(SpaceKind.flood, 'Banjir!', short: 'BANJIR'),
  Space(SpaceKind.town, 'George Town', short: 'G. Town', group: 4, price: 240),
  Space(SpaceKind.town, 'Putrajaya', short: 'P. Jaya', group: 4, price: 260),
  Space(SpaceKind.tax, 'Cukai Tanah', short: 'CUKAI', price: 120),
  Space(SpaceKind.town, 'Bukit Bintang', short: 'B. Bintang', group: 5, price: 320),
  Space(SpaceKind.town, 'Kuala Lumpur', short: 'K. L.', group: 5, price: 350),
];

enum LuckKind { gain, pay, collectEach, payEach, back3, toStart, toJam, perHouse, toKl }

class LuckCard {
  const LuckCard(this.text, this.kind, [this.amount = 0]);
  final String text;
  final LuckKind kind;
  final int amount;
}

const List<LuckCard> luckCards = [
  LuckCard('Ang pow from your aunty! Collect \$100', LuckKind.gain, 100),
  LuckCard('Saman! Speeding fine. Pay \$50', LuckKind.pay, 50),
  LuckCard('Hari Raya open house: everyone gives you \$20', LuckKind.collectEach, 20),
  LuckCard('Wrong turn! Go back 3 spaces', LuckKind.back3),
  LuckCard('Straight to Start. Collect \$200', LuckKind.toStart),
  LuckCard('Stuck in a jam! Go to Traffic Jam', LuckKind.toJam),
  LuckCard('Your durian stall had a great week. Collect \$150', LuckKind.gain, 150),
  LuckCard('Car service bill. Pay \$80', LuckKind.pay, 80),
  LuckCard('Repairs: pay \$25 for every house you own', LuckKind.perHouse, 25),
  LuckCard('Teh tarik for everyone! Pay each player \$10', LuckKind.payEach, 10),
  LuckCard('Road trip to Kuala Lumpur!', LuckKind.toKl),
  LuckCard('Won a lucky draw! Collect \$50', LuckKind.gain, 50),
];

class HPlayer {
  HPlayer(this.name, {this.human = false});
  final String name;
  final bool human;
  int cash = Hartanah.startCash;
  int pos = 0;
  bool out = false;

  /// Turns left to sit out in the traffic jam.
  int jam = 0;
}

enum LandKind { nothing, canBuy, rent, own, tax, luck, flood, start, rest, jamVisit, cantAfford }

class Landing {
  Landing(this.kind, {this.amount = 0, this.owner, this.card});
  final LandKind kind;
  final int amount;
  final int? owner;
  final LuckCard? card;
}

/// A deal: [from] gives [give] (and [cash], if positive) and gets [get].
class Trade {
  Trade({required this.from, required this.to, this.give = const [], this.get = const [], this.cash = 0});
  final int from;
  final int to;
  final List<int> give;
  final List<int> get;
  final int cash;
}

class Hartanah {
  Hartanah({Random? rng, this.names = const ['You', 'Ali', 'Mei', 'Siva']}) : _rng = rng ?? Random() {
    reset();
  }

  static const int startCash = 1500;
  static const int passStart = 200;
  static const int maxRounds = 20;
  static const int maxHouses = 4; // The 4th is a tower.
  static int get size => hartanahBoard.length;

  final Random _rng;
  final List<String> names;

  late List<HPlayer> players;
  final List<int?> owner = List.filled(hartanahBoard.length, null);
  final List<int> houses = List.filled(hartanahBoard.length, 0);
  int current = 0;
  int round = 1;
  (int, int) dice = (1, 1);
  int doublesInRow = 0;

  /// Everything that happened, newest last, for the screen to show.
  final List<String> log = [];
  late List<LuckCard> _deck;

  void reset() {
    players = [for (var i = 0; i < names.length; i++) HPlayer(names[i], human: i == 0)];
    owner.fillRange(0, owner.length, null);
    houses.fillRange(0, houses.length, 0);
    current = 0;
    round = 1;
    doublesInRow = 0;
    log.clear();
    _deck = [...luckCards]..shuffle(_rng);
  }

  HPlayer get me => players[current];
  String nameOf(int p) => players[p].name;
  int get activeCount => players.where((p) => !p.out).length;
  bool get isOver => activeCount <= 1 || round > maxRounds || players[0].out;

  void _log(String s) => log.add(s);

  // ---- Towns ----

  static List<int> groupTowns(int group) => [for (var i = 0; i < hartanahBoard.length; i++) if (hartanahBoard[i].group == group) i];
  static const int groups = 6;

  bool ownsGroup(int p, int group) => groupTowns(group).every((i) => owner[i] == p);
  List<int> townsOf(int p) => [for (var i = 0; i < owner.length; i++) if (owner[i] == p) i];

  static int buildCost(int i) => ((hartanahBoard[i].price / 2) / 10).round() * 10;

  int rent(int i) {
    final s = hartanahBoard[i];
    final o = owner[i];
    if (o == null) return 0;
    final base = max(4, s.price ~/ 10);
    final h = houses[i];
    if (h == 0) return ownsGroup(o, s.group) ? base * 2 : base;
    return base * const [1, 5, 12, 25, 40][h];
  }

  bool canBuy(int p) {
    final i = players[p].pos;
    return hartanahBoard[i].isTown && owner[i] == null && players[p].cash >= hartanahBoard[i].price;
  }

  void buy(int p) {
    final i = players[p].pos;
    if (!hartanahBoard[i].isTown || owner[i] != null) throw StateError('Not for sale');
    players[p].cash -= hartanahBoard[i].price;
    owner[i] = p;
    _log('${nameOf(p)} bought ${hartanahBoard[i].name} for \$${hartanahBoard[i].price}');
    if (ownsGroup(p, hartanahBoard[i].group)) _log('${nameOf(p)} owns the whole colour set!');
  }

  bool canBuild(int p, int i) =>
      owner[i] == p && hartanahBoard[i].isTown && ownsGroup(p, hartanahBoard[i].group) && houses[i] < maxHouses && players[p].cash >= buildCost(i);

  void build(int p, int i) {
    if (!canBuild(p, i)) throw StateError('Cannot build');
    players[p].cash -= buildCost(i);
    houses[i]++;
    _log('${nameOf(p)} built ${houses[i] == maxHouses ? 'a tower' : 'house ${houses[i]}'} in ${hartanahBoard[i].name}');
  }

  int netWorth(int p) {
    var w = players[p].cash;
    for (final i in townsOf(p)) {
      w += hartanahBoard[i].price + houses[i] * buildCost(i);
    }
    return w;
  }

  // ---- Money ----

  /// Sells houses, then towns, back to the bank at half price until [p] has
  /// [amount] or nothing is left.
  void _raise(int p, int amount) {
    final pl = players[p];
    while (pl.cash < amount) {
      final built = townsOf(p).where((i) => houses[i] > 0).toList();
      if (built.isNotEmpty) {
        built.sort((a, b) => houses[b].compareTo(houses[a]));
        final i = built.first;
        houses[i]--;
        pl.cash += buildCost(i) ~/ 2;
        _log('${pl.name} sold a house in ${hartanahBoard[i].name}');
        continue;
      }
      final towns = townsOf(p);
      if (towns.isEmpty) return;
      towns.sort((a, b) => hartanahBoard[a].price.compareTo(hartanahBoard[b].price));
      final i = towns.first;
      owner[i] = null;
      pl.cash += hartanahBoard[i].price ~/ 2;
      _log('${pl.name} sold ${hartanahBoard[i].name} to the bank');
    }
  }

  /// [p] pays [amount] to player [to] (or the bank). Returns false if [p]
  /// went bankrupt.
  bool charge(int p, int amount, {int? to}) {
    final pl = players[p];
    _raise(p, amount);
    if (pl.cash >= amount) {
      pl.cash -= amount;
      if (to != null) players[to].cash += amount;
      return true;
    }
    if (to != null) players[to].cash += pl.cash;
    pl.cash = 0;
    pl.out = true;
    for (final i in townsOf(p)) {
      owner[i] = null;
      houses[i] = 0;
    }
    _log('${pl.name} is bankrupt!');
    return false;
  }

  // ---- Turns ----

  (int, int) roll() {
    dice = (_rng.nextInt(6) + 1, _rng.nextInt(6) + 1);
    if (dice.$1 == dice.$2) {
      doublesInRow++;
    } else {
      doublesInRow = 0;
    }
    _log('${me.name} rolled ${dice.$1} + ${dice.$2}');
    return dice;
  }

  bool get rolledDouble => dice.$1 == dice.$2;

  /// Moves the current player [steps] forward, paying them for passing Start.
  void move(int steps) {
    final pl = me;
    final from = pl.pos;
    pl.pos = (from + steps) % size;
    if (from + steps >= size) {
      pl.cash += passStart;
      _log('${pl.name} passed Start: +\$$passStart');
    }
  }

  void sendToJam(int p) {
    players[p]
      ..pos = 6
      ..jam = 1;
    doublesInRow = 0;
    _log('${players[p].name} is stuck in Traffic Jam for a turn');
  }

  /// Handles the current player landing where they stand.
  Landing land() {
    final p = current;
    final pl = me;
    final s = hartanahBoard[pl.pos];
    switch (s.kind) {
      case SpaceKind.start:
        return Landing(LandKind.start);
      case SpaceKind.rest:
        return Landing(LandKind.rest);
      case SpaceKind.jam:
        return Landing(LandKind.jamVisit);
      case SpaceKind.flood:
        _log('Banjir! The road is flooded');
        sendToJam(p);
        return Landing(LandKind.flood);
      case SpaceKind.tax:
        _log('${pl.name} paid \$${s.price} ${s.name}');
        charge(p, s.price);
        return Landing(LandKind.tax, amount: s.price);
      case SpaceKind.luck:
        return _luck(p);
      case SpaceKind.town:
        final o = owner[pl.pos];
        if (o == null) return Landing(pl.cash >= s.price ? LandKind.canBuy : LandKind.cantAfford, amount: s.price);
        if (o == p) return Landing(LandKind.own);
        final r = rent(pl.pos);
        _log('${pl.name} paid \$$r rent to ${nameOf(o)} for ${s.name}');
        charge(p, r, to: o);
        return Landing(LandKind.rent, amount: r, owner: o);
    }
  }

  Landing _luck(int p) {
    if (_deck.isEmpty) _deck = [...luckCards]..shuffle(_rng);
    final c = _deck.removeLast();
    final pl = players[p];
    _log('${pl.name} drew Nasib: ${c.text}');
    switch (c.kind) {
      case LuckKind.gain:
        pl.cash += c.amount;
      case LuckKind.pay:
        charge(p, c.amount);
      case LuckKind.collectEach:
        for (var q = 0; q < players.length; q++) {
          if (q != p && !players[q].out) charge(q, c.amount, to: p);
        }
      case LuckKind.payEach:
        for (var q = 0; q < players.length; q++) {
          if (q != p && !players[q].out && !pl.out) charge(p, c.amount, to: q);
        }
      case LuckKind.perHouse:
        final n = townsOf(p).fold(0, (a, i) => a + houses[i]);
        if (n > 0) charge(p, n * c.amount);
      case LuckKind.back3:
        pl.pos = (pl.pos - 3 + size) % size;
      case LuckKind.toStart:
        pl.pos = 0;
        pl.cash += passStart;
      case LuckKind.toJam:
        sendToJam(p);
      case LuckKind.toKl:
        pl.pos = 23;
    }
    return Landing(LandKind.luck, card: c);
  }

  /// True if the card moved its player somewhere that needs landing on.
  static bool cardMoves(LuckCard c) => c.kind == LuckKind.back3 || c.kind == LuckKind.toKl;

  /// Passes the turn on, skipping players who are out or stuck in a jam.
  void endTurn() {
    doublesInRow = 0;
    for (var k = 0; k < players.length * 2; k++) {
      current = (current + 1) % players.length;
      if (current == 0) round++;
      final pl = players[current];
      if (pl.out) continue;
      if (pl.jam > 0) {
        pl.jam--;
        _log('${pl.name} is still stuck in the jam');
        continue;
      }
      return;
    }
  }

  /// Players by net worth, richest first.
  List<int> get ranking {
    final r = [for (var p = 0; p < players.length; p++) p];
    r.sort((a, b) {
      if (players[a].out != players[b].out) return players[a].out ? 1 : -1;
      return netWorth(b).compareTo(netWorth(a));
    });
    return r;
  }

  // ---- Trading ----

  /// A town can change hands only if no town in its set has houses.
  bool tradeable(int i) => hartanahBoard[i].isTown && groupTowns(hartanahBoard[i].group).every((t) => houses[t] == 0);

  bool validTrade(Trade t) {
    if (players[t.from].out || players[t.to].out) return false;
    if (t.give.any((i) => owner[i] != t.from || !tradeable(i))) return false;
    if (t.get.any((i) => owner[i] != t.to || !tradeable(i))) return false;
    if (t.cash > 0 && players[t.from].cash < t.cash) return false;
    if (t.cash < 0 && players[t.to].cash < -t.cash) return false;
    return t.give.isNotEmpty || t.get.isNotEmpty;
  }

  void applyTrade(Trade t) {
    if (!validTrade(t)) throw StateError('Invalid trade');
    for (final i in t.give) {
      owner[i] = t.to;
    }
    for (final i in t.get) {
      owner[i] = t.from;
    }
    players[t.from].cash -= t.cash;
    players[t.to].cash += t.cash;
    final parts = [
      if (t.give.isNotEmpty) t.give.map((i) => hartanahBoard[i].name).join(', '),
      if (t.cash > 0) '\$${t.cash}',
    ];
    final back = [
      if (t.get.isNotEmpty) t.get.map((i) => hartanahBoard[i].name).join(', '),
      if (t.cash < 0) '\$${-t.cash}',
    ];
    _log('Deal! ${nameOf(t.from)} gave ${parts.isEmpty ? 'nothing' : parts.join(' + ')} for ${back.isEmpty ? 'nothing' : back.join(' + ')}');
  }
}

/// How the computers buy, build and trade.
class HartanahAi {
  HartanahAi({Random? rng}) : _rng = rng ?? Random();
  final Random _rng;

  /// Keep this much cash back for rent.
  static const int reserve = 150;

  bool wantsToBuy(Hartanah g, int p) {
    final i = g.players[p].pos;
    final s = hartanahBoard[i];
    final cash = g.players[p].cash;
    final others = Hartanah.groupTowns(s.group).where((t) => t != i);
    final completes = others.every((t) => g.owner[t] == p);
    final blocks = others.any((t) => g.owner[t] != null && g.owner[t] != p);
    final keep = completes ? 0 : (blocks ? reserve + 50 : reserve);
    return cash - s.price >= keep;
  }

  /// Towns to build on this turn, cheapest first, keeping some cash back.
  List<int> buildPlan(Hartanah g, int p) {
    final plan = <int>[];
    var cash = g.players[p].cash;
    final levels = [...g.houses];
    while (true) {
      int? best;
      for (final i in g.townsOf(p)) {
        if (!g.ownsGroup(p, hartanahBoard[i].group) || levels[i] >= Hartanah.maxHouses) continue;
        final cost = Hartanah.buildCost(i);
        if (cash - cost < reserve + 100) continue;
        // Build evenly: lowest level first.
        if (best == null || levels[i] < levels[best] || (levels[i] == levels[best] && cost < Hartanah.buildCost(best))) best = i;
      }
      if (best == null) return plan;
      plan.add(best);
      cash -= Hartanah.buildCost(best);
      levels[best]++;
    }
  }

  /// What town [i] is worth to player [p]: more if it finishes a set.
  double _value(Hartanah g, int p, int i, {required bool receiving}) {
    final s = hartanahBoard[i];
    var v = s.price.toDouble();
    final others = Hartanah.groupTowns(s.group).where((t) => t != i);
    final mineOthers = others.where((t) => g.owner[t] == p).length;
    if (mineOthers == others.length) {
      v += s.price * (receiving ? 2.0 : 3.0);
    } else if (mineOthers > 0) {
      v += s.price * 0.5;
    }
    return v;
  }

  /// Does computer [t.to] accept [t]?
  bool accepts(Hartanah g, Trade t) {
    if (!g.validTrade(t)) return false;
    final ai = t.to;
    var gain = t.cash.toDouble();
    for (final i in t.give) {
      gain += _value(g, ai, i, receiving: true);
    }
    var loss = 0.0;
    for (final i in t.get) {
      loss += _value(g, ai, i, receiving: false);
      // Never hand over the last piece of someone else's set cheaply.
      final others = Hartanah.groupTowns(hartanahBoard[i].group).where((x) => x != i);
      if (others.every((x) => g.owner[x] == t.from)) loss += hartanahBoard[i].price * 2;
    }
    return gain >= loss * 1.1;
  }

  /// A cash offer from computer [p] for a town that would finish one of its
  /// sets, if it has one worth making.
  Trade? offerFor(Hartanah g, int p, {int target = 0}) {
    if (_rng.nextDouble() > 0.5) return null;
    for (var group = 0; group < Hartanah.groups; group++) {
      final towns = Hartanah.groupTowns(group);
      final missing = towns.where((t) => g.owner[t] != p).toList();
      if (missing.length != 1) continue;
      final i = missing.first;
      if (g.owner[i] != target || !g.tradeable(i)) continue;
      final offer = ((hartanahBoard[i].price * 1.8) / 10).round() * 10;
      if (g.players[p].cash < offer + reserve) continue;
      final t = Trade(from: p, to: target, get: [i], cash: offer);
      if (g.validTrade(t)) return t;
    }
    return null;
  }
}
