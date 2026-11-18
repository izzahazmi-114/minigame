import 'package:shared_preferences/shared_preferences.dart';

/// Stores the best score of each game on the device.
class HighScores {
  static String _key(String gameId) => 'best_$gameId';

  static Future<int> best(String gameId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_key(gameId)) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> save(String gameId, int score) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_key(gameId), score);
    } catch (_) {
      // Saving is best effort; the game keeps working without it.
    }
  }
}
