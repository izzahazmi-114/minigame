import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/services/sound.dart';

void main() {
  test('every Sfx has a wav file', () {
    for (final s in Sfx.values) {
      expect(File('assets/audio/${s.name}.wav').existsSync(), isTrue, reason: s.name);
    }
    for (final name in ['heartbeat', 'rain', 'wind', 'laugh', 'whisper', 'scare', 'fuse', 'paper', 'lock', 'creak', 'thunder', 'chop', 'sizzle', 'bubble', 'pestle', 'aww', 'kampung']) {
      expect(Sfx.values.any((s) => s.name == name), isTrue, reason: name);
    }
  });

  test('loop and stopLoops are safe before init', () {
    expect(() => Sound.loop(Sfx.values.first), returnsNormally);
    expect(Sound.stopLoops, returnsNormally);
  });
}
