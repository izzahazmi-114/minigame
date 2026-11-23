import 'dart:math';

/// Words to type, from short to long. Each climb picks from the band that
/// fits how high you are.
const List<List<String>> lavaWords = [
  // 3-4 letters
  ['run', 'hop', 'jump', 'fire', 'hot', 'red', 'sun', 'rock', 'step', 'up', 'go', 'fast', 'cat', 'dog', 'map', 'key', 'box', 'top', 'sky', 'fly',
   'cup', 'pen', 'hat', 'bat', 'egg', 'ice', 'zip', 'win', 'yes', 'boom', 'cool', 'lava', 'heat', 'ash', 'glow'],
  // 4-5 letters
  ['flame', 'climb', 'brave', 'quick', 'magma', 'stone', 'smoke', 'spark', 'block', 'ledge', 'tiger', 'apple', 'happy', 'water', 'cloud', 'green',
   'river', 'storm', 'light', 'heart', 'jelly', 'pizza', 'zebra', 'tower', 'leap', 'burn', 'melt', 'safe', 'rope', 'wind'],
  // 5-7 letters
  ['volcano', 'escape', 'danger', 'bridge', 'hurry', 'rescue', 'crystal', 'blazing', 'monkey', 'rocket', 'jumping', 'summit', 'thunder', 'basket',
   'planet', 'dragon', 'pencil', 'kitchen', 'balloon', 'shadow', 'mirror', 'sizzle', 'boiling', 'glowing', 'crumble'],
  // 6-10 letters
  ['eruption', 'adventure', 'mountain', 'firework', 'keyboard', 'champion', 'elephant', 'butterfly', 'dinosaur', 'treasure', 'lightning',
   'skyscraper', 'chocolate', 'umbrella', 'spaceship', 'waterfall', 'molten', 'explorer', 'pineapple', 'brilliant'],
];

/// One block to stand on. Block i sits at height i; [lane] is -1, 0 or 1.
class LavaBlock {
  LavaBlock(this.lane, this.word);
  final int lane;
  final String word;
}

enum LavaResult { right, wrong, jumped, ignored }

/// The rules of Lava Leap, with no drawing code.
///
/// You stand on a block. The next block up shows a word: type it and you
/// jump there. Lava rises the whole time, faster the higher you get. If it
/// reaches your block, you're out.
class LavaLeap {
  LavaLeap({Random? rng}) : _rng = rng ?? Random() {
    blocks.add(LavaBlock(0, ''));
    _ensureAhead();
  }

  /// Seconds before the lava starts rising.
  static const double graceTime = 2.0;
  static const double startLava = -2.0;

  final Random _rng;
  final List<LavaBlock> blocks = [];

  /// Index (and height) of the block you're on.
  int at = 0;

  /// Height of the top of the lava, in blocks.
  double lava = startLava;
  String typed = '';
  int mistakes = 0;
  int wordMistakes = 0;
  int lettersTyped = 0;
  int perfectWords = 0;
  double time = 0;
  bool dead = false;

  LavaBlock get next => blocks[at + 1];

  /// How fast the lava rises, in blocks per second.
  double get speed => min(1.1, 0.22 + 0.012 * at);

  /// How many blocks of room you have before the lava reaches you.
  double get room => at - lava;

  List<String> bandFor(int height) => lavaWords[min(lavaWords.length - 1, height ~/ 10)];

  void _ensureAhead() {
    while (blocks.length < at + 6) {
      final h = blocks.length;
      final prev = blocks.last;
      // Step to a different lane each time so the climb zigzags.
      final lanes = [-1, 0, 1]..remove(prev.lane);
      final lane = lanes[_rng.nextInt(lanes.length)];
      final band = bandFor(h);
      final recent = blocks.skip(max(0, blocks.length - 8)).map((b) => b.word).toSet();
      var word = band[_rng.nextInt(band.length)];
      for (var i = 0; i < 10 && recent.contains(word); i++) {
        word = band[_rng.nextInt(band.length)];
      }
      blocks.add(LavaBlock(lane, word));
    }
  }

  /// Types one letter of the next block's word.
  LavaResult type(String letter) {
    if (dead) return LavaResult.ignored;
    final word = next.word;
    if (letter.toLowerCase() != word[typed.length]) {
      mistakes++;
      wordMistakes++;
      return LavaResult.wrong;
    }
    typed += letter.toLowerCase();
    lettersTyped++;
    if (typed.length < word.length) return LavaResult.right;
    if (wordMistakes == 0) perfectWords++;
    at++;
    typed = '';
    wordMistakes = 0;
    _ensureAhead();
    return LavaResult.jumped;
  }

  /// Moves time on. Returns true the moment the lava catches you.
  bool update(double dt) {
    if (dead) return false;
    time += dt;
    if (time < graceTime) return false;
    lava += speed * dt;
    // Lava never falls more than a few blocks behind, so climbing fast
    // can't make you totally safe.
    lava = max(lava, at - 4.0);
    if (lava >= at) {
      dead = true;
      return true;
    }
    return false;
  }
}
