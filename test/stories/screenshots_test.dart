// Renders phone-sized screenshots of the story screens with real fonts into
// SHOTS_DIR (only when set); otherwise just checks each screen pumps cleanly.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/story_registry.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'real_fonts.dart';

void main() {
  final out = Platform.environment['SHOTS_DIR'];
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final build in allCases) {
    final c = build();
    for (var ci = 0; ci < c.chapters.length; ci++) {
      final ch = c.chapters[ci];
      for (var si = 0; si < ch.steps.length; si++) {
        final st = ch.steps[si];
        final rooms = st is ExploreStep
            ? st.rooms
            : (st is DialogueStep && si == 0 ? [null] : <String?>[]);
        for (final room in rooms) {
          final name = '${c.id}_c${ci + 1}_s${si}_${room ?? 'dialogue'}';
          testWidgets(name, (tester) async {
            await loadRealFonts();
            await setPhone(tester, phoneSizes[1]);
            final p = CaseProgress()
              ..chapter = ci
              ..step = si
              ..room = room;
            final key = GlobalKey();
            await tester.pumpWidget(
              RepaintBoundary(
                key: key,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  home: CaseScreen(runner: StoryRunner(c, p)),
                ),
              ),
            );
            for (var i = 0; i < 20; i++) {
              await tester.pump(const Duration(milliseconds: 200));
            }
            expect(tester.takeException(), isNull);
            if (out == null) return;
            final b =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final img = await b.toImage(pixelRatio: 1);
              final bytes = await img.toByteData(
                format: ui.ImageByteFormat.png,
              );
              File('$out/$name.png')
                  .writeAsBytesSync(bytes!.buffer.asUint8List());
            });
          });
        }
      }
    }
  }
}
