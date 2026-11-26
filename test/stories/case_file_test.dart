import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:ui' as ui;

import 'package:minigame/main.dart';
import 'package:minigame/stories/cases/dead_air/dead_air_case.dart';
import 'package:minigame/stories/cases/unit_901/unit_901_case.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/scene/room_art.dart';
import 'package:minigame/stories/story_registry.dart';
import 'package:minigame/stories/ui/case_file.dart';
import 'package:minigame/stories/ui/case_file_status.dart';
import 'package:minigame/stories/ui/case_intro.dart';
import 'package:minigame/stories/ui/stories_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';
import 'real_fonts.dart';

Future<double> meanLuma(CustomPainter painter, Size size) async {
  final rec = ui.PictureRecorder();
  painter.paint(Canvas(rec), size);
  final img = await rec.endRecording().toImage(size.width.toInt(), size.height.toInt());
  final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  var sum = 0.0;
  for (var i = 0; i < data.lengthInBytes; i += 4) {
    sum += 0.299 * data.getUint8(i) + 0.587 * data.getUint8(i + 1) + 0.114 * data.getUint8(i + 2);
  }
  return sum / (data.lengthInBytes / 4);
}

Future<void> pumpHome(WidgetTester tester, {List<StoryCase Function()>? cases}) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: StoriesHome(key: UniqueKey(), cases: cases))));
  await tester.pump(const Duration(seconds: 1));
}

const Map<String, (String, Color)> covers = {
  'frangipani': ('garden', Color(0xFFE8B4A8)),
  'penthouse': ('living_room', Color(0xFFA8C0E8)),
  'night_train': ('a_corridor', Color(0xFFE8D0A0)),
  'unit_901': ('corridor_9', Color(0xFFB4DCD4)),
  'dead_air': ('studio_on_air', Color(0xFFD8B8E4)),
};

void main() {
  // ── Cover settings and status ────────────────────────────────────────────

  test('every case has a cover room it owns', () {
    for (final b in allCases) {
      final c = b();
      expect(c.rooms.any((r) => r.id == c.coverRoom), isTrue, reason: c.id);
    }
  });

  test('cover values', () {
    for (final b in allCases) {
      final c = b();
      expect((c.coverRoom, c.coverColor), covers[c.id], reason: c.id);
    }
  });

  test('cover colours all differ', () {
    expect(allCases.map((b) => b().coverColor).toSet().length, allCases.length);
  });

  test('defaults', () {
    final c = testCase();
    expect(c.coverRoom, c.rooms.first.id);
    expect(c.coverColor, Color.lerp(c.accent, const Color(0xFFF2E8D8), 0.6));
  });

  test('new case', () {
    final s = caseFileStatus(testCase(), null);
    expect(s.state, FileState.fresh);
    expect(s.line, 'New case');
    expect(s.stamp, 'NEW');
  });

  test('in progress', () {
    final s = caseFileStatus(testCase(), CaseProgress()..chapter = 1);
    expect(s.state, FileState.inProgress);
    expect(s.line, 'Chapter 2 of 2');
    expect(s.stamp, 'CH 2/2');
    expect((s.chapter, s.chapters), (2, 2));
  });

  test('branching case counts shown chapters', () {
    final s = caseFileStatus(buildUnit901Case(), CaseProgress()..chapter = 6);
    expect((s.chapter, s.chapters), (6, 7));
    expect(s.stamp, 'CH 6/7');
  });

  test('solved', () {
    final s = caseFileStatus(testCase(), CaseProgress()..finished = true..bestRating = 'Sharp-eyed Detective');
    expect(s.state, FileState.solved);
    expect(s.stamp, 'SOLVED');
    expect(s.line, 'Solved');
    expect(s.rating, 'Sharp-eyed Detective');
    expect(s.otherPath, isFalse);
  });

  test('solved without rating', () {
    final s = caseFileStatus(testCase(), CaseProgress()..finished = true);
    expect(s.rating, isNull);
    expect(s.line, 'Solved');
  });

  test('another path', () {
    final s = caseFileStatus(testBranchCase(), CaseProgress()..finished = true..pathsSolved.add('trusted'));
    expect(s.otherPath, isTrue);
    expect(s.line, 'Solved · another path');
  });

  // ── The case files ───────────────────────────────────────────────────────

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('each case is its own folder', (tester) async {
    await loadRealFonts();
    await setPhone(tester, phoneSizes[1]);
    await pumpHome(tester);
    final ids = allCases.map((b) => b().id).toList();
    for (var i = 0; i < ids.length; i++) {
      final folder = find.byKey(Key('case_file_${ids[i]}'));
      expect(folder, findsOneWidget, reason: ids[i]);
      expect(find.descendant(of: folder, matching: find.text('CASE 0${i + 1}')), findsOneWidget, reason: ids[i]);
    }
  });

  testWidgets('stamps follow progress', (tester) async {
    await pumpHome(tester, cases: [testCase]);
    expect(tester.widget<Text>(find.byKey(const Key('stamp_test'))).data, 'NEW');
    expect(find.byKey(const Key('dots_test')), findsNothing);

    await ProgressStore.save('test', CaseProgress()..chapter = 1);
    await pumpHome(tester, cases: [testCase]);
    expect(tester.widget<Text>(find.byKey(const Key('stamp_test'))).data, 'CH 2/2');
    expect(find.byKey(const Key('dots_test')), findsOneWidget);
    expect(find.text('Sharp-eyed Detective'), findsNothing);

    await ProgressStore.save('test', CaseProgress()..finished = true..bestRating = 'Sharp-eyed Detective');
    await pumpHome(tester, cases: [testCase]);
    expect(tester.widget<Text>(find.byKey(const Key('stamp_test'))).data, 'SOLVED');
    expect(find.byKey(const Key('dots_test')), findsNothing);
    expect(find.text('Sharp-eyed Detective'), findsOneWidget);
  });

  testWidgets('sticky note for another path', (tester) async {
    await ProgressStore.save('test', CaseProgress()..finished = true..pathsSolved.add('trusted'));
    await pumpHome(tester, cases: [testBranchCase]);
    expect(find.descendant(of: find.byKey(const Key('sticky_test')), matching: find.text('another path…')), findsOneWidget);
  });

  testWidgets('sealed envelope ends the list', (tester) async {
    await pumpHome(tester);
    expect(find.text('CLASSIFIED · CASE 06'), findsOneWidget);
    expect(find.text('More cases coming…'), findsOneWidget);
  });

  test('polaroid draws art without darkness', () async {
    final roof = buildDeadAirCase().room('roof');
    expect(roof.searchTool, SearchTool.torch);
    expect(await meanLuma(PolaroidPainter(roof), const Size(120, 100)), greaterThan(30));
  });

  test('missing art draws a blank photo', () async {
    const room = Room(id: 'x', name: 'x', art: 'no_such_art');
    expect(await meanLuma(PolaroidPainter(room), const Size(120, 100)), greaterThan(0));
  });

  testWidgets('double tap opens one intro', (tester) async {
    await pumpHome(tester, cases: [testCase]);
    await tester.tap(find.byKey(const Key('case_file_test')));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.byKey(const Key('case_file_test')), warnIfMissed: false);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(CaseIntro), findsOneWidget);
  });

  testWidgets('folders fit every phone size', (tester) async {
    await loadRealFonts();
    for (final size in [const Size(320, 568), ...phoneSizes]) {
      await setPhone(tester, size);
      await pumpHome(tester);
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('desk only on the stories tab', (tester) async {
    SharedPreferences.setMockInitialValues({'home_tab_stories': true});
    await tester.pumpWidget(const MiniGamesApp());
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DeskBackground), findsOneWidget);
    SharedPreferences.setMockInitialValues({'home_tab_stories': false});
    await tester.pumpWidget(Container());
    await tester.pumpWidget(MiniGamesApp(key: UniqueKey()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DeskBackground), findsNothing);
  });

  // ── Fixes from the final review ──────────────────────────────────────────

  testWidgets('every tagline is shown in full on a small phone', (tester) async {
    await loadRealFonts();
    await setPhone(tester, const Size(320, 568));
    await pumpHome(tester);
    for (final b in allCases) {
      final c = b();
      await tester.ensureVisible(find.byKey(Key('case_file_${c.id}')));
      await tester.pump();
      final p = tester.renderObject<RenderParagraph>(find.text(c.tagline));
      expect(p.didExceedMaxLines, isFalse, reason: c.id);
    }
  });

  test('covers include the room\'s own lights', () async {
    final garden = allCases.first().room('garden');
    expect(roomGlow(garden.art), isNotNull);
    final artOnly = await meanLuma(_ArtOnly(garden), const Size(120, 100));
    final photo = await meanLuma(PolaroidPainter(garden), const Size(120, 100));
    expect(photo, greaterThan(artOnly + 0.5));
  });
}

/// The Polaroid's crop, but with the room's art alone (no glow).
class _ArtOnly extends PolaroidPainter {
  _ArtOnly(super.room);

  @override
  bool get withGlow => false;
}
