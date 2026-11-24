import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';
import 'package:minigame/stories/scene/room_game.dart';
import 'package:minigame/stories/story_registry.dart';

/// Draws [game]. With STORY_DUMP set to a folder, also saves a PNG there so
/// the scenes can be looked at.
Future<void> snap(FlameGame game, String name, WidgetTester tester) async {
  game.update(0.6);
  final size = game.size;
  final rec = ui.PictureRecorder();
  game.render(ui.Canvas(rec));
  final picture = rec.endRecording();
  final dir = Platform.environment['STORY_DUMP'];
  if (dir == null) return;
  await tester.runAsync(() async {
    final image = await picture.toImage(size.x.toInt(), size.y.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  for (final build in allCases) {
    final c = build();
    final runner = StoryRunner(c, CaseProgress()..evidence.addAll(c.evidence.map((e) => e.id)));
    for (final room in c.rooms) {
      final torch = room.hotspots.isEmpty ? ui.Offset.zero : room.hotspots.first.area.center;
      GameTester<RoomGame>(() => RoomGame(room, onInspect: (_) {}, onExit: (_) {})..torch = torch, gameSize: Vector2(420, 760))
          .testGameWidget('${c.id}: room ${room.id} draws', verify: (game, tester) async => snap(game, '${c.id}_room_${room.id}', tester));
      final lit = Room(id: room.id, name: room.name, art: room.art, hotspots: room.hotspots, exits: room.exits, darkness: 0);
      GameTester<RoomGame>(() => RoomGame(lit, onInspect: (_) {}, onExit: (_) {}), gameSize: Vector2(420, 760))
          .testGameWidget('${c.id}: room ${room.id} draws lit', verify: (game, tester) async => snap(game, '${c.id}_lit_${room.id}', tester));
    }
    for (final spec in c.puzzles.values) {
      GameTester<StoryPuzzleGame>(() => buildPuzzle(spec, runner), gameSize: Vector2(420, 600))
          .testGameWidget('${c.id}: puzzle ${spec.id} draws', verify: (game, tester) async => snap(game, '${c.id}_puzzle_${spec.id}', tester));
    }
  }
}
