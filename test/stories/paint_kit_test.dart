import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/painting.dart';
import 'package:minigame/stories/scene/paint_kit.dart';

const _rect = Rect.fromLTWH(0, 0, 100, 100);

Future<Uint8List> _render(void Function(Canvas c) draw) async {
  final rec = ui.PictureRecorder();
  draw(Canvas(rec, _rect));
  final img = await rec.endRecording().toImage(100, 100);
  final data = await img.toByteData();
  return data!.buffer.asUint8List();
}

void main() {
  setUp(resetPaintKitCache);

  test('textures build once', () {
    for (var i = 0; i < 120; i++) {
      final c = Canvas(ui.PictureRecorder());
      woodFloor(c, _rect, const Color(0xFF6B4A2E), cacheKey: 'a');
      wallpaper(c, _rect, const Color(0xFF3A3050), WallPattern.damask, cacheKey: 'w');
      grain(c, _rect);
    }
    expect(paintKitBuilds['a'], 1);
    expect(paintKitBuilds['w'], 1);
    expect(paintKitBuilds['grain'], 1);
  });

  test('size change replaces the cache entry', () {
    void d(Rect r) => woodFloor(Canvas(ui.PictureRecorder()), r, const Color(0xFF6B4A2E), cacheKey: 'b');
    d(const Rect.fromLTWH(0, 0, 100, 100));
    d(const Rect.fromLTWH(0, 0, 200, 200));
    d(const Rect.fromLTWH(0, 0, 200, 200));
    expect(paintKitBuilds['b'], 2);
  });

  test('textures are stable', () async {
    void d(Canvas c) => woodFloor(c, _rect, const Color(0xFF6B4A2E), cacheKey: 'a');
    final a = await _render(d);
    resetPaintKitCache();
    final b = await _render(d);
    expect(a, b);
  });

  test('helpers draw something', () async {
    final blank = await _render((c) {});
    final draws = <String, void Function(Canvas)>{
      'shaded': (c) => shadedRect(c, _rect, const Color(0xFF886644), radius: 6),
      'contact': (c) => contactShadow(c, const Rect.fromLTWH(20, 20, 60, 60)),
      'wood': (c) => woodFloor(c, _rect, const Color(0xFF6B4A2E), cacheKey: 'x'),
      for (final p in WallPattern.values)
        'wall$p': (c) => wallpaper(c, _rect, const Color(0xFF3A3050), p, cacheKey: 'w$p'),
      'window': (c) => windowLight(c, Path()..addRect(const Rect.fromLTWH(10, 0, 50, 100)), const Color(0xFFFFEEAA)),
      'lamp': (c) => lampGlow(c, const Offset(50, 50), 40, const Color(0xFFFFCC66)),
      'vignette': (c) => vignette(c, _rect),
      'grain': (c) => grain(c, _rect, opacity: 0.5),
    };
    for (final e in draws.entries) {
      expect(await _render(e.value), isNot(blank), reason: e.key);
    }
  });
}
