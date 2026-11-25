import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_case.dart';
import 'package:minigame/stories/cases/night_train/night_train_case.dart';
import 'package:minigame/stories/cases/penthouse/penthouse_case.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:minigame/stories/engine/phone_data.dart';
import 'package:minigame/stories/ui/accusation_screen.dart';
import 'package:minigame/stories/ui/case_intro.dart';
import 'package:minigame/stories/ui/exit_chips.dart';
import 'package:minigame/stories/ui/notebook_sheet.dart';
import 'package:minigame/stories/ui/phone/chat_screen.dart';
import 'package:minigame/stories/ui/phone/phone_screen.dart';
import 'package:minigame/stories/ui/phone/seized_phone_screen.dart';
import 'package:minigame/stories/ui/stories_home.dart';
import 'package:minigame/stories/story_registry.dart';

import 'fixtures.dart';
import 'real_fonts.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

int exploreIndex(StoryCase c, int chapter) =>
    c.chapters[chapter].steps.indexWhere((s) => s is ExploreStep);

Future<void> pumpAt(WidgetTester t, StoryCase c, int chapter) async {
  final r = StoryRunner(
    c,
    CaseProgress()
      ..chapter = chapter
      ..step = exploreIndex(c, chapter),
  );
  await t.pumpWidget(
    MaterialApp(
      home: CaseScreen(key: UniqueKey(), runner: r),
    ),
  );
  await settle(t);
}

void main() {
  setUpAll(loadRealFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('top bar', () {
    for (final size in phoneSizes) {
      testWidgets('objective never runs under the icons at $size', (
        tester,
      ) async {
        await setPhone(tester, size);
        await pumpAt(tester, buildPenthouseCase(), 1);
        final obj = tester.getRect(find.byKey(const Key('top_objective')));
        for (final k in ['notebook', 'phone_button']) {
          final icon = tester.getRect(find.byKey(Key(k)));
          expect(obj.overlaps(icon), isFalse, reason: k);
        }
        expect(
          tester.widget<Text>(find.byKey(const Key('top_objective'))).maxLines,
          2,
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('top_title'))).maxLines,
          1,
        );
      });
    }

    testWidgets('top bar has a dark backing', (tester) async {
      await setPhone(tester, phoneSizes[1]);
      await pumpAt(tester, buildPenthouseCase(), 1);
      final boxes = find.byKey(const Key('top_bar'));
      final found = tester.widgetList<DecoratedBox>(boxes).any((b) {
        final d = b.decoration;
        if (d is! BoxDecoration || d.gradient == null) return false;
        return d.gradient!.colors.first.alpha >= 0xE0;
      });
      expect(found, isTrue);
    });
  });

  group('notebook', () {
    testWidgets('notebook shows the current objective', (tester) async {
      await setPhone(tester, phoneSizes[1]);
      await pumpAt(tester, buildFrangipaniCase(), 0);
      await tester.tap(find.byKey(const Key('notebook')));
      await settle(tester);
      final f = find.byKey(const Key('notebook_objective'));
      expect(f, findsOneWidget);
      expect(
        find.descendant(of: f, matching: find.text('Get the power back on')),
        findsOneWidget,
      );
    });
  });

  group('door chips', () {
    testWidgets('foyer at 360x640 keeps chips on screen vertically and apart', (
      tester,
    ) async {
      await setPhone(tester, phoneSizes[0]);
      final c = buildFrangipaniCase();
      await pumpAt(tester, c, 0);
      final st = tester.state<CaseScreenState>(find.byType(CaseScreen));
      st.handleInspect(c.room('foyer').hotspots.first);
      await settle(tester);
      final rects = [
        for (final k in ['dining', 'garden', 'kitchen', 'guest_wing'])
          tester.getRect(find.byKey(Key('exit_$k'))),
      ];
      const screen = Rect.fromLTWH(0, 0, 360, 640);
      for (var i = 0; i < rects.length; i++) {
        expect(screen.contains(rects[i].topLeft), isTrue, reason: '$rects');
        // A scrolling bar may run past the right edge.
        expect(rects[i].bottom, lessThanOrEqualTo(640), reason: '$rects');
        expect(rects[i].height, greaterThanOrEqualTo(44));
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse, reason: '$i vs $j');
        }
      }
    });

    testWidgets('tapping a locked chip shows not now', (tester) async {
      await setPhone(tester, phoneSizes[1]);
      final c = buildFrangipaniCase();
      await pumpAt(tester, c, 0);
      final st = tester.state<CaseScreenState>(find.byType(CaseScreen));
      expect(st.runner.openRooms.contains('garden'), isFalse);
      final before = st.runner.currentRoom;
      await tester.tap(find.byKey(const Key('exit_garden')));
      await settle(tester);
      expect(find.textContaining('not now'), findsOneWidget);
      expect(st.runner.currentRoom, before);
    });

    testWidgets('backdrops show no chips', (tester) async {
      await setPhone(tester, phoneSizes[1]);
      final c = buildFrangipaniCase();
      final ch = c.chapters[0].steps;
      final idx = ch.indexWhere(
        (s) => s is DialogueStep && s.backdropRoom != null,
      );
      final r = StoryRunner(
        c,
        CaseProgress()
          ..chapter = 0
          ..step = idx,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CaseScreen(key: UniqueKey(), runner: r),
        ),
      );
      await settle(tester);
      expect(find.byType(ExitChips), findsNothing);
    });
  });

  group('cards fit', () {
    testWidgets('every step lays out cleanly', (tester) async {
      for (final build in [buildFrangipaniCase, buildPenthouseCase, buildNightTrainCase]) {
        final c = build();
        for (var ch = 0; ch < c.chapters.length; ch++) {
          final steps = c.chapters[ch].steps;
          for (var s = 0; s < steps.length; s++) {
            final step = steps[s];
            final starts = step is ExploreStep ? step.rooms : <String?>[null];
            for (final size in phoneSizes) {
              await setPhone(tester, size);
              for (final room in starts) {
                final r = StoryRunner(
                  c,
                  CaseProgress()
                    ..chapter = ch
                    ..step = s,
                );
                if (room != null) r.progress.room = room;
                final reason = '${c.id} ch$ch step$s $room $size';
                await tester.pumpWidget(
                  MaterialApp(home: CaseScreen(key: UniqueKey(), runner: r)),
                );
                for (var i = 0; i < 20; i++) {
                  await tester.pump(const Duration(milliseconds: 200));
                }
                expect(tester.takeException(), isNull, reason: reason);
                final panel = find.byKey(const Key('dialogue_panel'));
                if (panel.evaluate().isNotEmpty) {
                  final rect = tester.getRect(panel);
                  expect(rect.height, lessThanOrEqualTo(0.45 * size.height + 0.5), reason: reason);
                  expect(rect.bottom, lessThanOrEqualTo(size.height - 34), reason: reason);
                }
                if (step is ExploreStep && find.byType(CaseScreen).evaluate().isNotEmpty) {
                  final chips = [
                    for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('exit_')).evaluate())
                      tester.getRect(find.byWidget(e.widget)),
                  ];
                  for (var a = 0; a < chips.length; a++) {
                    expect(chips[a].left >= 0 && chips[a].top >= 0 && chips[a].bottom <= size.height - 34, isTrue, reason: '$reason ${chips[a]}');
                    for (var b = a + 1; b < chips.length; b++) {
                      expect(chips[a].overlaps(chips[b]), isFalse, reason: "$reason $chips");
                    }
                  }
                }
                // Leave any auto-opened route and tear down.
                await tester.pumpWidget(const SizedBox());
              }
            }
          }
        }
      }
    });

    testWidgets('long inspect text stays inside the card', (tester) async {
      for (final size in phoneSizes) {
        await setPhone(tester, size);
        final base = testCase();
        final long = 'Lorem ipsum dolor sit amet. ' * 22;
        final c = base.copyWith(
          rooms: [
            for (final r in base.rooms)
              if (r.id == 'hall')
                Room(
                  id: r.id,
                  name: r.name,
                  art: r.art,
                  hotspots: [
                    Hotspot(id: 'long', area: const Rect.fromLTWH(-60, 100, 120, 40), text: long.substring(0, 600)),
                  ],
                  exits: r.exits,
                )
              else
                r,
          ],
        );
        await pumpAt(tester, c, 0);
        final st = tester.state<CaseScreenState>(find.byType(CaseScreen));
        st.handleInspect(c.room('hall').hotspots.first);
        await settle(tester);
        final card = find.byKey(const Key('inspect_card'));
        expect(card, findsOneWidget);
        expect(tester.getRect(card).height, lessThanOrEqualTo(0.40 * size.height + 0.5), reason: '$size');
        expect(find.descendant(of: card, matching: find.byType(Scrollable)), findsWidgets);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('long chapter title fits at 360', (tester) async {
      await setPhone(tester, phoneSizes[0]);
      final base = testCase();
      final c = base.copyWith(
        chapters: [
          Chapter(id: 'c1', title: 'The Night Everything In The House Went Wrong', recap: 'r', steps: base.chapters[0].steps),
          base.chapters[1],
        ],
      );
      final r = StoryRunner(c, CaseProgress());
      await tester.pumpWidget(MaterialApp(home: CaseScreen(key: UniqueKey(), runner: r)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      final t = find.byKey(const Key('chapter_title'));
      expect(t, findsOneWidget);
      final rect = tester.getRect(t);
      expect(rect.left, greaterThanOrEqualTo(16));
      expect(rect.right, lessThanOrEqualTo(360 - 16));
      // Wrapped onto two lines at (nearly) full size, not shrunk to one.
      expect(rect.height, greaterThan(60));
      expect(find.byKey(const Key('chapter_card')), findsOneWidget);
    });
  });

  group('audit', () {
    StoryRunner full(StoryCase c) {
      final p = CaseProgress()
        ..chapter = c.chapters.length - 1
        ..evidence.addAll([for (final e in c.evidence) e.id]);
      return StoryRunner(c, p);
    }

    testWidgets('stories home fits', (tester) async {
      for (final size in phoneSizes) {
        await setPhone(tester, size);
        await tester.pumpWidget(MaterialApp(home: StoriesHome(key: UniqueKey())));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: '$size');
      }
    });

    testWidgets('case intro fits', (tester) async {
      for (final build in allCases) {
        for (final size in phoneSizes) {
          await setPhone(tester, size);
          await tester.pumpWidget(MaterialApp(home: CaseIntro(key: UniqueKey(), story: build())));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '${build().id} $size');
        }
      }
    });

    testWidgets('notebook fits with all evidence', (tester) async {
      for (final build in allCases) {
        for (final size in phoneSizes) {
          await setPhone(tester, size);
          final r = full(build());
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (ctx) => TextButton(
                    key: const Key('open_nb'),
                    onPressed: () => NotebookSheet.show(ctx, r),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.byKey(const Key('open_nb')));
          await settle(tester);
          final tabs = find.byType(Tab);
          expect(tabs, findsWidgets);
          for (var t = 0; t < tabs.evaluate().length; t++) {
            await tester.tap(find.byType(Tab).at(t));
            await settle(tester);
            expect(tester.takeException(), isNull, reason: '${build().id} $size tab $t');
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('accusation fits', (tester) async {
      for (final build in allCases) {
        final c = build();
        for (final size in phoneSizes) {
          await setPhone(tester, size);
          final r = full(c);
          await tester.pumpWidget(MaterialApp(home: AccusationScreen(key: UniqueKey(), runner: r)));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '${c.id} $size empty');
          final st = tester.state<AccusationScreenState>(find.byType(AccusationScreen));
          final longest = ([...c.evidence]..sort((a, b) => b.name.length.compareTo(a.name.length))).first;
          st.choose(c.suspects.reduce((a, b) => a.name.length >= b.name.length ? a : b).id);
          for (final s in AccuseSlot.values) {
            st.fill(s, longest.id);
          }
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '${c.id} $size filled');
          // Open a slot's evidence picker, which lists everything found.
          final slotTap = find.byKey(const Key('slot_motive'));
          if (slotTap.evaluate().isNotEmpty) {
            await tester.tap(slotTap);
            await settle(tester);
            expect(tester.takeException(), isNull, reason: '${c.id} $size picker');
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('phone screens fit', (tester) async {
      for (final build in [buildPenthouseCase, buildNightTrainCase]) {
        final c = build();
        final setup = c.phone!;
        for (final size in phoneSizes) {
          await setPhone(tester, size);
          final r = full(c);
          r.progress.chatLog.addAll([
            for (final q in setup.questions) 'q:${q.id}',
            for (final m in setup.messages) 'm:${m.id}',
          ]);
          r.progress.contacts.addAll([for (final k in setup.contacts) k.id]);
          for (final ph in setup.phones) {
            r.progress.phonesUnlocked.add(ph.id);
            if (ph.pin != null) r.unlockPin(ph.id, ph.pin!);
          }
          Future<void> show(Widget w, String why) async {
            await tester.pumpWidget(MaterialApp(home: w));
            await settle(tester);
            expect(tester.takeException(), isNull, reason: '$why $size');
          }

          await show(PhoneScreen(key: UniqueKey(), runner: r), 'phone home');
          for (final app in ['app_chats', 'app_photos', 'app_notes', 'app_seized']) {
            await tester.tap(find.byKey(Key(app)));
            await settle(tester);
            expect(tester.takeException(), isNull, reason: '$app $size');
            await tester.tap(find.byIcon(Icons.arrow_back_ios_new).first);
            await settle(tester);
          }
          for (final k in setup.contacts) {
            await show(ChatScreen(key: UniqueKey(), runner: r, contactId: k.id), 'chat ${k.id}');
          }
          for (final ph in setup.phones) {
            await show(SeizedPhoneScreen(key: UniqueKey(), runner: r, phoneId: ph.id), 'seized ${ph.id}');
            for (final app in PhoneApp.values.where((a) => ph.items.any((i) => i.app == a))) {
              await tester.tap(find.byKey(Key('app_${app.name}')));
              await settle(tester);
              expect(tester.takeException(), isNull, reason: '${ph.id} ${app.name} $size');
              for (final i in ph.items.where((i) => i.app == app)) {
                await tester.tap(find.byKey(Key('item_${i.id}')));
                await settle(tester);
                expect(tester.takeException(), isNull, reason: '${ph.id} ${i.id} $size');
                await tester.tap(find.byIcon(Icons.arrow_back_ios_new).first);
                await settle(tester);
              }
              await tester.tap(find.byIcon(Icons.arrow_back_ios_new).first);
              await settle(tester);
            }
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  });
}
