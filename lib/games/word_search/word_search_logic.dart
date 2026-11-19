import 'dart:math';

/// A word list for one puzzle.
class WordTheme {
  const WordTheme(this.name, this.words);

  final String name;
  final List<String> words;
}

/// Themes alternate between English and Malay.
const List<WordTheme> wordThemes = [
  WordTheme('Animals', ['TIGER', 'ELEPHANT', 'MONKEY', 'RABBIT', 'TURTLE', 'PARROT', 'ZEBRA', 'GIRAFFE', 'DOLPHIN', 'PENGUIN', 'LION', 'HORSE', 'CAMEL']),
  WordTheme('Makanan', ['NASI', 'LEMAK', 'ROTI', 'CANAI', 'LAKSA', 'RENDANG', 'KUIH', 'SAMBAL', 'CENDOL', 'KETUPAT', 'DODOL', 'ROJAK', 'APAM', 'KARI', 'SATE']),
  WordTheme('Fruits', ['APPLE', 'BANANA', 'MANGO', 'ORANGE', 'GRAPE', 'CHERRY', 'LEMON', 'PAPAYA', 'MELON', 'PEACH', 'KIWI', 'COCONUT']),
  WordTheme('Haiwan', ['HARIMAU', 'GAJAH', 'MONYET', 'ARNAB', 'BURUNG', 'KUCING', 'ANJING', 'IKAN', 'ULAR', 'BUAYA', 'KAMBING', 'LEMBU', 'ITIK', 'RUSA']),
  WordTheme('Space', ['PLANET', 'ROCKET', 'COMET', 'GALAXY', 'ORBIT', 'MOON', 'STAR', 'SATURN', 'MARS', 'METEOR', 'ALIEN', 'SPACE']),
  WordTheme('Buah', ['DURIAN', 'RAMBUTAN', 'MANGGIS', 'NANGKA', 'BETIK', 'PISANG', 'NANAS', 'EPAL', 'LANGSAT', 'CEMPEDAK', 'KELAPA', 'TEMBIKAI', 'SALAK']),
  WordTheme('Warna', ['MERAH', 'BIRU', 'HIJAU', 'KUNING', 'PUTIH', 'HITAM', 'UNGU', 'OREN', 'COKLAT', 'KELABU']),
];

/// A word hidden in the grid.
class PlacedWord {
  const PlacedWord(this.word, this.cells);

  final String word;

  /// Cell indexes from the first letter to the last.
  final List<int> cells;
}

/// The rules of Word Search, with no drawing code.
class WordSearch {
  WordSearch({this.size = 10, Random? rng}) : _rng = rng ?? Random();

  final int size;
  final Random _rng;

  late List<String> letters = List.filled(size * size, '');
  final List<PlacedWord> words = [];
  final Set<String> found = {};
  WordTheme theme = wordThemes.first;

  static const _forward = [(1, 0), (0, 1)];
  static const _diagonal = [(1, 1), (1, -1)];
  static const _all = [(1, 0), (0, 1), (1, 1), (1, -1), (-1, 0), (0, -1), (-1, -1), (-1, 1)];

  /// Directions allowed at [level]: across and down first, then diagonals,
  /// then backwards too.
  static List<(int, int)> directionsFor(int level) => level <= 1 ? _forward : (level <= 3 ? [..._forward, ..._diagonal] : _all);

  static int wordCountFor(int level) => min(9, 5 + level);

  /// Seconds allowed for [level].
  static int timeFor(int level) => max(90, 150 - (level - 1) * 6);

  /// Builds the puzzle for [level].
  void generate(int level) {
    theme = wordThemes[(level - 1) % wordThemes.length];
    final dirs = directionsFor(level);
    final pool = theme.words.where((w) => w.length <= size).toList()..shuffle(_rng);
    final count = min(wordCountFor(level), pool.length);

    for (var attempt = 0; attempt < 50; attempt++) {
      letters = List.filled(size * size, '');
      words.clear();
      found.clear();
      final chosen = pool.take(count).toList()..sort((a, b) => b.length.compareTo(a.length));
      var ok = true;
      for (final w in chosen) {
        final placed = _place(w, dirs);
        if (placed == null) {
          ok = false;
          break;
        }
        words.add(placed);
      }
      if (ok) break;
      pool.shuffle(_rng);
    }
    const alphabet = 'ABCDEFGHIJKLMNOPRSTUWY';
    for (var i = 0; i < letters.length; i++) {
      if (letters[i].isEmpty) letters[i] = alphabet[_rng.nextInt(alphabet.length)];
    }
  }

  PlacedWord? _place(String w, List<(int, int)> dirs) {
    for (var t = 0; t < 300; t++) {
      final (dx, dy) = dirs[_rng.nextInt(dirs.length)];
      final x0 = _rng.nextInt(size), y0 = _rng.nextInt(size);
      final x1 = x0 + dx * (w.length - 1), y1 = y0 + dy * (w.length - 1);
      if (x1 < 0 || x1 >= size || y1 < 0 || y1 >= size) continue;
      final cells = [for (var k = 0; k < w.length; k++) (y0 + dy * k) * size + (x0 + dx * k)];
      var fits = true;
      for (var k = 0; k < w.length; k++) {
        final c = letters[cells[k]];
        if (c.isNotEmpty && c != w[k]) {
          fits = false;
          break;
        }
      }
      if (!fits) continue;
      for (var k = 0; k < w.length; k++) {
        letters[cells[k]] = w[k];
      }
      return PlacedWord(w, cells);
    }
    return null;
  }

  /// The cells on the straight line from [from] to [to], or null if the
  /// two aren't in a row, column or diagonal.
  List<int>? line(int from, int to) {
    final x0 = from % size, y0 = from ~/ size, x1 = to % size, y1 = to ~/ size;
    final dx = x1 - x0, dy = y1 - y0;
    if (dx != 0 && dy != 0 && dx.abs() != dy.abs()) return null;
    final n = max(dx.abs(), dy.abs());
    final sx = dx.sign, sy = dy.sign;
    return [for (var k = 0; k <= n; k++) (y0 + sy * k) * size + (x0 + sx * k)];
  }

  /// Checks a selection. Returns the word found, if it is a new one.
  PlacedWord? select(List<int> cells) {
    for (final w in words) {
      if (found.contains(w.word) || w.cells.length != cells.length) continue;
      final same = _equal(w.cells, cells) || _equal(w.cells, cells.reversed.toList());
      if (same) {
        found.add(w.word);
        return w;
      }
    }
    return null;
  }

  static bool _equal(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool get complete => found.length == words.length;
}
