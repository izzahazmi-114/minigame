import 'package:flutter/services.dart' show rootBundle;

import 'common_words.dart';

/// Checks whether something typed is a real English word.
///
/// The bundled list (assets/words/english.txt, made by
/// tool/make_dictionary.py) has base forms only, so common endings like
/// -s, -ed and -ing are accepted when the base word is known.
class Dictionary {
  Dictionary(Iterable<String> words) : _words = {...words, ...commonWords};

  static const String asset = 'assets/words/english.txt';
  static Dictionary? _cached;

  final Set<String> _words;

  int get length => _words.length;

  /// Loads the bundled list once. If it can't be read, falls back to the
  /// common words so games still work.
  static Future<Dictionary> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    try {
      final text = await rootBundle.loadString(asset);
      return _cached = Dictionary(text.split('\n').where((w) => w.isNotEmpty));
    } catch (_) {
      return Dictionary(const []);
    }
  }

  bool _has(String w) => w.length >= 2 && _words.contains(w);

  /// Every word, sorted, for prefix lookups. Built on first use.
  late final List<String> _sorted = _words.toList()..sort();

  /// True when some listed word starts with [prefix] (lowercase).
  bool hasPrefix(String prefix) {
    var lo = 0, hi = _sorted.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_sorted[mid].compareTo(prefix) < 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo < _sorted.length && _sorted[lo].startsWith(prefix);
  }

  bool contains(String word) {
    final w = word.toLowerCase();
    if (_has(w)) return true;
    String cut(int n) => w.length > n ? w.substring(0, w.length - n) : '';
    bool doubled(String base) => base.length >= 2 && base[base.length - 1] == base[base.length - 2] && _has(base.substring(0, base.length - 1));
    if (w.endsWith('s') && _has(cut(1))) return true; // cats
    if (w.endsWith('es') && _has(cut(2))) return true; // boxes
    if (w.endsWith('ies') && _has('${cut(3)}y')) return true; // berries
    for (final end in const ['ed', 'er', 'est']) {
      if (!w.endsWith(end)) continue;
      final base = cut(end.length);
      if (_has(base) || _has('${base}e') || doubled(base)) return true; // jumped, baked, stopped
      if (base.endsWith('i') && _has('${base.substring(0, base.length - 1)}y')) return true; // cried, happier
    }
    if (w.endsWith('ing')) {
      final base = cut(3);
      if (_has(base) || _has('${base}e') || doubled(base)) return true; // jumping, baking, running
    }
    if (w.endsWith('ly') && _has(cut(2))) return true; // quickly
    return false;
  }
}
