import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/cook_progress.dart';
import 'package:minigame/cooking/engine/cook_runner.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/moves/slice.dart';
import 'package:minigame/cooking/nenek/nenek_story.dart';

void main() {
  final story = buildNenekStory();

  test('five chapters in order', () {
    expect(story.id, 'nenek');
    expect(story.title, "Nenek's Recipe Book");
    final titles = story.chapters.map((c) => c.title).toList();
    expect(titles.length, 5);
    for (final (i, want) in ['Milo Ais', 'Onde-Onde', 'Roti Canai', 'Nasi Lemak', 'Rendang'].indexed) {
      expect(titles[i], contains(want));
    }
  });

  test('chapter moves match the spec', () {
    List<MoveKind> kinds(int i) => story.chapters[i].steps.map((s) => s.spec.kind).toList();
    expect(kinds(0), [MoveKind.scoop, MoveKind.pour, MoveKind.stir, MoveKind.pour, MoveKind.plate]);
    expect(kinds(1), [MoveKind.knead, MoveKind.rollBalls, MoveKind.plate, MoveKind.floatScoop, MoveKind.plate]);
    expect(kinds(2), [MoveKind.knead, MoveKind.spread, MoveKind.fold, MoveKind.fryFlip, MoveKind.knead, MoveKind.pour]);
    expect(kinds(3), [MoveKind.stir, MoveKind.pour, MoveKind.tie, MoveKind.pour, MoveKind.stir, MoveKind.slice, MoveKind.pound, MoveKind.fryFlip, MoveKind.slice, MoveKind.slice, MoveKind.plate, MoveKind.fold]);
    expect(kinds(4), [MoveKind.slice, MoveKind.pound, MoveKind.stir, MoveKind.plate]);
  });

  test('settled variants: roti fries two sides, ikan bilis one, scrunch is a short knead', () {
    final roti = story.chapters[2].steps;
    expect(roti[3].spec.count, 2);
    expect(roti[4].spec.count, 3);
    expect(story.chapters[3].steps[7].spec.count, 1);
    // Halving the egg is one cut.
    expect(story.chapters[3].steps[9].spec.count, 1);
  });

  test('slice uses exactly the cuts it is given', () {
    final egg = buildMove(story.chapters[3].steps[9].spec) as SliceGame;
    expect(egg.logic.cuts, 1);
  });

  test('tutorial has no failing step except pouring', () {
    for (final s in story.chapters[0].steps) {
      if (s.spec.canFail) expect(s.spec.kind, MoveKind.pour);
    }
  });

  test('the long rendang stir is on the fire', () {
    final stir = story.chapters[4].steps[2].spec;
    expect(stir.heat, isTrue);
    expect(stir.seconds, greaterThan(20));
  });

  test('each chapter opens with talk, has one memory and ends on its dish', () {
    for (final c in story.chapters) {
      expect(c.beats.first, isA<TalkBeat>(), reason: c.id);
      expect(c.beats.whereType<MemoryBeat>().length, 1, reason: c.id);
      expect(c.beats.last, isA<PlateUpBeat>(), reason: c.id);
      expect((c.beats.last as PlateUpBeat).dish, c.dish);
      final ids = c.steps.map((s) => s.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'step ids unique in ${c.id}');
    }
  });

  test('Atuk speaks in chapters 1, 3 and 5', () {
    for (final i in [0, 2, 4]) {
      final lines = story.chapters[i].beats.whereType<TalkBeat>().expand((b) => b.lines);
      expect(lines.any((l) => l.speaker == Speaker.atuk), isTrue, reason: 'chapter ${i + 1}');
    }
  });

  test('the family arrives before the feast is set out', () {
    final beats = story.chapters[4].beats;
    final feast = beats.indexWhere((b) => b is CookBeat && b.spec.kind == MoveKind.plate);
    final arrival = beats.sublist(0, feast).whereType<TalkBeat>().expand((b) => b.lines);
    expect(arrival.any((l) => l.speaker == Speaker.mama), isTrue);
    expect(story.closingNote, contains('cu'));
  });

  test('every chapter can be played to the end', () {
    final runner = CookRunner(story, CookProgress(), save: (_) async {});
    for (var i = 0; i < story.chapters.length; i++) {
      expect(runner.unlocked(i), isTrue, reason: 'chapter ${i + 1}');
      runner.open(i);
      for (var guard = 0; guard < 200 && !runner.chapterDone; guard++) {
        runner.beat is CookBeat ? runner.report(Graded(2)) : runner.next();
      }
      expect(runner.chapterDone, isTrue);
      expect(runner.progress.of(story.chapters[i].id).bestStars, 2);
    }
  });

  test('every cook step builds', () {
    for (final c in story.chapters) {
      for (final s in c.steps) {
        expect(() => buildMove(s.spec), returnsNormally, reason: '${c.id}/${s.id}');
      }
    }
  });

  test('every memory scene paints', () {
    for (final c in story.chapters) {
      for (final m in c.beats.whereType<MemoryBeat>()) {
        final rec = ui.PictureRecorder();
        story.paintMemory(ui.Canvas(rec), const ui.Size(400, 300), m.sceneId);
        rec.endRecording();
      }
    }
  });

  test('text stays cosy', () {
    final banned = RegExp(r'\b(blood|dead|die|died|kill|killed)\b', caseSensitive: false);
    final all = <String>[story.closingNote];
    for (final c in story.chapters) {
      for (final b in c.beats) {
        switch (b) {
          case TalkBeat(:final lines) || MemoryBeat(:final lines):
            all.addAll(lines.map((l) => l.text));
          case CookBeat(:final spec):
            all
              ..add(spec.instruction)
              ..add(spec.failLine);
          case PlateUpBeat(:final note):
            all.add(note);
        }
      }
    }
    for (final t in all) {
      expect(banned.hasMatch(t), isFalse, reason: t);
    }
  });
}
