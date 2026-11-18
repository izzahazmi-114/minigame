import 'package:flame/components.dart' show World;
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../services/high_scores.dart';

/// Score, best score and game-over state shared by every mini game.
///
/// The Flutter HUD listens to these notifiers, so the game code never has to
/// touch widgets.
mixin MiniGame<W extends World> on FlameGame<W> {
  final ValueNotifier<int> score = ValueNotifier(0);
  final ValueNotifier<int> best = ValueNotifier(0);
  final ValueNotifier<bool> isGameOver = ValueNotifier(false);

  /// Key used to save this game's best score.
  String get scoreKey;

  /// Puts the game back in its starting state.
  void resetGame();

  Future<void> loadBest() async {
    best.value = await HighScores.best(scoreKey);
  }

  void addScore(int points) {
    if (isGameOver.value) return;
    score.value += points;
  }

  void endGame() {
    if (isGameOver.value) return;
    isGameOver.value = true;
    if (score.value > best.value) {
      best.value = score.value;
      HighScores.save(scoreKey, score.value);
    }
  }

  void restart() {
    score.value = 0;
    isGameOver.value = false;
    resetGame();
    resumeEngine();
  }
}
