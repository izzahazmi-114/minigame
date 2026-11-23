import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/code_lock/code_lock_logic.dart';
import 'package:minigame/stories/puzzles/puzzle_screen.dart';
import 'package:minigame/stories/scene/room_game.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:minigame/stories/ui/scare_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('leaving a story puzzle unsolved offers a way back to it', (tester) async {
    final c = testCase();
    final story = c.copyWith(puzzles: {
      ...c.puzzles,
      'p_final': const PuzzleSpec(
        id: 'p_final',
        title: 'The last lock',
        intro: 'Open it.',
        type: PuzzleType.codeLock,
        config: CodeLockConfig(length: 3, symbols: 10, answer: [1, 2, 3], feedback: false, clue: ''),
        hints: ['One.', 'Two.', 'Three.'],
        rewards: ['l_ali'],
      ),
    });
    final runner = StoryRunner(story, CaseProgress()..chapter = 1);
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
    await settle(tester);
    expect(find.byType(PuzzleScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('exit')));
    await settle(tester);
    expect(find.byType(PuzzleScreen), findsNothing);
    await tester.tap(find.byKey(const Key('open_puzzle')));
    await settle(tester);
    expect(find.byType(PuzzleScreen), findsOneWidget);
  });

  testWidgets('walking to another room shows that room', (tester) async {
    final runner = StoryRunner(testCase(), CaseProgress()..step = 1);
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
    await settle(tester);
    RoomGame shown() => tester.widget<GameWidget<RoomGame>>(find.byType(GameWidget<RoomGame>)).game!;
    expect(shown().room.id, 'hall');
    final state = tester.state<CaseScreenState>(find.byType(CaseScreen));
    state.handleExit(testCase().room('hall').exits.single);
    await settle(tester);
    expect(runner.currentRoom, 'kitchen');
    expect(find.byType(GameWidget<RoomGame>), findsOneWidget);
    expect(shown().room.id, 'kitchen');
    expect(tester.widget<GameWidget<RoomGame>>(find.byType(GameWidget<RoomGame>)).key, ValueKey('kitchen/true'));
  });

  testWidgets('resuming at a scare already seen does not play it again', (tester) async {
    final p = CaseProgress()
      ..chapter = 1
      ..step = 1
      ..scaresSeen.add('s_end');
    final runner = StoryRunner(testCase(), p);
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ScareOverlay), findsNothing);
    await settle(tester);
    expect(runner.step, isA<AccuseStep>());
  });
}
