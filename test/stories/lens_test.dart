import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_case.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/scene/room_game.dart';

const Room lensRoom = Room(
  id: 'office',
  name: 'Office',
  art: 'none',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [Hotspot(id: 'cup', area: Rect.fromLTWH(-20, 100, 40, 40), text: 'A cup.')],
);

void main() {
  final seen = <String>[];

  testWithGame<RoomGame>('lens room taps inspect under the lens and move it elsewhere', () => RoomGame(lensRoom, onInspect: (h) => seen.add(h.id), onExit: (_) {}), (game) async {
    seen.clear();
    final cup = lensRoom.hotspots.single.area.center;
    game.torch = const Offset(0, -300);
    game.tapAt(cup);
    expect(seen, isEmpty);
    expect(game.torch, cup);
    game.tapAt(cup);
    expect(seen, ['cup']);
    expect(RoomGame.lensRadius, 70);
  });

  test('torch rooms are unchanged', () {
    for (final r in buildFrangipaniCase().rooms) {
      expect(r.searchTool, SearchTool.torch, reason: r.id);
    }
  });

  GameTester<RoomGame>(() => RoomGame(lensRoom, onInspect: (_) {}, onExit: (_) {}), gameSize: Vector2(420, 760)).testGameWidget('lens room draws', verify: (game, _) async {
    game.update(0.3);
    final rec = PictureRecorder();
    game.render(Canvas(rec));
    rec.endRecording();
  });
}
