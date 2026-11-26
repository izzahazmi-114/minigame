import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/dead_air/dead_air_rooms.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_rooms.dart';
import 'package:minigame/stories/cases/night_train/night_train_rooms.dart';
import 'package:minigame/stories/cases/unit_901/unit_901_rooms.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/puzzles/sound_search/sound_search_game.dart';
import 'package:minigame/stories/puzzles/sound_search/sound_search_logic.dart';
import 'package:minigame/stories/scene/room_art.dart';
import 'package:minigame/stories/scene/room_game.dart';
import 'package:minigame/stories/story_registry.dart';

const _w = 390, _h = 844;

/// Renders [paint] over a [_w] x [_h] canvas centred on the world origin and
/// returns the raw RGBA pixels.
Future<Uint8List> _render(WidgetTester tester, void Function(ui.Canvas canvas, ui.Rect view) paint) async {
  final view = ui.Rect.fromCenter(center: ui.Offset.zero, width: _w.toDouble(), height: _h.toDouble());
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.translate(_w / 2, _h / 2);
  paint(canvas, view);
  final picture = rec.endRecording();
  late Uint8List out;
  await tester.runAsync(() async {
    final image = await picture.toImage(_w, _h);
    out = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
  });
  return out;
}

int _px(Uint8List data, int wx, int wy, int channel) => data[((wy + _h ~/ 2) * _w + (wx + _w ~/ 2)) * 4 + channel];

double _meanLuma(Uint8List data, ui.Rect world) {
  var sum = 0.0, n = 0;
  for (var y = world.top.round(); y < world.bottom.round(); y++) {
    for (var x = world.left.round(); x < world.right.round(); x++) {
      sum += 0.2126 * _px(data, x, y, 0) + 0.7152 * _px(data, x, y, 1) + 0.0722 * _px(data, x, y, 2);
      n++;
    }
  }
  return sum / n;
}

const _torchRoom = Room(
  id: 't',
  name: 't',
  art: 'none',
  hotspots: [
    Hotspot(id: 'near', area: ui.Rect.fromLTWH(130, 20, 40, 40), text: 'n'),
    Hotspot(id: 'far', area: ui.Rect.fromLTWH(180, 20, 40, 40), text: 'f'),
  ],
);

void main() {
  allCases; // make sure the case art is registered
  test('glint reach boundary', () {
    expect(glintVisible(const ui.Offset(169, 0), ui.Offset.zero, 130, 1.3), isTrue);
    expect(glintVisible(const ui.Offset(169.5, 0), ui.Offset.zero, 130, 1.3), isFalse);
    expect(glintVisible(const ui.Offset(131, 0), ui.Offset.zero, 130, 1.0), isFalse);
  });

  test('torch room: a visible glint is inspected beyond reach, a hidden one is not', () {
    final seen = <String>[];
    final game = RoomGame(_torchRoom, onInspect: (h) => seen.add(h.id), onExit: (_) {})..torch = const ui.Offset(0, 40);
    game.tapAt(_torchRoom.hotspots[0].area.center); // 150 away
    expect(seen, ['near']);
    expect(game.torch, const ui.Offset(0, 40));
    final far = _torchRoom.hotspots[1].area.center; // 200 away
    game.tapAt(far);
    expect(seen, ['near']);
    expect(game.torch, far);
  });

  test('lens room keeps the plain reach', () {
    final seen = <String>[];
    final lens = ui.Rect.fromLTWH(130, 20, 40, 40);
    final room = Room(id: 'l', name: 'l', art: 'none', searchTool: SearchTool.lens, hotspots: [Hotspot(id: 'cup', area: lens, text: 'c')]);
    final game = RoomGame(room, onInspect: (h) => seen.add(h.id), onExit: (_) {})..torch = const ui.Offset(0, 40);
    game.tapAt(lens.center);
    expect(seen, isEmpty);
    expect(game.torch, lens.center);
  });

  test('darkness defaults', () {
    expect(const Room(id: 'x', name: 'x', art: 'x').darkness, 0.82);
    expect(fuseRoom.darkness, 0.9);
    expect(garden.darkness, 0.9);
    expect(guestWing.darkness, 0.9);
    expect(RoomGame.beamRadius, 130);
  });

  testWidgets('glow draws after darkness', (tester) async {
    registerRoomGlow('glow_test', (canvas, view, time) => canvas.drawRect(const ui.Rect.fromLTWH(-5, -5, 10, 10), ui.Paint()..color = const ui.Color(0xFFFFFFFF)));
    const room = Room(id: 'g', name: 'g', art: 'glow_test', darkness: 0.9);
    final data = await _render(tester, (c, v) => paintRoomScene(c, room, v, torch: const ui.Offset(150, 300), time: 0, inspected: {}));
    for (var ch = 0; ch < 3; ch++) {
      expect(_px(data, 0, 0, ch), greaterThanOrEqualTo(250));
    }
  });

  test('sound search keeps old difficulty', () {
    final game = SoundSearchGame(const SoundSearchConfig(target: ui.Offset(95, -255), roomArt: 'garden'));
    expect(game.sceneRoom.darkness, 0.9);
    expect(SoundSearchGame.glintReach, 1.0);
  });

  testWidgets('ambient keeps the room visible', (tester) async {
    const torch = ui.Offset(-190, -360);
    final region = const ui.Rect.fromLTWH(-60, -40, 120, 160);
    final now = await _render(tester, (c, v) => paintRoomScene(c, foyer, v, torch: torch, time: 0, inspected: {}));
    // Today's look: the art under flat black at 0.9 with a 110 beam (far from the region).
    final before = await _render(tester, (c, v) {
      roomArt(foyer.art)(c, v, 0);
      c.saveLayer(v, ui.Paint());
      c.drawRect(v, ui.Paint()..color = const ui.Color.fromRGBO(0, 0, 0, 0.9));
      c.drawCircle(torch, 110 * 1.25, ui.Paint()..blendMode = ui.BlendMode.dstOut..color = const ui.Color(0xFF000000));
      c.restore();
    });
    expect(_meanLuma(now, region), greaterThan(_meanLuma(before, region)));
  });

  testWidgets('case 1 torch rooms show furniture outside the beam', (tester) async {
    for (final build in allCases) {
      build(); // building a case registers its art
    }
    const torch = ui.Offset(-190, -360);
    const view = ui.Rect.fromLTWH(-_w / 2, -_h / 2, _w * 1.0, _h * 1.0);
    for (final room in frangipaniRooms.where((r) => r.searchTool == SearchTool.torch)) {
      // time 2: between lightning flashes, so only the ambient light counts.
      final data = await _render(tester, (c, v) => paintRoomScene(c, room, v, torch: torch, time: 2, inspected: {}, showExits: false));
      final luma = _meanLuma(data, view);
      expect(luma, greaterThanOrEqualTo(_minFrameLuma), reason: room.id);
    }
  });

  testWidgets('case 3 torch rooms show the carriage outside the beam', (tester) async {
    for (final build in allCases) {
      build();
    }
    const torch = ui.Offset(-190, -360);
    const view = ui.Rect.fromLTWH(-_w / 2, -_h / 2, _w * 1.0, _h * 1.0);
    for (final room in nightTrainRooms.where((r) => r.searchTool == SearchTool.torch)) {
      // time 2: between passing lights, so only the steady glow counts.
      final data = await _render(tester, (c, v) => paintRoomScene(c, room, v, torch: torch, time: 2, inspected: {}, showExits: false));
      final luma = _meanLuma(data, view);
      expect(luma, greaterThanOrEqualTo(_minFrameLumaCase3), reason: room.id);
    }
  });

  testWidgets('case 4 torch rooms show the condo outside the beam', (tester) async {
    for (final build in allCases) {
      build();
    }
    const torch = ui.Offset(-190, -360);
    const view = ui.Rect.fromLTWH(-_w / 2, -_h / 2, _w * 1.0, _h * 1.0);
    final rooms = unit901Rooms.where((r) => r.searchTool == SearchTool.torch).toList();
    expect(rooms.map((r) => r.id).toSet(), {'unit_902', 'basement_b2', 'bin_room', 'zafran_car'});
    for (final room in rooms) {
      final data = await _render(tester, (c, v) => paintRoomScene(c, room, v, torch: torch, time: 2, inspected: {}, showExits: false));
      final luma = _meanLuma(data, view);
      expect(luma, greaterThanOrEqualTo(_minFrameLumaCase4), reason: room.id);
    }
  });

  testWidgets('case 5 torch rooms show the station outside the beam', (tester) async {
    for (final build in allCases) {
      build();
    }
    const torch = ui.Offset(-190, -360);
    const view = ui.Rect.fromLTWH(-_w / 2, -_h / 2, _w * 1.0, _h * 1.0);
    final rooms = deadAirRooms.where((r) => r.searchTool == SearchTool.torch).toList();
    expect(rooms.map((r) => r.id).toSet(), {'roof', 'transmitter_hut'});
    for (final room in rooms) {
      final data = await _render(tester, (c, v) => paintRoomScene(c, room, v, torch: torch, time: 2, inspected: {}, showExits: false));
      final luma = _meanLuma(data, view);
      expect(luma, greaterThanOrEqualTo(_minFrameLumaCase5), reason: room.id);
    }
  });
}

/// The least whole-frame mean luminance (0-255) a Case 1 torch room may
/// have with the torch in the far top-left corner: 80% of the lowest value
/// measured on the redrawn art (time 2 s, 390x844 view):
///   foyer 21.12, dining 23.42, kitchen 25.38, fuse_room 14.33,
///   bedroom 24.25, bedroom_scene 24.25, study 19.09, drawing_room 19.96,
///   garden 13.45, guest_wing 16.88.
/// Lowest: garden 13.45, so T = 0.8 x 13.45 = 10.76.
/// (The old flat art, under the same darkness, measured garden 9.93.)
const double _minFrameLuma = 10.76;

/// The least whole-frame mean luminance (0-255) a Case 3 torch room may
/// have with the torch in the far top-left corner: 80% of the lowest value
/// measured on the finished art (time 2 s, 390x844 view):
///   a_corridor 27.11, cabin_3 30.00, cabin_6 25.96, cabin_6_scene 25.96,
///   cabin_7 18.23, cabin_7_scene 18.23, carriage_b 23.22,
///   staff_compartment 28.06, luggage_van 21.45.
/// Lowest: cabin_7 18.23, so T3 = 0.8 x 18.23 = 14.58.
const double _minFrameLumaCase3 = 14.58;

/// The least whole-frame mean luminance (0-255) a Case 4 torch room may
/// have with the torch in the far top-left corner: 80% of the lowest value
/// measured on the finished art (time 2 s, 390x844 view):
///   unit_902 40.20, basement_b2 35.56, bin_room 29.92, zafran_car 25.82.
/// Lowest: zafran_car 25.82, so T4 = 0.8 x 25.82 = 20.66.
const double _minFrameLumaCase4 = 20.66;

/// The least whole-frame mean luminance (0-255) a Case 5 torch room may
/// have with the torch in the far top-left corner: 80% of the lowest value
/// measured on the finished art (time 2 s, 390x844 view):
///   roof 24.28, transmitter_hut 26.56.
/// Lowest: roof 24.28, so T5 = 0.8 x 24.28 = 19.42.
const double _minFrameLumaCase5 = 19.42;
