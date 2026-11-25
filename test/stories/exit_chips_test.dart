import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_case.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';
import 'real_fonts.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> pumpExplore(WidgetTester t, StoryCase c) async {
  final r = StoryRunner(
    c,
    CaseProgress()
      ..chapter = 0
      ..step = c.chapters[0].steps.indexWhere((s) => s is ExploreStep),
  );
  await t.pumpWidget(
    MaterialApp(home: CaseScreen(key: UniqueKey(), runner: r)),
  );
  await settle(t);
}

void main() {
  setUpAll(loadRealFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('foyer chips sit in a bottom bar', (tester) async {
    final c = buildFrangipaniCase();
    final keys = [for (final x in c.room('foyer').exits) x.toRoom];
    for (final size in phoneSizes) {
      await setPhone(tester, size);
      await pumpExplore(tester, c);
      final top = tester.getRect(find.byKey(const Key('top_bar')));
      final rects = [
        for (final k in keys) tester.getRect(find.byKey(Key('exit_$k'))),
      ];
      for (var i = 0; i < rects.length; i++) {
        final r = rects[i];
        expect(r.height, greaterThanOrEqualTo(44), reason: '$size');
        expect(r.top, greaterThanOrEqualTo(0.6 * size.height), reason: '$size');
        expect(r.bottom, lessThanOrEqualTo(size.height - 34), reason: '$size');
        expect(r.overlaps(top), isFalse, reason: '$size');
        for (var j = i + 1; j < rects.length; j++) {
          expect(r.overlaps(rects[j]), isFalse, reason: '$size $i vs $j');
        }
      }
    }
  });

  testWidgets('bar sits above the inspect card', (tester) async {
    final c = buildFrangipaniCase();
    for (final size in phoneSizes) {
      await setPhone(tester, size);
      await pumpExplore(tester, c);
      final st = tester.state<CaseScreenState>(find.byType(CaseScreen));
      st.handleInspect(c.room('foyer').hotspots.first);
      await settle(tester);
      final card = tester.getRect(find.byKey(const Key('inspect_card')));
      for (final x in c.room('foyer').exits) {
        final r = tester.getRect(find.byKey(Key('exit_${x.toRoom}')));
        expect(r.bottom, lessThanOrEqualTo(card.top), reason: '$size');
      }
    }
  });

  testWidgets('large text scale keeps chips disjoint with the card', (tester) async {
    final c = buildFrangipaniCase();
    await setPhone(tester, const Size(360, 640));
    final r = StoryRunner(
      c,
      CaseProgress()
        ..chapter = 0
        ..step = c.chapters[0].steps.indexWhere((s) => s is ExploreStep),
    );
    await tester.pumpWidget(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: MaterialApp(home: CaseScreen(key: UniqueKey(), runner: r)),
        ),
      ),
    );
    await settle(tester);
    final st = tester.state<CaseScreenState>(find.byType(CaseScreen));
    st.handleInspect(c.room('foyer').hotspots.first);
    await settle(tester);
    expect(tester.takeException(), isNull);
    final rects = [for (final x in c.room('foyer').exits) tester.getRect(find.byKey(Key('exit_${x.toRoom}')))];
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse, reason: '$i vs $j');
      }
    }
  });

  testWidgets('many exits scroll instead of overlapping', (tester) async {
    await setPhone(tester, const Size(360, 640));
    final base = testCase();
    final c = base.copyWith(
      rooms: [
        for (final r in base.rooms)
          if (r.id == 'hall')
            Room(
              id: r.id,
              name: r.name,
              art: r.art,
              hotspots: r.hotspots,
              exits: [
                for (var i = 0; i < 12; i++)
                  RoomExit(
                    toRoom: 'r$i',
                    area: const Rect.fromLTWH(0, 0, 10, 10),
                    label: 'Room number $i',
                  ),
              ],
            )
          else
            r,
      ],
    );
    await pumpExplore(tester, c);
    final rects = [
      for (var i = 0; i < 12; i++) tester.getRect(find.byKey(Key('exit_r$i'))),
    ];
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse, reason: '$i vs $j');
      }
    }
    expect(
      find.byWidgetPredicate(
        (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
      findsOneWidget,
    );
  });
}
