import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every sound effect, named after its file in assets/audio/.
///
/// The files are made by tool/make_sounds.py.
enum Sfx {
  tap,
  select,
  error,
  coin,
  star,
  success,
  win,
  lose,
  gameover,
  levelup,
  powerup,
  pop,
  merge,
  place,
  click,
  flip,
  card,
  shuffle,
  dice,
  drop,
  slide,
  whoosh,
  swing,
  jump,
  bounce,
  thud,
  hit,
  splash,
  crash,
  explosion,
  shoot,
  launch,
  punch,
  tick,
  eat,
  pour,
  skid,
  engine,
  ding,
  cheer,
  // Mystery Stories.
  heartbeat,
  rain,
  wind,
  laugh,
  whisper,
  scare,
  fuse,
  paper,
  lock,
  creak,
  thunder,
  // The Penthouse Fall.
  phoneBuzz,
  ringtone,
  deleting,
  city,
  boarding,
  shutter,
  msgSent,
  msgPing,
  // The Night Train.
  caught,
  trainRumble,
  tunnel,
  footsteps,
  paperSlide,
  powerDown,
  stationChime,
  radioStatic,
  whistle,
  torchClick,
  // Cooking Stories.
  chop,
  sizzle,
  bubble,
  pestle,
  aww,
  kampung,
}

/// Plays short sound effects, with an on/off switch that's remembered.
///
/// Sounds stay silent until [init] runs (the app calls it at start-up), so
/// tests and previews never touch the audio plugin.
class Sound {
  static const String _prefKey = 'sound_on';

  /// Whether sound effects are on. Listen to update a mute button.
  static final ValueNotifier<bool> on = ValueNotifier(true);

  static bool _ready = false;
  static final Map<Sfx, Future<AudioPool>> _pools = {};
  static final Map<Sfx, int> _lastPlayed = {};

  /// Loads the setting and warms up the most common sounds.
  static Future<void> init() async {
    _ready = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      on.value = prefs.getBool(_prefKey) ?? true;
    } catch (_) {
      // Keep the default.
    }
    for (final s in const [Sfx.tap, Sfx.pop, Sfx.coin, Sfx.place, Sfx.success]) {
      _pool(s);
    }
  }

  static Future<AudioPool> _pool(Sfx s) =>
      _pools.putIfAbsent(s, () => FlameAudio.createPool('${s.name}.wav', minPlayers: 1, maxPlayers: 4));

  /// Plays [s]. The same sound can't stack more than once every 40 ms, so
  /// a burst of events doesn't turn into noise.
  static void play(Sfx s, {double volume = 0.8}) {
    if (!_ready || !on.value) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_lastPlayed[s] ?? 0) < 40) return;
    _lastPlayed[s] = now;
    unawaited(_start(s, volume));
  }

  static Future<void> _start(Sfx s, double volume) async {
    try {
      final pool = await _pool(s);
      await pool.start(volume: volume);
    } catch (_) {
      // Sound is a nice-to-have; never let it break a game.
    }
  }

  static final Map<Sfx, AudioPlayer> _loops = {};
  static final Set<Sfx> _starting = {};
  static int _loopGeneration = 0;

  /// Plays [s] over and over (for rain and wind). Only one loop of each
  /// sound plays at a time; [stopLoops] ends them all.
  static void loop(Sfx s, {double volume = 0.5}) {
    if (!_ready || !on.value || _loops.containsKey(s) || !_starting.add(s)) return;
    final generation = _loopGeneration;
    unawaited(() async {
      try {
        final player = await FlameAudio.loop('${s.name}.wav', volume: volume);
        // Stopped while it was loading: don't leave it playing.
        if (generation != _loopGeneration) {
          await player.stop();
        } else {
          _loops[s] = player;
        }
      } catch (_) {
        // Ambience is a nice-to-have.
      } finally {
        _starting.remove(s);
      }
    }());
  }

  static void stopLoops() {
    _loopGeneration++;
    for (final p in _loops.values) {
      unawaited(p.stop().catchError((Object _) {}));
    }
    _loops.clear();
  }

  static Future<void> toggle() async {
    on.value = !on.value;
    if (on.value) play(Sfx.select);
    if (!on.value) stopLoops();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, on.value);
    } catch (_) {
      // Not saved this time; it still applies now.
    }
  }
}
