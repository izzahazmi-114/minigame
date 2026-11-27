import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  CookProgress sample() {
    final p = CookProgress();
    p.of('milo')
      ..resume = 4
      ..grades.addAll({'scoop': 3, 'pour': 2})
      ..bestStars = 3;
    p.of('onde').resume = 2;
    return p;
  }

  test('round trip', () {
    final p = sample();
    final back = CookProgress.fromJson(jsonDecode(jsonEncode(p.toJson())));
    expect(back.toJson(), p.toJson());
    expect(back.of('milo').grades, {'scoop': 3, 'pour': 2});
    expect(back.of('milo').finished, isTrue);
    expect(back.of('onde').finished, isFalse);
    expect(back.of('onde').resume, 2);
  });

  test('bad saved data loads as fresh progress', () {
    for (final bad in <Object?>[null, 'x', {'v': 99}, {'v': 1, 'chapters': 5}, {'v': 1, 'chapters': {'a': 'oops'}}]) {
      final p = CookProgress.fromJson(bad);
      expect(p.chapters, isEmpty, reason: '$bad');
    }
  });

  test('store saves and loads', () async {
    final p = sample();
    await CookProgressStore.save('nenek', p);
    final back = await CookProgressStore.load('nenek');
    expect(back.toJson(), p.toJson());
  });

  test('a story with nothing saved loads fresh', () async {
    final p = await CookProgressStore.load('nobody');
    expect(p.chapters, isEmpty);
  });
}
