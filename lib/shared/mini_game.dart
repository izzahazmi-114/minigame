import 'package:flame/components.dart' show World;
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../services/high_scores.dart';
import '../services/sound.dart';

/// Score, best score and game-over state shared by every mini game.
///
/// The Flutter HUD listens to these notifiers, so the game code never has to
/// touch widgets.
mixin MiniGame<W extends World> on FlameGame<W> {
  final ValueNotifier<int> score = ValueNotifier(0);
  final ValueNotifier<int> best = ValueNotifier(0);
  final ValueNotifier<bool> isGameOver = ValueNotifier(false);

  /// True when the run that just ended beat the saved best.
  final ValueNotifier<bool> newBest = ValueNotifier(false);

  /// Bumped each time the game asks the screen to shake; read
  /// [shakeStrength] for how hard.
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  double shakeStrength = 0;

  /// Key used to save this game's best score.
  String get scoreKey;

  /// Puts the game back in its starting state.
  void resetGame();

  /// Raw finger/mouse press and release from the game screen. Games that need
  /// press-and-hold override these; they fire even if the finger moves.
  void onPress() {}
  void onRelease() {}

  Future<void> loadBest() async {
    best.value = await HighScores.best(scoreKey);
  }

  /// Set once the game has played its own win or lose sound, so [endGame]
  /// doesn't play another on top.
  bool _resultSoundPlayed = false;

  /// Plays a sound effect.
  void sfx(Sfx s, {double volume = 0.8}) {
    if (s == Sfx.win || s == Sfx.lose || s == Sfx.gameover) _resultSoundPlayed = true;
    Sound.play(s, volume: volume);
  }

  /// Shakes the whole game view. [strength] is roughly the offset in pixels.
  void shake([double strength = 8]) {
    shakeStrength = strength;
    shakeCount.value++;
  }

  /// A short vibration on phones; does nothing where unsupported.
  void buzz({bool heavy = false}) {
    final call = heavy ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
    // Best effort: no vibration (or no Flutter binding, as in tests) is fine.
    call.catchError((Object _) {});
  }

  void addScore(int points) {
    if (isGameOver.value) return;
    score.value += points;
  }

  void endGame() {
    if (isGameOver.value) return;
    isGameOver.value = true;
    if (!_resultSoundPlayed) sfx(score.value > best.value && score.value > 0 ? Sfx.win : Sfx.gameover);
    shake(14);
    buzz(heavy: true);
    newBest.value = score.value > best.value && score.value > 0;
    if (score.value > best.value) {
      best.value = score.value;
      HighScores.save(scoreKey, score.value);
    }
  }

  void restart() {
    score.value = 0;
    isGameOver.value = false;
    newBest.value = false;
    _resultSoundPlayed = false;
    resetGame();
    resumeEngine();
  }
}
