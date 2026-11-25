import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_case.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'real_fonts.dart';

void main() {
  setUpAll(loadRealFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (name, size) in [('phone', const Size(390, 844)), ('tablet', const Size(820, 1180)), ('small phone', const Size(360, 640))]) {
    testWidgets('the story box sits at the bottom of a $name, clear of the system bars', (tester) async {
      const ratio = 2.0;
      tester.view.physicalSize = size * ratio;
      tester.view.devicePixelRatio = ratio;
      tester.view.padding = const FakeViewPadding(top: 47 * ratio, bottom: 34 * ratio);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: StoryRunner(buildFrangipaniCase(), CaseProgress()))));
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final panel = tester.getRect(find.byKey(const Key('dialogue_panel')));
      final text = tester.getRect(find.textContaining('Bukit Damar'));
      expect(panel.top, greaterThan(size.height / 2), reason: 'panel $panel');
      expect(panel.bottom, lessThanOrEqualTo(size.height - 34), reason: 'panel $panel');
      expect(text.top, greaterThanOrEqualTo(panel.top));
      expect(text.bottom, lessThanOrEqualTo(panel.bottom));
    });
  }
}
