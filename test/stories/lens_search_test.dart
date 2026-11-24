import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/penthouse/penthouse_case.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/puzzles/room_search/room_search_game.dart';
import 'package:minigame/stories/scene/room_game.dart';

final Room scene = buildPenthouseCase().room('balcony_scene');

/// Where a point in the room appears inside the lens, when the lens is
/// centred at [lens]: the lens draws everything bigger around its centre.
Offset seenInLens(Offset real, Offset lens) => lens + (real - lens) * RoomGame.lensZoom;

void main() {
  for (final target in ['lipstick_glass', 'cufflink', 'rail_scuffs', 'broken_phone', 'lock_panel', 'rail_print']) {
    testWithGame<RoomSearchGame>('tapping the $target where it appears in the lens finds it', () => RoomSearchGame(scene, {target}), (game) async {
      final real = scene.hotspots.firstWhere((h) => h.id == target).area.center;
      // The lens sits a little off the clue, the way a player holds it.
      final lens = real + const Offset(30, -22);
      game.torch = lens;
      final seen = seenInLens(real, lens);
      // The clue's image is inside the glass (so the player can see it)…
      expect((seen - lens).distance, lessThan(RoomGame.lensRadius));
      game.tapAt(seen);
      expect(game.found, {target});
    });
  }

  testWithGame<RoomGame>('lens rooms: tapping what you see in the lens inspects it', () => RoomGame(scene, onInspect: (_) {}, onExit: (_) {}), (game) async {
    final seen = <String>[];
    final g = RoomGame(scene, onInspect: (h) => seen.add(h.id), onExit: (_) {});
    final real = scene.hotspots.firstWhere((h) => h.id == 'cufflink').area.center;
    final lens = real + const Offset(30, -22);
    g.torch = lens;
    g.tapAt(seenInLens(real, lens));
    expect(seen, ['cufflink']);
  });

  GameTester<RoomSearchGame>(() => RoomSearchGame(scene, scene.hotspots.map((h) => h.id).toSet()), gameSize: Vector2(420, 760)).testGameWidget(
    'the message box never covers where the lens is',
    verify: (game, _) async {
      final view = game.camera.visibleWorldRect;
      for (final y in [-200.0, 0.0, 150.0, 260.0]) {
        game.torch = Offset(0, y);
        final box = game.messageRect(view);
        expect(box.overlaps(Rect.fromCircle(center: game.torch, radius: RoomGame.lensRadius)), isFalse, reason: 'lens at y=$y, box $box');
      }
    },
  );
}
