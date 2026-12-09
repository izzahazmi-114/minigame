import 'package:shared_preferences/shared_preferences.dart';

/// The player's favourite and recently played games, kept on the device.
/// Games are named by their score key, which stays put if a title changes.
class GameShelf {
  GameShelf._(this._prefs, this._favourites, this._recent);

  static const int maxRecent = 8;
  static const String _favouritesKey = 'shelf_favourites';
  static const String _recentKey = 'shelf_recent';

  final SharedPreferences? _prefs;
  final List<String> _favourites;
  final List<String> _recent;

  List<String> get favourites => List.unmodifiable(_favourites);
  List<String> get recent => List.unmodifiable(_recent);

  /// An empty shelf, for before [load] finishes.
  GameShelf.empty() : this._(null, [], []);

  static Future<GameShelf> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return GameShelf._(prefs, [...?prefs.getStringList(_favouritesKey)], [...?prefs.getStringList(_recentKey)]);
    } catch (_) {
      return GameShelf.empty();
    }
  }

  bool isFavourite(String key) => _favourites.contains(key);

  Future<void> toggleFavourite(String key) async {
    if (!_favourites.remove(key)) _favourites.add(key);
    await _save(_favouritesKey, _favourites);
  }

  /// Puts [key] at the front of the recent list.
  Future<void> played(String key) async {
    _recent
      ..remove(key)
      ..insert(0, key);
    if (_recent.length > maxRecent) _recent.removeRange(maxRecent, _recent.length);
    await _save(_recentKey, _recent);
  }

  Future<void> _save(String key, List<String> value) async {
    try {
      await _prefs?.setStringList(key, value);
    } catch (_) {
      // Saving is best effort; the shelf still works for this visit.
    }
  }

  /// Whether every word of [query] appears in [title] or [subtitle].
  static bool matches(String query, String title, String subtitle) {
    final text = '$title $subtitle'.toLowerCase();
    return query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).every(text.contains);
  }
}
