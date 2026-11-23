import 'dart:math';

/// Sentences to race on: lowercase letters and spaces only, so the on-screen
/// keyboard has every key. Grouped from short to long.
const List<List<String>> raceTexts = [
  [
    'the cat sat on a warm mat',
    'a big red bus goes up the hill',
    'my dog likes to dig in the sand',
    'we can see the moon at night',
    'the frog jumps into the pond',
    'i like rice and fried egg',
    'the sun is hot and bright today',
    'a little bird sings in the tree',
  ],
  [
    'the quick brown fox jumps over the lazy dog',
    'my friends and i play football after school',
    'the rain fell all day so we stayed inside',
    'a turtle swims slowly across the blue sea',
    'grandma makes the best curry puffs in town',
    'the train goes fast past green rice fields',
    'please pass me the red pencil on the desk',
    'we flew a big kite at the beach on sunday',
  ],
  [
    'the night market is full of tasty food and bright lights',
    'a family of monkeys climbed down the tall coconut tree',
    'every morning my brother drinks a hot cup of teh tarik',
    'the little robot rolled across the kitchen floor looking for crumbs',
    'we packed our bags and drove to the mountains for the holidays',
    'the brave firefighters rushed to put out the fire before it spread',
    'a gentle breeze moved the leaves while the children played outside',
    'the clever crow dropped stones into the jar until the water rose',
  ],
];

/// One car in the race. Car 0 is you; the rest are the computer.
class RaceCar {
  RaceCar(this.name, this.wpm);
  final String name;

  /// Typing speed in words per minute (a word is 5 characters).
  final double wpm;

  /// How much of the text this car has done, 0 to 1.
  double progress = 0;

  /// When it crossed the line, in race seconds, or null.
  double? finishTime;
  bool get finished => finishTime != null;
}

/// The rules of Typing Race, with no drawing code.
///
/// Type the sentence to drive your car. Each right letter moves you ahead;
/// a wrong one doesn't, and you have to type the right one. The computer
/// cars type at a steady speed, a bit faster each race. Finish in the top
/// three to go on to the next race.
class TypingRace {
  TypingRace({Random? rng, this.race = 1}) : _rng = rng ?? Random() {
    _setup();
  }

  static const double countdown = 3;
  static const List<String> botNames = ['Zippy', 'Turbo', 'Comet'];

  final Random _rng;

  /// Race number, from 1.
  final int race;
  late String text;
  late List<RaceCar> cars;

  /// How many letters of [text] you've typed correctly.
  int typed = 0;
  int mistakes = 0;

  /// Seconds since the green light (negative during the countdown).
  double time = -countdown;

  RaceCar get you => cars[0];
  bool get started => time >= 0;
  bool get youFinished => you.finished;

  /// Everyone who has finished, in order.
  List<RaceCar> get finishOrder => cars.where((c) => c.finished).toList()..sort((a, b) => a.finishTime!.compareTo(b.finishTime!));

  /// Your place: 1 for first. While you're still racing, where you'd be now.
  int get place {
    if (you.finished) return finishOrder.indexOf(you) + 1;
    return 1 + cars.skip(1).where((c) => c.finished || c.progress > you.progress).length;
  }

  /// The race is over once you finish, or once you're certainly last.
  bool get over => you.finished || cars.skip(1).every((c) => c.finished);

  /// Your typing speed so far.
  double get wpm => time <= 0.5 ? 0 : (typed / 5) / (min(time, you.finishTime ?? time) / 60);

  double get accuracy => typed + mistakes == 0 ? 1 : typed / (typed + mistakes);

  String get nextChar => typed < text.length ? text[typed] : '';

  void _setup() {
    final band = raceTexts[min(raceTexts.length - 1, (race - 1) ~/ 2)];
    text = band[_rng.nextInt(band.length)];
    // The computer cars spread around a base speed that rises each race.
    final base = 14.0 + 4 * (race - 1);
    cars = [
      RaceCar('You', 0),
      for (var i = 0; i < 3; i++) RaceCar(botNames[i], base * (0.8 + 0.2 * i) * (0.92 + _rng.nextDouble() * 0.16)),
    ];
  }

  /// Types one character (a letter or ' ').
  bool type(String c) {
    if (!started || you.finished) return false;
    if (c != nextChar) {
      mistakes++;
      return false;
    }
    typed++;
    you.progress = typed / text.length;
    if (typed >= text.length) you.finishTime = time;
    return true;
  }

  /// Moves time on. Returns cars that crossed the line this step.
  List<RaceCar> update(double dt) {
    if (over) return const [];
    time += dt;
    if (!started) return const [];
    final crossed = <RaceCar>[];
    for (final c in cars.skip(1)) {
      if (c.finished) continue;
      // Characters per second, with a little wobble so they don't move like
      // clockwork.
      final cps = c.wpm * 5 / 60 * (0.85 + 0.3 * _rng.nextDouble());
      c.progress = min(1, c.progress + cps * dt / text.length);
      if (c.progress >= 1) {
        c.finishTime = time;
        crossed.add(c);
      }
    }
    return crossed;
  }

  /// Points for the race: by place, plus your speed.
  int get points => switch (place) { 1 => 300, 2 => 200, 3 => 100, _ => 0 } + (wpm * 2).round();
}
