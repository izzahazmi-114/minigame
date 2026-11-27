import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/art/foods.dart';
import 'package:minigame/cooking/art/portraits.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/cook_progress.dart';
import 'package:minigame/cooking/engine/cook_runner.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/ui/chapter_screen.dart';
import 'package:minigame/cooking/ui/cook_dialogue.dart';
import 'package:minigame/cooking/ui/cook_step_screen.dart';
import 'package:minigame/cooking/ui/memory_card.dart';
import 'package:minigame/cooking/ui/plate_up.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../stories/real_fonts.dart';
import 'fixture.dart';

/// Scores 3 the moment it loads.
class InstantMove extends CookMove {
  InstantMove(super.spec, {super.guided});

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    finish(Graded(3));
  }
}

Future<void> settle(WidgetTester t, [int frames = 10]) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<CookRunner> openChapter(WidgetTester t, SaveSpy spy, {MoveBuilder? build}) async {
  final runner = CookRunner(fixtureStory(), CookProgress(), save: spy.call);
  final nav = GlobalKey<NavigatorState>();
  await t.pumpWidget(MaterialApp(navigatorKey: nav, home: const Scaffold(body: Text('book'))));
  nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => ChapterScreen(runner: runner, chapterIndex: 0, buildGame: build ?? InstantMove.new)));
  await settle(t, 3);
  return runner;
}

void main() {
  setUpAll(loadRealFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('dialogue, cook, plate-up run in order', (t) async {
    final spy = SaveSpy();
    final runner = await openChapter(t, spy);
    expect(find.text('Come, cu.'), findsOneWidget);
    await t.tap(find.byKey(const Key('cook_dialogue')));
    await settle(t, 2);
    for (final step in ['Pour to the line.', 'Scoop the Milo.']) {
      expect(find.text(step), findsOneWidget);
      await t.tap(find.byKey(const Key('cook_go')));
      await settle(t);
    }
    expect(find.text('Sedap!'), findsOneWidget);
    expect(find.text('★★★'), findsOneWidget);
    await t.tap(find.byKey(const Key('plate_done')));
    await settle(t, 3);
    expect(find.text('book'), findsOneWidget);
    expect(runner.progress.of('A').bestStars, 3);
  });

  testWidgets('leaving mid-step saves nothing for that step', (t) async {
    final spy = SaveSpy();
    final runner = await openChapter(t, spy, build: buildMove);
    await t.tap(find.byKey(const Key('cook_dialogue')));
    await settle(t, 2);
    await t.tap(find.byKey(const Key('cook_go')));
    await settle(t, 2);
    await t.tap(find.byKey(const Key('cook_exit')));
    await settle(t, 2);
    expect(spy.count, 0);
    expect(runner.progress.of('A').grades, isEmpty);
    expect((runner.beat as CookBeat).id, 'a1');
    // Back on the chapter, ready to try that step again.
    expect(find.byKey(const Key('cook_go')), findsOneWidget);
  });

  testWidgets('memory cards step through their lines', (t) async {
    var done = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemoryCard(
            paint: (c, s, id) {},
            beat: const MemoryBeat('Atuk\'s Milo', [Line(Speaker.nenek, 'Every evening…'), Line(Speaker.nenek, 'He said it was for him.')], 'x'),
            onDone: () => done = true,
          ),
        ),
      ),
    );
    expect(find.text('Every evening…'), findsOneWidget);
    await t.tap(find.byKey(const Key('memory_card')));
    await t.pump();
    expect(find.text('He said it was for him.'), findsOneWidget);
    await t.tap(find.byKey(const Key('memory_card')));
    await t.pump();
    expect(done, isTrue);
  });

  for (final size in phoneSizes) {
    testWidgets('dialogue and plate-up fit without overflow at $size', (t) async {
      await setPhone(t, size);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: CookDialogueBox(
                    lines: const [Line(Speaker.nenek, 'A long line from Nenek about the time Atuk ordered roti canai every single day for a whole month, just so he could talk to her at the stall.')],
                    index: 0,
                    onNext: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
      final box = t.getRect(find.byKey(const Key('cook_dialogue')));
      expect(box.bottom, lessThanOrEqualTo(size.height));
      expect(box.left, greaterThanOrEqualTo(0));
      await t.pumpWidget(MaterialApp(home: PlateUpView(dish: FoodId.nasiLemak, stars: 2, note: 'Wrap it tight, like a hug. — Nenek', onDone: () {})));
      expect(t.takeException(), isNull);
      expect(t.getRect(find.byKey(const Key('plate_done'))).bottom, lessThanOrEqualTo(size.height));
    });
  }

  test('every food and portrait draws', () {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    for (final f in FoodId.values) {
      drawFood(c, f, const Rect.fromLTWH(0, 0, 120, 120), cooked: 0.5);
    }
    for (final s in Speaker.values) {
      drawCookPortrait(c, const Rect.fromLTWH(0, 0, 64, 64), s);
    }
    rec.endRecording();
  });
}
