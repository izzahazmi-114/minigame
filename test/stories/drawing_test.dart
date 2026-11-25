import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';
import 'package:minigame/stories/scene/paint_kit.dart';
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

/// Paints [paint] over the 420 x 760 room world (centred on the origin) and
/// returns the RGBA pixels, one pixel per world unit.
Future<Uint8List> _pixels(WidgetTester tester, void Function(ui.Canvas canvas, ui.Rect view) paint) async {
  const w = 420, h = 760;
  final view = ui.Rect.fromCenter(center: ui.Offset.zero, width: w.toDouble(), height: h.toDouble());
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)..translate(w / 2, h / 2);
  paint(canvas, view);
  final picture = rec.endRecording();
  late Uint8List out;
  await tester.runAsync(() async {
    final image = await picture.toImage(w, h);
    out = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
  });
  return out;
}

/// The variance of the luminance inside [world] (a rect in world units).
double _variance(Uint8List data, ui.Rect world) {
  const w = 420, h = 760;
  final r = world.intersect(const ui.Rect.fromLTWH(-210, -380, 420, 760));
  var sum = 0.0, sq = 0.0, n = 0;
  for (var y = r.top.round(); y < r.bottom.round(); y++) {
    for (var x = r.left.round(); x < r.right.round(); x++) {
      final i = ((y + h ~/ 2) * w + (x + w ~/ 2)) * 4;
      final l = 0.2126 * data[i] + 0.7152 * data[i + 1] + 0.0722 * data[i + 2];
      sum += l;
      sq += l * l;
      n++;
    }
  }
  final mean = sum / n;
  return sq / n - mean * mean;
}

void main() {
  setUp(resetPaintKitCache);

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
      GameTester<RoomGame>(() => RoomGame(room, onInspect: (_) {}, onExit: (_) {})..torch = torch, gameSize: Vector2(420, 760))
          .testGameWidget('${c.id}: room ${room.id} builds textures once', verify: (game, tester) async {
        resetPaintKitCache();
        for (var i = 0; i < 120; i++) {
          game.update(1 / 60);
          final rec = ui.PictureRecorder();
          game.render(ui.Canvas(rec));
          rec.endRecording().dispose();
        }
        if (c.id == 'frangipani') expect(paintKitBuilds, isNotEmpty);
        expect(paintKitBuilds.values, everyElement(1), reason: '$paintKitBuilds');
      });
      testWidgets('${c.id}: room ${room.id} has art under every hotspot', (tester) async {
        // Lit, with the torch far away so neither the beam nor a glint counts.
        const far = ui.Offset(5000, 5000);
        final art = await _pixels(tester, (canvas, v) => paintRoomScene(canvas, lit, v, torch: far, time: 2, inspected: {}, showExits: false));
        // A flat fill under the same finishing coats (vignette and grain).
        final flat = await _pixels(tester, (canvas, v) {
          canvas.drawRect(v, ui.Paint()..color = const ui.Color(0xFF4A3A30));
          vignette(canvas, v, strength: 0.5);
          grain(canvas, v, opacity: 0.05);
        });
        for (final h in room.hotspots) {
          expect(_variance(art, h.area), greaterThan(_variance(flat, h.area)), reason: '${room.id}/${h.id}');
        }
      });
    }
    for (final spec in c.puzzles.values) {
      GameTester<StoryPuzzleGame>(() => buildPuzzle(spec, runner), gameSize: Vector2(420, 600))
          .testGameWidget('${c.id}: puzzle ${spec.id} draws', verify: (game, tester) async => snap(game, '${c.id}_puzzle_${spec.id}', tester));
    }
  }
}
