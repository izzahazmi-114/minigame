import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/frangipani/frangipani_case.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/code_lock/code_lock_logic.dart';
import 'package:minigame/stories/puzzles/logic_grid/logic_grid_logic.dart';
import 'package:minigame/stories/puzzles/match/match_logic.dart';
import 'package:minigame/stories/puzzles/present/present_logic.dart';
import 'package:minigame/stories/puzzles/switches/switches_logic.dart';
import 'package:minigame/stories/story_registry.dart';

final StoryCase fr = buildFrangipaniCase();

/// Plays the case with the intended answers until chapter [until] starts.
StoryRunner playUntil(int until) {
  final r = StoryRunner(fr, CaseProgress());
  for (var guard = 0; guard < 500 && r.progress.chapter < until && !r.finished; guard++) {
    switch (r.step) {
      case DialogueStep():
        r.advance();
      case ChoiceStep():
        r
          ..choose(0)
          ..advance();
      case ScareStep(:final scareId):
        r
          ..markScareSeen(scareId)
          ..advance();
      case PuzzleStep(:final puzzleId):
        r.solvePuzzle(puzzleId);
      case ExploreStep(:final goals, :final rooms):
        // Inspect everything open, in order, then solve the puzzle goals.
        for (final room in rooms) {
          r.enterRoom(room);
          for (final h in fr.room(room).hotspots) {
            r.inspect(h.id);
          }
        }
        for (final g in goals) {
          if (fr.puzzles.containsKey(g)) r.solvePuzzle(g);
          for (final room in rooms) {
            for (final h in fr.room(room).hotspots) {
              r.inspect(h.id);
            }
          }
        }
      case AccuseStep():
        return r;
      case OnlyIf():
        break; // The runner unwraps these, so a walker never sees one.
    }
  }
  return r;
}

void main() {
  test('case is valid', () {
    expect(validateCase(fr), isEmpty);
  });

  test('the case is in the registry', () {
    expect(allCases.map((c) => c().id), contains('frangipani'));
  });

  test('chapters 1-3 can be played with the intended answers', () {
    final r = playUntil(3);
    expect(r.progress.chapter, 3);
    expect(r.progress.evidence, containsAll(['e_fuse_pulled', 'e_petals', 'e_wig_hair', 'e_scratches', 'e_drink_cup', 'e_no_prints_inside', 'e_clock_1152', 'e_sedative_drink', 'e_diary', 'e_diary_land']));
    expect(r.progress.scaresSeen, containsAll(['s1_window', 's2_mirror']));
  });

  test('p1 fuse has exactly one solution', () {
    final c = fr.puzzles['p1_fuse']!.config! as SwitchesConfig;
    final n = c.switchLabels.length;
    var count = 0;
    for (var m = 0; m < 1 << n; m++) {
      final b = SwitchBoard(c)..setAll([for (var i = 0; i < n; i++) (m >> i) & 1 == 1]);
      if (b.allOn) count++;
    }
    expect(count, 1);
  });

  test('p4 safe code follows from the study clues', () {
    final lock = fr.puzzles['p4_safe']!.config! as CodeLockConfig;
    final code = lock.answer.join();
    final study = fr.room('study');
    final portrait = study.hotspots.firstWhere((h) => h.id == 'portrait_father').text;
    final wedding = study.hotspots.firstWhere((h) => h.id == 'wedding_photo').text;
    expect(portrait, contains('19${code.substring(0, 2)}'));
    expect(wedding, contains('19${code.substring(2)}'));
  });

  test('locked clues open only after what they need', () {
    final r = StoryRunner(fr, CaseProgress()..chapter = 1);
    r.advance();
    r.enterRoom('kitchen');
    expect(r.inspect('drink_tray').locked, isTrue);
    r.solvePuzzle('p2_scene');
    expect(r.inspect('drink_tray').openPuzzle, 'p3_drink');
  });

  test('every puzzle has 3 hints and an intro', () {
    for (final p in fr.puzzles.values) {
      expect(p.hints.length, 3, reason: p.id);
      expect(p.intro, isNotEmpty, reason: p.id);
    }
  });

  test('p6 timeline has exactly one solution from its clues', () {
    final c = fr.puzzles['p6_timeline']!.config! as LogicGridConfig;
    // The clue sentences, as rules.
    bool fits(Map<String, String> s) =>
        s['som'] == 'Kitchen' &&
        !{'Garden gate', 'Estate office', 'Guest wing'}.contains(s['rohana']) &&
        s['adam'] == 'Garden gate' &&
        s['farid'] != 'Guest wing';
    final all = LogicGrid.solutionsFor(c, fits);
    expect(all, hasLength(1));
    expect(all.single, c.answer);
    expect(c.answer, {'rohana': 'East bedroom', 'adam': 'Garden gate', 'som': 'Kitchen', 'farid': 'Estate office', 'lim': 'Guest wing'});
    expect(c.clues.length, greaterThanOrEqualTo(4));
  });

  test('p7 lie needs the key log and the drink evidence', () {
    final c = fr.puzzles['p7_lie']!.config! as PresentConfig;
    final needed = {for (final st in c.statements) if (st.contradictedBy != null) st.contradictedBy};
    expect(needed, {'e_key_log', 'e_sedative_drink'});
    expect(c.needed, 2);
    expect(fr.puzzles['p7_lie']!.rewards, contains('l_farid_land'));
  });

  test('p8 prints: Adam to the gate, the leather sole to Lim', () {
    final c = fr.puzzles['p8_prints']!.config! as MatchConfig;
    expect(c.answer['trail_gate'], 'adam_boots');
    expect(c.answer['trail_window'], 'lim_shoes');
    expect(fr.puzzles['p8_prints']!.rewards, containsAll(['e_killer_shoe', 'e_adam_alibi']));
  });

  test('p12 code comes from the prescription pad number', () {
    final lock = fr.puzzles['p12_bag']!.config! as CodeLockConfig;
    expect(lock.feedback, isFalse);
    final pad = fr.room('guest_wing').hotspots.firstWhere((h) => h.evidenceId == 'e_prescription_pad').text;
    expect(RegExp(r'\d+').allMatches(pad).map((m) => m.group(0)!).any((n) => n.endsWith(lock.answer.join())), isTrue);
  });

  test('chapters 1-6 can be played with the intended answers', () {
    final r = playUntil(6);
    expect(r.progress.chapter, 6);
    expect(r.step, isA<DialogueStep>());
    for (final e in fr.evidence) {
      expect(r.progress.evidence, contains(e.id), reason: e.id);
    }
    expect(r.progress.scaresSeen, containsAll(['s1_window', 's2_mirror', 's3_banyan', 's4_whisper']));
  });

  test('later clues stay locked early on', () {
    final r = StoryRunner(fr, CaseProgress()..chapter = 3);
    r.advance();
    expect(r.inspect('fireplace').locked, isTrue);
  });
}
