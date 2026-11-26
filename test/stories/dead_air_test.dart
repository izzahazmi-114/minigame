import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/services/sound.dart' show Sfx;
import 'package:minigame/stories/cases/dead_air/dead_air_case.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/rating.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/call_tagger/call_tagger_logic.dart';
import 'package:minigame/stories/puzzles/code_lock/code_lock_logic.dart';
import 'package:minigame/stories/puzzles/match/match_logic.dart';
import 'package:minigame/stories/puzzles/logic_grid/logic_grid_logic.dart';
import 'package:minigame/stories/story_registry.dart';

final StoryCase da = buildDeadAirCase();

const List<String> suspectIds = ['jai', 'shahrul', 'aina', 'hasnah'];
const Set<String> showFlags = {'air_liza', 'air_police', 'air_jai', 'air_liza_2', 'air_police_2', 'air_jai_2', 'air_liza_3', 'air_police_3', 'air_jai_3', 'air_liza_4', 'air_jai_4', 'jai_mic', 'rina_mic'};

/// Plays Dead Air with the intended answers: every hotspot inspected, every
/// good question asked, every puzzle solved. [shows] picks the option at the
/// Ch 2, 3 and 4 shows, [mic] the Ch 5 one, [last] the Ch 6 one, and
/// [decoy] the Ch 1 callers.
/// Stops at the accusation, or when chapter index [until] starts.
StoryRunner play({List<int> shows = const [0, 0, 0], int mic = 0, int last = 0, int decoy = 0, int until = 99, CaseProgress? from}) {
  final r = StoryRunner(da, from ?? CaseProgress());

  void phoneRound() {
    for (final c in r.contacts) {
      if (r.isClosed(c.id)) continue;
      for (final q in r.availableQuestions(c.id).where((q) => !q.bad).toList()) {
        r.ask(q.id);
      }
    }
  }

  int pick(ChoiceStep s) {
    final flags = {for (final o in s.options) o.flag};
    if (flags.contains('aina_trusted')) return 0;
    if (flags.contains('jai_mic')) return mic;
    if (flags.any((f) => f.startsWith('air_'))) {
      return switch (r.progress.chapter) { 1 => shows[0], 2 => shows[1], 3 => shows[2], _ => last };
    }
    return decoy;
  }

  for (var guard = 0; guard < 900 && !r.finished && r.progress.chapter < until; guard++) {
    switch (r.step) {
      case DialogueStep():
        r.advance();
      case final ChoiceStep s:
        r
          ..choose(pick(s))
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
            if (!identical(r.step, step)) break;
            r.enterRoom(room);
            for (final h in da.room(room).hotspots) {
              if (!identical(r.step, step)) break;
              final res = r.inspect(h.id);
              final p = res.openPuzzle;
              if (p != null && goals.contains(p)) {
                phoneRound();
                if (identical(r.step, step)) r.solvePuzzle(p);
              }
            }
          }
          if (identical(r.step, step)) phoneRound();
        }
      case AccuseStep():
        return r;
      case OnlyIf():
        break;
    }
  }
  return r;
}

/// One accepted item per slot.
const Map<AccuseSlot, String> proof = {
  AccuseSlot.motive: 'e_raya_card',
  AccuseSlot.means: 'e_liza_phone',
  AccuseSlot.opportunity: 'l_jai_arrival',
  AccuseSlot.ghost: 'e_recordings_match',
};

const String lastLine = 'This is Lepak Tengah Malam. I\'m still here.';

/// Every line in the chapters, choices and replies included.
Iterable<(int, Line)> chapterLines() sync* {
  for (var i = 0; i < da.chapters.length; i++) {
    for (final s in da.chapters[i].steps) {
      var st = s;
      while (st is OnlyIf) {
        st = st.step;
      }
      if (st is DialogueStep) yield* st.lines.map((l) => (i, l));
      if (st is ChoiceStep) {
        yield* st.lines.map((l) => (i, l));
        for (final o in st.options) {
          yield* o.reply.map((l) => (i, l));
        }
      }
    }
  }
}

void main() {
  test('case is valid', () {
    expect(validateCase(da), isEmpty);
  });

  test('registered after case 4', () {
    final ids = allCases.map((b) => b().id).toList();
    expect(ids.last, 'dead_air');
    expect(ids[ids.length - 2], 'unit_901');
  });

  test('case 5 wording', () {
    expect(da.id, 'dead_air');
    expect(da.title, 'Dead Air');
    expect(da.contentWarning, 'Contains a murder, stalking, and sudden shocks.');
    expect(da.shockLabel, 'Sudden shocks');
    expect(da.accuseQuestion, 'Who killed Kak Liza?');
    expect(da.silencedLine, 'Talk to my lawyer, Rina.');
    expect(da.accusation.killerId, 'jai');
    expect(da.accusation.badEndingBack, 'Go back to the studio');
    expect(da.accusation.weakEvidence.map((l) => l.text), contains('That won\'t hold up, Rina.'));
    expect(da.accent, const Color(0xFFE0B24A));
    expect(da.ambience, Sfx.city);
    expect(da.extraSpeakers['rina'], ('Rina', const Color(0xFFE8B4C8)));
    expect(da.extraSpeakers['kavitha'], ('Inspector Kavitha', const Color(0xFF6A8AB8)));
    expect(da.extraSpeakers['liza'], ('Kak Liza', const Color(0xFFD9A070)));
    expect(da.extraSpeakers['mat'], ('Pak Mat', const Color(0xFFA8B890)));
    expect(da.extraSpeakers['caller'], ('Caller', const Color(0xFFB8B8B8)));
    expect(da.suspects.map((s) => s.id), suspectIds);
  });

  test('chapter time labels', () {
    expect(da.chapters.take(3).map((c) => c.timeLabel), [
      'Friday, 11:45 pm · On air',
      'Saturday · The morning after',
      'Monday · Kak Liza',
    ]);
  });

  test('p4 grid has exactly one solution', () {
    final c = da.puzzles['p4_winners']!.config! as LogicGridConfig;
    expect(c.people.length, c.places.length);
    // The clues, as written: every cash prize went to a Rosli; Mei Ling
    // went to the concert; Ahmad won mid-year; Siti won after Nor.
    const month = {'RM 500 (Feb)': 2, 'RM 500 (May)': 5, 'RM 500 (Aug)': 8};
    bool fits(Map<String, String> s) =>
        s.entries.every((e) => !month.containsKey(e.value) || e.key.endsWith('_rosli')) &&
        s['mei_ling'] == 'Concert tickets' &&
        s['ahmad_rosli'] == 'RM 500 (May)' &&
        (month[s['siti_rosli']] ?? 0) > (month[s['nor_rosli']] ?? 99);
    final all = LogicGrid.solutionsFor(c, fits);
    expect(all, hasLength(1));
    expect(all.single, c.answer);
  });

  test('the call has the spec\'s events', () {
    final c = da.puzzles['p2_call']!.config! as CallTaggerConfig;
    expect(c.length, 41);
    expect([for (final e in c.events) (e.tag, e.at)], [('rain', 1.0), ('voice', 6.0), ('chime', 12.0), ('train', 14.5), ('knock', 22.0), ('drop', 41.0)]);
    expect(c.events.every((e) => e.tolerance == 1.0), isTrue);
    expect(c.events.firstWhere((e) => e.tag == 'voice').caption, contains('Rina… he\'s here.'));
  });

  test('decoys set no show flags', () {
    for (final decoy in [0, 1, 2]) {
      final r = play(decoy: decoy, until: 1);
      expect(r.progress.chapter, 1);
      expect(r.progress.flags.intersection(showFlags), isEmpty);
    }
  });

  test('stop arrives after Aina\'s call', () {
    final r = play(until: 2);
    expect(r.chatEntries('liza'), isEmpty);
    expect(r.progress.evidence, isNot(contains('e_stop_text')));
    final r2 = play();
    expect(r2.chatEntries('liza'), ['m:m_liza_stop']);
    expect(r2.message('m_liza_stop')!.text, 'stop');
    expect(r2.progress.evidence, contains('e_stop_text'));
  });

  test('chapters 1-3 can be played', () {
    final r = play(until: 3);
    expect(r.progress.chapter, 3);
    for (final e in ['e_call_tagged', 'e_dry_laundry', 'e_requests_book', 'e_accounts_gap', 'e_concert_trains', 'e_shahrul_record', 'e_contest_fraud', 'e_aina_alibi', 'e_stop_text']) {
      expect(r.progress.evidence, contains(e), reason: e);
    }
  });

  test('show answers set the show flags', () {
    expect(play(shows: [0, 0, 0], until: 3).progress.flags.intersection(showFlags), {'air_liza_2', 'air_liza_3'});
    expect(play(shows: [1, 1, 0], until: 3).progress.flags.intersection(showFlags), {'air_police_2', 'air_police_3'});
    expect(play(shows: [2, 1, 0], until: 3).progress.flags.intersection(showFlags), {'air_jai_2', 'air_police_3'});
  });

  test('no step decides a path', () {
    for (final ch in da.chapters) {
      for (final s in ch.steps) {
        if (s is ChoiceStep) expect(s.decidesPath, isFalse);
      }
    }
  });

  test('every suspect has three bad questions', () {
    for (final s in suspectIds) {
      final qs = da.phone!.questions.where((q) => q.contactId == s).toList();
      expect(qs.length, inInclusiveRange(4, 6), reason: s);
      expect(qs.where((q) => q.bad), hasLength(3), reason: s);
    }
  });

  // ── Chapters 4–6 and the endings ─────────────────────────────────────────

  test('all chapter time labels', () {
    expect(da.chapters.map((c) => c.timeLabel), [
      'Friday, 11:45 pm · On air',
      'Saturday · The morning after',
      'Monday · Kak Liza',
      'Wednesday · The last train',
      'Thursday, 3:30 am · Screened',
      'Friday, 11:45 pm · Dead air',
    ]);
  });

  test('accusation slots', () {
    final a = da.accusation;
    expect(a.accepted[AccuseSlot.motive], {'e_raya_card', 'e_contest_fraud'});
    expect(a.accepted[AccuseSlot.means], {'e_screened_call', 'e_liza_phone', 'e_recordings_match'});
    expect(a.accepted[AccuseSlot.opportunity], {'l_jai_arrival', 'e_another_night'});
    expect(a.accepted[AccuseSlot.ghost], {'e_another_night', 'e_recordings_match'});
  });

  test('full play with no hints rates Sharp-eyed Detective', () {
    final r = play();
    expect(r.step, isA<AccuseStep>());
    expect(r.progress.scaresSeen, containsAll(['s1_stop', 's2_footsteps', 's3_lights']));
    for (final e in proof.values) {
      expect(r.progress.evidence, contains(e), reason: e);
    }
    for (final MapEntry(key: slot, value: ids) in r.acceptedNow.entries) {
      expect(ids.every(r.progress.evidence.contains), isTrue, reason: slot.name);
    }
    expect(r.accuse('jai', proof), AccuseOutcome.solved);
    expect(r.progress.totalHints, 0);
    expect(detectiveRating(r.progress), 'Sharp-eyed Detective');
  });

  test('every on-air combination finishes', () {
    for (final a in [0, 1, 2]) {
      for (final b in [0, 1, 2]) {
        for (final c in [0, 1]) {
          for (final mic in [0, 1]) {
            for (final last in [0, 1, 2]) {
              final r = play(shows: [a, b, c], mic: mic, last: last);
              final why = '$a$b$c mic $mic last $last';
              expect(r.step, isA<AccuseStep>(), reason: why);
              expect(r.accuse('jai', proof), AccuseOutcome.solved, reason: why);
              final fixed = mic == 0 ? 'I\'ve done three thousand nights in that booth. She was going to take all of them.' : 'You were never supposed to be the one who worked it out.';
              expect(r.confessionNow.map((l) => l.text), contains(fixed), reason: why);
              expect(r.epilogueNow.last.text, lastLine, reason: why);
            }
          }
        }
      }
    }
  });

  test('the mic choice sets the confession flag', () {
    expect(play(mic: 0).progress.flags, contains('jai_mic'));
    expect(play(mic: 1).progress.flags, contains('rina_mic'));
    final step = da.chapters[4].steps.whereType<ChoiceStep>().single;
    expect(step.options.map((o) => o.text), ['Jai, you take the mic tonight.', 'No. I\'ll do it.']);
  });

  test('epilogue follows the last show', () {
    final a = da.accusation;
    expect(play(last: 0).epilogueNow, same(a.epilogueIf['air_liza']));
    expect(play(last: 1).epilogueNow, same(a.epilogueIf['air_police']));
    expect(play(last: 2).epilogueNow, same(a.epilogue));
    for (final e in [a.epilogue, ...a.epilogueIf.values]) {
      expect(e.last.text, lastLine);
    }
  });

  test('all week line only when Jai took every show', () {
    final step = da.chapters[5].steps.whereType<OnlyIf>().firstWhere((s) => s.step is DialogueStep && (s.step as DialogueStep).lines.any((l) => l.text == 'You let me take the calls. All week.'));
    expect(step.need.met(play(shows: [2, 2, 0]).progress), isTrue);
    expect(step.need.met(play(shows: [2, 1, 0]).progress), isFalse);
    expect(step.need.met(play(shows: [2, 2, 1]).progress), isFalse);
  });

  test('reload keeps the confession flag', () {
    final saved = play(mic: 0, until: 5).progress;
    expect(saved.flags, contains('jai_mic'));
    final again = play(from: CaseProgress.fromJson(jsonDecode(jsonEncode(saved.toJson())))!, mic: 1);
    expect(again.accuse('jai', proof), AccuseOutcome.solved);
    expect(again.confessionNow, same(da.accusation.confessionIf['jai_mic']));
  });

  test('reload at a show choice shows it again', () {
    final base = play(until: 1).progress;
    final at = StoryRunner(da, base);
    while (at.step is! ChoiceStep) {
      final s = at.step;
      if (s is DialogueStep) {
        at.advance();
      } else if (s is ExploreStep) {
        for (final g in s.goals) {
          if (da.puzzles.containsKey(g)) at.solvePuzzle(g);
        }
        for (final room in s.rooms) {
          at.enterRoom(room);
          for (final h in da.room(room).hotspots) {
            if (identical(at.step, s)) at.inspect(h.id);
          }
        }
      } else if (s is PuzzleStep) {
        at.solvePuzzle(s.puzzleId);
      } else {
        break;
      }
    }
    expect(at.step, isA<ChoiceStep>());
    final reloaded = StoryRunner(da, CaseProgress.fromJson(jsonDecode(jsonEncode(at.progress.toJson())))!);
    expect(reloaded.step, same(at.step));
  });

  test('wrong suspect plays the bad ending, then a retry succeeds', () {
    final r = play();
    expect(da.accusation.badEndingBack, 'Go back to the studio');
    expect(r.accuse('shahrul', proof), AccuseOutcome.badEnding);
    expect(r.finished, isFalse);
    expect(r.progress.wrongAccusations, 1);
    expect(r.step, isA<AccuseStep>());
    expect(r.accuse('jai', proof), AccuseOutcome.solved);
    expect(detectiveRating(r.progress), isNot('Sharp-eyed Detective'));
  });

  test('weak evidence only warns', () {
    final r = play();
    expect(r.accuse('jai', {...proof, AccuseSlot.motive: 'e_teh_tarik'}), AccuseOutcome.weakEvidence);
    expect(r.finished, isFalse);
  });

  test('the backup matches the aired call to 0:41', () {
    final aired = da.puzzles['p2_call']!.config! as CallTaggerConfig;
    final b = da.puzzles['p9_same_call']!.config! as CallTaggerConfig;
    expect(b.compareTo, same(aired));
    expect(b.length, 60);
    final early = [for (final e in b.events) if (e.at <= 41) (e.tag, e.at)];
    expect(early, [for (final e in aired.events) if (e.tag != 'drop') (e.tag, e.at)]);
    expect(b.events.where((e) => e.tag == 'drop'), isEmpty);
    final man = b.events.singleWhere((e) => e.tag == 'man');
    expect(man.at, 47);
    expect(man.caption, contains('Kak Liza, breathe. I\'m here.'));
  });

  test('optional evidence fills no slot', () {
    for (final ids in da.accusation.accepted.values) {
      expect(ids, isNot(contains('e_code_message')));
      expect(ids, isNot(contains('e_depot_tip')));
    }
    expect(play(shows: [0, 0, 1]).progress.evidence, contains('e_depot_tip'));
    expect(play(shows: [0, 0, 0]).progress.evidence, isNot(contains('e_depot_tip')));
  });

  test('jai is never tied to the Roslis before chapter 5', () {
    for (final (ch, l) in chapterLines()) {
      if (ch >= 4) continue;
      expect(l.text.contains('Rosli') && l.text.contains('Jai'), isFalse, reason: l.text);
    }
  });

  test('fixed lines', () {
    final texts = [for (final (_, l) in chapterLines()) l.text];
    expect(texts, contains('Rina… he\'s here.'));
    expect(da.chapters[2].steps.whereType<DialogueStep>().expand((d) => d.lines).map((l) => l.text).any((t) => t.contains('We\'ve asked the telco for the records. They take two weeks.')), isTrue);
  });

  // ── Fixes from the final review ──────────────────────────────────────────

  test('the spec\'s means and opportunity evidence is accepted there', () {
    final r = play();
    expect(r.accuse('jai', {...proof, AccuseSlot.means: 'e_recordings_match', AccuseSlot.opportunity: 'e_another_night'}), AccuseOutcome.solved);
    expect(r.progress.wrongAccusations, 0);
  });

  test('Jai\'s 10:30 claim is heard before chapter 5', () {
    final early = [for (final (ch, l) in chapterLines()) if (ch < 4) l];
    expect(early.any((l) => l.speaker == 'kavitha' && l.text.contains('half ten') && l.text.contains('edit suite')), isTrue);
  });

  test('the phone code is a year Aina could remember', () {
    final code = (da.puzzles['p11_phone']!.config! as CodeLockConfig).answer.join();
    final aina = da.suspects.firstWhere((s) => s.id == 'aina');
    expect(aina.role, contains('24'));
    expect(int.parse(code), greaterThanOrEqualTo(2008));
    final said = [for (final (_, l) in chapterLines()) l.text].where((t) => t.contains(code));
    expect(said, isNotEmpty);
    expect([for (final (_, l) in chapterLines()) l.text].any((t) => t.contains('1998')), isFalse);
  });

  test('the notebook code is letters, not numbers', () {
    final h = da.room('liza_flat').hotspots.firstWhere((h) => h.id == 'requests_book');
    expect(h.text, isNot(contains('numbers')));
    expect(h.text, contains('letters'));
  });

  test('nobody is quoted saying something they never said', () {
    final texts = [for (final (_, l) in chapterLines()) l.text];
    expect(texts.any((t) => t.contains('Kavitha said it rained')), isFalse);
  });

  test('Rina signed in after Jai', () {
    final m = da.puzzles['p10_signed_in']!.config! as MatchConfig;
    String label(String who) => m.right.firstWhere((r) => r.id == m.answer[who]).label;
    expect(label('jai'), startsWith('11:38 pm'));
    expect(label('rina'), startsWith('11:4'));
  });

  test('the balcony laundry fits a night-time balcony', () {
    final h = da.room('liza_balcony').hotspots.firstWhere((h) => h.id == 'laundry_line');
    expect(h.text, isNot(contains('sun')));
  });
}
