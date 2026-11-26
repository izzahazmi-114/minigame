import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/cases/penthouse/penthouse_case.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/phone_data.dart';
import 'package:minigame/stories/engine/rating.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/cipher/cipher_logic.dart';
import 'package:minigame/stories/puzzles/code_lock/code_lock_logic.dart';
import 'package:minigame/stories/puzzles/evidence_board/evidence_board_logic.dart';
import 'package:minigame/stories/puzzles/fingerprint/fingerprint_logic.dart';
import 'package:minigame/stories/puzzles/log_reader/log_reader_logic.dart';
import 'package:minigame/stories/puzzles/logic_grid/logic_grid_logic.dart';
import 'package:minigame/stories/puzzles/phone_unlock/phone_unlock_logic.dart';
import 'package:minigame/stories/puzzles/spot_diff/spot_diff_logic.dart';
import 'package:minigame/stories/story_registry.dart';
import 'package:minigame/stories/ui/accusation_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

final StoryCase pc = buildPenthouseCase();

const List<String> suspectIds = ['ryan', 'sofia', 'kamal', 'priya', 'faiz'];

/// Plays The Penthouse Fall with the intended answers until chapter [until]
/// starts (or the accusation). With [silenceEveryone], every suspect is
/// pushed with bad questions until they stop talking, as early as possible.
StoryRunner playPenthouse(int until, {bool silenceEveryone = false}) {
  final r = StoryRunner(pc, CaseProgress());
  final silencedOnce = <String>{};

  void phoneRound() {
    if (silenceEveryone) {
      for (final s in suspectIds) {
        if (silencedOnce.contains(s) || !r.contacts.any((c) => c.id == s)) continue;
        for (final q in r.availableQuestions(s).where((q) => q.bad).toList()) {
          if (r.ask(q.id).silenced) {
            silencedOnce.add(s);
            break;
          }
        }
      }
    }
    for (final c in r.contacts) {
      for (final q in r.availableQuestions(c.id).where((q) => !q.bad).toList()) {
        r.ask(q.id);
      }
    }
    for (final ph in r.seizedPhones) {
      final pin = ph.pin;
      if (pin != null) r.unlockPin(ph.id, pin);
      for (final i in ph.items) {
        r.openItem(ph.id, i.id);
      }
    }
  }

  for (var guard = 0; guard < 600 && r.progress.chapter < until && !r.finished; guard++) {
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
        phoneRound();
        r.solvePuzzle(puzzleId);
      case ExploreStep(:final goals, :final rooms):
        final step = r.step;
        for (var round = 0; round < 6 && identical(r.step, step); round++) {
          for (final room in rooms) {
            r.enterRoom(room);
            for (final h in pc.room(room).hotspots) {
              r.inspect(h.id);
            }
          }
          phoneRound();
          for (final g in goals) {
            if (!identical(r.step, step)) break;
            if (pc.puzzles.containsKey(g) && !r.progress.solved.contains(g)) {
              // Check the phone before each puzzle, as a player would.
              phoneRound();
              if (identical(r.step, step)) r.solvePuzzle(g);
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
    expect(validateCase(pc), isEmpty);
  });

  test('the case is in the registry after case 1', () {
    expect(allCases.map((c) => c().id).take(2).toList(), ['frangipani', 'penthouse']);
  });

  test('case 2 wording', () {
    expect(pc.contentWarning, 'Contains murder and tense scenes.');
    expect(pc.shockLabel, 'Sudden shocks');
    expect(pc.accuseQuestion, 'Who killed Danial Hakim?');
    expect(pc.accuseSlotTitles[AccuseSlot.ghost], 'The Locked Door Explained');
    for (final r in pc.rooms.where((r) => r.id != 'klia_gate')) {
      expect(r.searchTool, SearchTool.lens, reason: r.id);
    }
  });

  test('every suspect has at least three bad questions', () {
    for (final s in suspectIds) {
      expect(pc.phone!.questions.where((q) => q.contactId == s && q.bad).length, greaterThanOrEqualTo(3), reason: s);
      expect(pc.phone!.contacts.firstWhere((c) => c.id == s).kind, ContactKind.suspect);
    }
  });

  test('chapters 1-3 can be played with the intended answers', () {
    final r = playPenthouse(3);
    expect(r.progress.chapter, 3);
    expect(
      r.progress.evidence,
      containsAll([
        'e_lipstick_glass', 'e_broken_phone', 'e_rail_scuffs', 'e_rail_print', 'e_lock_panel', 'e_cufflink', 'e_not_danial',
        'e_camera_off', 'e_charger_photo', 'e_ryan_cuff', 'e_sofia_cleared', 'l_ryan_study', 'l_faiz_camera', 'e_priya_charger',
        'e_lawyer_msg', 'e_ryan_call', 'e_lion_statement',
      ]),
    );
    expect(r.progress.scaresSeen, contains('s1_deleting'));
  });

  test('p2: none of Danial\'s prints match the rail print', () {
    final c = pc.puzzles['p2_rail_print']!.config! as FingerprintConfig;
    expect(c.answer, FingerprintConfig.none);
    expect(c.noneLabel, isNotNull);
    expect(c.candidates.where((x) => x.f == c.unknown), isEmpty);
  });

  test('p5 pattern is completed by the smudge and the tip', () {
    final c = pc.puzzles['p5_unlock']!.config! as PhoneUnlockConfig;
    expect([c.pattern.first, ...c.smudge], c.pattern);
    expect(c.pattern.first, 0); // "top left"
    expect(c.tip.toLowerCase(), contains('top left'));
  });

  test("sofia's photo needs the lipstick glass first", () {
    final r = StoryRunner(pc, CaseProgress()..chapter = 1);
    final ids = r.availableQuestions('sofia').map((q) => q.id);
    expect(ids, isNot(contains('q_sofia_photos')));
    r.progress.evidence.add('e_lipstick_glass');
    expect(r.availableQuestions('sofia').map((q) => q.id), contains('q_sofia_photos'));
  });

  test('p3 timeline has exactly one solution from its clues', () {
    final c = pc.puzzles['p3_timeline']!.config! as LogicGridConfig;
    bool fits(Map<String, String> s) => s['sofia'] == 'Lift lobby' && s['faiz'] == 'Security office' && !{'Kitchen', 'Study'}.contains(s['kamal']) && s['priya'] == 'Kitchen';
    final all = LogicGrid.solutionsFor(c, fits);
    expect(all, hasLength(1));
    expect(all.single, c.answer);
    expect(c.answer['ryan'], 'Study');
  });

  test('p7 flags exactly the three suspicious entries', () {
    final c = pc.puzzles['p7_logs']!.config! as LogReaderConfig;
    expect([for (final e in c.entries) if (e.suspicious) e.time], ['23:45:10', '23:58:02', '23:58:20']);
  });

  test('p8 has four differences including the lock time', () {
    final c = pc.puzzles['p8_edited']!.config! as SpotDiffConfig;
    expect(c.differences, hasLength(4));
    expect(c.topLines!.any((l) => l.contains('23:50')), isTrue);
    expect(c.bottomLines!.any((l) => l.contains('23:58:20')), isTrue);
  });

  test('p9 locker code is the staff number on the badge', () {
    final lock = pc.puzzles['p9_locker']!.config! as CodeLockConfig;
    expect(lock.feedback, isFalse);
    final badge = pc.room('security_office').hotspots.firstWhere((h) => h.id == 'faiz_badge').text;
    expect(badge, contains(lock.answer.join()));
  });

  test('p10 matches ryan, and his print is the rail print from p2', () {
    final c = pc.puzzles['p10_phone_print']!.config! as FingerprintConfig;
    expect(c.answer, 'ryan');
    expect(c.candidates.where((x) => x.f == c.unknown).map((x) => x.id), ['ryan']);
    expect(c.unknown, (pc.puzzles['p2_rail_print']!.config! as FingerprintConfig).unknown);
  });

  test('p11 key comes from the launch date', () {
    final c = pc.puzzles['p11_lion_gate']!.config! as CipherConfig;
    final poster = pc.room('incident_room').hotspots.firstWhere((h) => h.id == 'launch_poster').text;
    expect(poster, contains('${c.shift} MARCH'));
    expect(c.plain, contains('Ryan Lee'));
  });

  test('p12 board needs the eight links', () {
    final c = pc.puzzles['p12_board']!.config! as EvidenceBoardConfig;
    expect(c.links.length, 8);
    expect(c.links.values.where((t) => t == 'ryan').length, 4);
    expect(c.links['glass'], 'sofia');
    expect(c.links['camera'], 'faiz');
  });

  test('chapters 1-6 can be played with the intended answers', () {
    final r = playPenthouse(6);
    expect(r.progress.chapter, 6);
    expect(r.progress.evidence, containsAll(['e_blackout_cmd', 'e_lock_cmd', 'e_edited_log', 'e_bribe', 'e_kamal_slip', 'e_priya_smarthome', 'e_ryan_print', 'e_lion_owner', 'l_ryan_london', 'e_case_built']));
    expect(r.progress.scaresSeen, containsAll(['s1_deleting', 's2_threat', 's3_hooded', 's4_airport']));
    expect(r.contacts.map((c) => c.id), contains('unknown'));
  });

  const Map<AccuseSlot, String> proof = {
    AccuseSlot.motive: 'e_lion_owner',
    AccuseSlot.means: 'e_ryan_print',
    AccuseSlot.opportunity: 'l_ryan_study',
    AccuseSlot.ghost: 'e_lock_cmd',
  };

  test('the full case is valid', () {
    expect(validateCase(pc), isEmpty);
    expect(pc.chapters.length, 7);
    final a = pc.accusation;
    expect(a.killerId, 'ryan');
    expect(a.accepted[AccuseSlot.motive], {'e_lawyer_msg', 'e_lion_statement', 'e_lion_owner'});
    expect(a.accepted[AccuseSlot.means], {'e_blackout_cmd', 'e_priya_smarthome', 'e_ryan_print'});
    expect(a.accepted[AccuseSlot.opportunity], {'l_ryan_study', 'e_ryan_print', 'e_ryan_cuff'});
    expect(a.accepted[AccuseSlot.ghost], {'e_lock_cmd', 'e_edited_log'});
    for (final s in ['sofia', 'kamal', 'priya', 'faiz']) {
      expect(a.wrongSuspect[s], isNotEmpty, reason: s);
    }
    expect(a.weakEvidence, isNotEmpty);
    expect(a.confession, isNotEmpty);
    expect(a.epilogue, isNotEmpty);
  });

  test('play-through with the right accusation earns Sharp-eyed Detective', () {
    final r = playPenthouse(99);
    expect(r.step, isA<AccuseStep>());
    expect(r.accuse('ryan', proof), AccuseOutcome.solved);
    expect(r.finished, isTrue);
    expect(detectiveRating(r.progress), 'Sharp-eyed Detective');
  });

  test('play-through with every suspect silenced reaches the good ending', () {
    final r = playPenthouse(99, silenceEveryone: true);
    expect(r.step, isA<AccuseStep>());
    expect(r.progress.silencedCount, greaterThanOrEqualTo(5));
    for (final slot in AccuseSlot.values) {
      expect(pc.accusation.accepted[slot]!.any(r.progress.evidence.contains), isTrue, reason: slot.name);
    }
    for (final g in [for (final ch in pc.chapters) for (final s in ch.steps) if (s is ExploreStep) ...s.goals]) {
      expect(r.progress.evidence.contains(g) || r.progress.solved.contains(g), isTrue, reason: g);
    }
    expect(r.accuse('ryan', proof), AccuseOutcome.solved);
    expect(detectiveRating(r.progress), 'Lucky Guess');
  });

  test('wrong suspect and weak evidence fail', () {
    final r = playPenthouse(99);
    expect(r.accuse('priya', proof), AccuseOutcome.wrongSuspect);
    expect(r.accuse('ryan', {...proof, AccuseSlot.ghost: 'e_lipstick_glass'}), AccuseOutcome.weakEvidence);
    expect(r.progress.wrongAccusations, 2);
  });

  testWidgets('accusation screen uses the locked-door title', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final r = playPenthouse(99);
    await tester.pumpWidget(MaterialApp(home: AccusationScreen(runner: r)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Who killed Danial Hakim?'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('The Locked Door Explained'), 200);
    expect(find.text('The Locked Door Explained'), findsOneWidget);
  });
}
