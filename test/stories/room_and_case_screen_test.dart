import 'dart:ui';

import 'package:flame_test/flame_test.dart';
import 'package:flutter/material.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_case.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/scene/room_game.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

final Room hall = testCase().room('hall');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final inspected = <String>[];
  final exits = <String>[];

  testWithGame<RoomGame>(
    'tap far from torch moves torch, near inspects',
    () => RoomGame(hall, onInspect: (h) => inspected.add(h.id), onExit: (x) => exits.add(x.toRoom)),
    (game) async {
      inspected.clear();
      final mat = hall.hotspots.firstWhere((h) => h.id == 'mat').area.center;
      game.torch = const Offset(0, -300);
      game.tapAt(mat);
      expect(inspected, isEmpty);
      expect(game.torch, mat);
      game.tapAt(mat);
      expect(inspected, ['mat']);
    },
  );

  testWithGame<RoomGame>(
    'exit is reported when tapped under the torch',
    () => RoomGame(hall, onInspect: (_) {}, onExit: (x) => exits.add(x.toRoom)),
    (game) async {
      exits.clear();
      final door = hall.exits.single.area.center;
      game.torch = door;
      game.tapAt(door);
      expect(exits, ['kitchen']);
    },
  );

  testWithGame<RoomGame>('dragging moves the torch and stays on screen', () => RoomGame(hall, onInspect: (_) {}, onExit: (_) {}), (game) async {
    game.torch = Offset.zero;
    game.moveTorch(const Offset(5000, 0));
    expect(game.torch.dx, lessThanOrEqualTo(210));
  });

  testWithGame<RoomGame>('room draws', () => RoomGame(hall, onInspect: (_) {}, onExit: (_) {}, inspected: {'mat'}), (game) async {
    game.update(0.5);
    final rec = PictureRecorder();
    game.render(Canvas(rec));
    rec.endRecording();
  });

  testWidgets('case screen walks the fixture', (tester) async {
    final runner = StoryRunner(testCase(), CaseProgress());
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Rain hammers the roof.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogue')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Someone took the knife.'), findsOneWidget);
    expect(find.text('Mei'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogue')));
    await tester.pump(const Duration(seconds: 3));
    expect(runner.step, isA<ExploreStep>());
    expect(find.text('Search the house'), findsOneWidget);

    final state = tester.state<CaseScreenState>(find.byType(CaseScreen));
    state.handleInspect(hall.hotspots.firstWhere((h) => h.id == 'mat'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Brass key'), findsOneWidget);

    await tester.tap(find.byKey(const Key('notebook')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Found under the mat.'), findsOneWidget);
  });

  testWidgets('an exit to a room that is not open yet says so', (tester) async {
    final fr = buildFrangipaniCase();
    final runner = StoryRunner(fr, CaseProgress()..step = 1);
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
    await tester.pump(const Duration(seconds: 3));
    final state = tester.state<CaseScreenState>(find.byType(CaseScreen));
    state.handleExit(fr.room('foyer').exits.firstWhere((x) => x.toRoom == 'study'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(runner.currentRoom, 'foyer');
    expect(find.textContaining('not now'), findsOneWidget);
  });
}
