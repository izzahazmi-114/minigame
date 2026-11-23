import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:minigame/stories/ui/scare_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

const ScareSpec face = ScareSpec(id: 's', kind: ScareKind.face, quietText: 'A face at the window, then nothing.');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final kind in ScareKind.values) {
    testWidgets('loud ${kind.name} scare finishes on its own', (tester) async {
      var done = 0;
      await tester.pumpWidget(MaterialApp(
        home: ScareOverlay(spec: ScareSpec(id: 's', kind: kind, quietText: 'q'), loud: true, onDone: () => done++),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      expect(done, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(done, 1);
    });
  }

  testWidgets('quiet version shows quietText and waits for tap', (tester) async {
    var done = 0;
    await tester.pumpWidget(MaterialApp(home: ScareOverlay(spec: face, loud: false, onDone: () => done++)));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('A face at the window, then nothing.'), findsOneWidget);
    expect(done, 0);
    await tester.tap(find.byType(ScareOverlay));
    await tester.pump(const Duration(milliseconds: 300));
    expect(done, 1);
  });

  testWidgets('scare from a hotspot plays once', (tester) async {
    final runner = StoryRunner(testCase(), CaseProgress());
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
    await tester.pump(const Duration(seconds: 3));
    runner.advance();
    await tester.pump(const Duration(seconds: 1));
    final state = tester.state<CaseScreenState>(find.byType(CaseScreen));
    final mirror = testCase().room('hall').hotspots.firstWhere((h) => h.id == 'mirror');
    state.handleInspect(mirror);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ScareOverlay), findsOneWidget);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(ScareOverlay), findsNothing);
    state.handleInspect(mirror);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ScareOverlay), findsNothing);
  });

  testWidgets('a scare step plays, then the story moves on', (tester) async {
    final runner = StoryRunner(testCase(), CaseProgress()..chapter = 1..step = 1);
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: runner)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ScareOverlay), findsOneWidget);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(runner.step, isA<AccuseStep>());
    expect(runner.progress.scaresSeen, contains('s_end'));
  });
}
