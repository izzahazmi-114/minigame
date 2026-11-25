import 'dart:ui';

import '../../../services/sound.dart' show Sfx;

class SoundSearchConfig {
  const SoundSearchConfig({required this.target, required this.roomArt, this.findRadius = 28, this.sound = Sfx.laugh});

  /// Where the hidden thing is, in world units.
  final Offset target;
  final String roomArt;
  final double findRadius;

  /// What you hear, louder as the torch gets closer.
  final Sfx sound;
}

/// Find something hidden by its sound: louder as the torch gets closer.
class SoundSearch {
  SoundSearch(this.config);

  final SoundSearchConfig config;
  bool found = false;

  static const double farAway = 400;

  /// 1 right on the target, falling to 0.05 at [farAway] or more.
  double loudness(Offset torch) {
    final d = (torch - config.target).distance;
    if (d >= farAway) return 0.05;
    return 1 - 0.95 * d / farAway;
  }

  bool tryFind(Offset tap) {
    if ((tap - config.target).distance <= config.findRadius) found = true;
    return found;
  }
}
