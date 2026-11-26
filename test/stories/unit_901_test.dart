import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/services/sound.dart' show Sfx;
import 'package:minigame/stories/cases/unit_901/unit_901_case.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/phone_data.dart';
import 'package:minigame/stories/engine/rating.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/cipher/cipher_logic.dart';
import 'package:minigame/stories/puzzles/log_reader/log_reader_logic.dart';
import 'package:minigame/stories/puzzles/logic_grid/logic_grid_logic.dart';
import 'package:minigame/stories/puzzles/match/match_logic.dart';
import 'package:minigame/stories/puzzles/present/present_logic.dart';
import 'package:minigame/stories/puzzles/room_search/room_search_game.dart';
import 'package:minigame/stories/puzzles/spot_diff/spot_diff_logic.dart';
import 'package:minigame/stories/puzzles/timetable/timetable_logic.dart';
import 'package:minigame/stories/story_registry.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'real_fonts.dart';

final StoryCase u9 = buildUnit901Case();

const List<String> suspectIds = ['zafran', 'mira', 'danish', 'teoh'];

/// Plays Unit 9-01 with the intended answers until the dinner choice (the
/// path-deciding one): every hotspot inspected, every good question asked,
/// every puzzle solved, and option [decoy] picked at each decoy choice.
StoryRunner playToDinner({int decoy = 0}) => play(decoy: decoy);

/// [playToDinner], then, with a [path] option, on through the dinner until
/// the accusation (or until chapter [until] starts).
StoryRunner play({int decoy = 0, int? path, int until = 99, CaseProgress? from}) {
  final r = StoryRunner(u9, from ?? CaseProgress());

  void phoneRound() {
    for (final c in r.contacts) {
      if (r.isClosed(c.id)) continue;
      for (final q in r.availableQuestions(c.id).where((q) => !q.bad).toList()) {
        r.ask(q.id);
      }
    }
  }

  for (var guard = 0; guard < 900 && !r.finished && r.progress.chapter < until; guard++) {
    switch (r.step) {
      case DialogueStep():
        r.advance();
      case ChoiceStep(:final decidesPath):
        if (decidesPath && path == null) return r;
        r
          ..choose(decidesPath ? path! : decoy)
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
            for (final h in u9.room(room).hotspots) {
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

/// Every line in chapters 1-4: dialogue, choice lines and their replies.
Iterable<Line> earlyLines() sync* {
  for (final ch in u9.chapters.take(4)) {
    for (final s in ch.steps) {
      final st = s is OnlyIf ? s.step : s;
      if (st is DialogueStep) yield* st.lines;
      if (st is ChoiceStep) {
        yield* st.lines;
        for (final o in st.options) {
          yield* o.reply;
        }
      }
    }
  }
}

/// Every line in every chapter, on both paths.
Iterable<Line> allLines() sync* {
  for (final ch in u9.chapters) {
    for (final s in ch.steps) {
      var st = s;
      while (st is OnlyIf) {
        st = st.step;
      }
      if (st is DialogueStep) yield* st.lines;
      if (st is ChoiceStep) {
        yield* st.lines;
        for (final o in st.options) {
          yield* o.reply;
        }
      }
    }
  }
  final a = u9.accusation;
  yield* a.confession;
  yield* a.epilogue;
  yield* a.weakEvidence;
  for (final ls in a.confessionIf.values) {
    yield* ls;
  }
  yield* a.badEnding ?? const [];
}

/// The path A answers: one accepted item per slot.
const Map<AccuseSlot, String> proofA = {
  AccuseSlot.motive: 'e_dashcam',
  AccuseSlot.means: 'e_wrench_slot',
  AccuseSlot.opportunity: 'e_stair_log',
  AccuseSlot.ghost: 'e_clip_doctored',
};
/// The path B answers.
const Map<AccuseSlot, String> proofB = {
  AccuseSlot.motive: 'e_dashcam',
  AccuseSlot.means: 'e_bandaged_hand',
  AccuseSlot.opportunity: 'l_zafran_alibi',
  AccuseSlot.ghost: 'e_retainer',
};
const Map<AccuseSlot, String> proofMira = {AccuseSlot.motive: 'e_mira_old_car', AccuseSlot.means: 'e_aleya_drawing'};

List<ChoiceStep> choices() => [
  for (final ch in u9.chapters)
    for (final s in ch.steps)
      if (s is ChoiceStep) s,
];

void main() {
  test('case is valid', () {
    expect(validateCase(u9), isEmpty);
  });

  test('registered after case 3', () {
    final ids = allCases.map((b) => b().id).toList();
    expect(ids[ids.indexOf('unit_901') - 1], 'night_train');
  });

  test('case 4 wording', () {
    expect(u9.id, 'unit_901');
    expect(u9.title, 'Unit 9-01');
    expect(u9.contentWarning, 'Contains murder, a stalker, the death penalty, and sudden shocks.');
    expect(u9.shockLabel, 'Sudden shocks');
    expect(u9.accuseQuestion, 'Who killed Hairul Nizam?');
    expect(u9.accusation.second!.question, 'Who framed you?');
    expect(u9.accusation.second!.culpritId, 'mira');
    expect(u9.accusation.killerId, 'zafran');
    expect(u9.silencedLine, 'Talk to my lawyer, Anis.');
    expect(u9.notebookOngoing, isNotEmpty);
    expect(u9.accent, const Color(0xFF6FB7A8));
    expect(u9.ambience, Sfx.city);
    expect(u9.extraSpeakers['anis'], ('Anis', const Color(0xFFE8A0A8)));
    expect(u9.extraSpeakers['tan'], ('Inspector Tan', const Color(0xFF5C7A99)));
    expect(u9.extraSpeakers['mum'], ('Mum', const Color(0xFFD9B38C)));
    expect(u9.extraSpeakers['rajan'], ('Encik Rajan', const Color(0xFFA8957A)));
    expect(u9.suspects.map((s) => s.id).toList(), suspectIds);
    expect(u9.accusation.badEndingBack, 'Go back to the meeting room');
    expect(u9.accusation.otherPathLine, 'There was another way that dinner could have gone.');
  });

  test('chapter time labels', () {
    expect(u9.chapters.take(4).map((c) => c.timeLabel).toList(), [
      'Friday, 6:30 pm · A life of my own',
      'Saturday · The morning after',
      'Monday · 7 days to the charge',
      'Tuesday · 6 days to the charge',
    ]);
  });

  test('chapters 5-7 are numbered on the two paths', () {
    final byId = {for (final c in u9.chapters) c.id: c};
    expect(u9.chapters.map((c) => c.id).toList(), ['u1', 'u2', 'u3', 'u4', 'u5a', 'u5b', 'u6', 'u7']);
    expect(byId['u5a']!.onlyIf!.flags, {'blamed_danish'});
    expect(byId['u5b']!.onlyIf!.flags, {'trusted_danish'});
    expect([for (final id in ['u5a', 'u5b', 'u6', 'u7']) byId[id]!.number], [5, 5, 6, 7]);
    expect(u9.chapterTotal, 7);
    expect(u9.chapters.last.steps.last, isA<AccuseStep>());
  });

  test('rooms, tools and darkness', () {
    const torch = {'unit_902', 'basement_b2', 'bin_room', 'zafran_car'};
    const ids = ['office', 'anis_flat', 'corridor_9', 'laundry', 'unit_902', 'basement_b2', 'guardhouse', 'mira_flat', 'mira_balcony', 'bin_room', 'zafran_car', 'restaurant', 'meeting_room'];
    expect(u9.rooms.map((r) => r.id).toSet(), ids.toSet());
    for (final id in ids) {
      final room = u9.room(id);
      expect(room.art, 'u9_$id', reason: id);
      if (torch.contains(id)) {
        expect(room.searchTool, SearchTool.torch, reason: id);
        expect(room.darkness, 0.82, reason: id);
      } else {
        expect(room.searchTool, SearchTool.lens, reason: id);
        expect(room.darkness, 0, reason: id);
      }
    }
    expect(u9.room('restaurant').hotspots, isEmpty);
    expect(u9.room('meeting_room').hotspots, isEmpty);
  });

  test('exits link the corridor, downstairs and the balcony', () {
    Set<String> to(String id) => {for (final x in u9.room(id).exits) x.toRoom};
    void link(String a, String b) {
      expect(to(a), contains(b), reason: '$a -> $b');
      expect(to(b), contains(a), reason: '$b -> $a');
    }

    for (final r in ['anis_flat', 'laundry', 'unit_902', 'mira_flat', 'guardhouse']) {
      link('corridor_9', r);
    }
    link('guardhouse', 'basement_b2');
    link('guardhouse', 'bin_room');
    link('mira_flat', 'mira_balcony');
  });

  test('the evidence named in the brief exists', () {
    const ids = [
      'e_parcel_note', 'e_teoh_log', 'e_cardigan_taken', 'e_clip_gone', 'e_burning_msg', //
      'e_shrine', 'e_file_cover', 'e_wrench_slot', 'e_brake_receipt', 'e_scheduled_msgs',
      'e_brakes_cut', 'e_bandaged_hand', 'e_moved_in', 'e_mira_back_905',
      'l_danish_asleep', 'l_mira_shift', 'l_teoh_saw', 'e_teoh_eyes', 'e_zafran_slip',
    ];
    final have = {for (final e in u9.evidence) e.id};
    expect(have, containsAll(ids));
    for (final e in u9.evidence) {
      expect(e.id, matches(RegExp(r'^(e|l)_')), reason: e.id);
      expect(e.kind == EvidenceKind.lie, e.id.startsWith('l_'), reason: e.id);
    }
  });

  test('the wrench slip only comes from a ch4 zafran question', () {
    final qs = u9.phone!.questions.where((q) => q.gives.contains('e_zafran_slip')).toList();
    expect(qs, hasLength(1));
    expect(qs.single.contactId, 'zafran');
    expect(qs.single.bad, isFalse);
    expect(qs.single.need.chapter, 3);
    expect(qs.single.reply.map((l) => l.text).join(' ').toLowerCase(), contains('wrench'));
    for (final r in u9.rooms) {
      expect(r.hotspots.where((h) => h.evidenceId == 'e_zafran_slip'), isEmpty);
    }
    for (final p in u9.puzzles.values) {
      expect(p.rewards, isNot(contains('e_zafran_slip')));
    }
  });

  test('every puzzle has three hints and the ch1-4 puzzles are all here', () {
    expect(u9.puzzles.keys, containsAll(['p1_pitch', 'p2_case_against', 'p3_midnight', 'p4_unit902', 'p5_lot117', 'p6_three_lies', 'p7_teoh_book']));
    expect(u9.puzzles.keys, containsAll(['p8a_clip', 'p9a_wifi', 'p10_drawing', 'p11_three_cars', 'p12_stair_cards', 'p13_zafran_night']));
    for (final p in u9.puzzles.values) {
      expect(p.hints, hasLength(3), reason: p.id);
    }
  });

  test('p1 matches three pairs', () {
    final p = u9.puzzles['p1_pitch']!;
    expect(p.type, PuzzleType.match);
    final c = p.config! as MatchConfig;
    expect(c.left, hasLength(3));
    expect(c.right, hasLength(3));
    expect(c.answer, hasLength(3));
  });

  test('p2 breaks the prints with the parcel notification', () {
    final p = u9.puzzles['p2_case_against']!;
    expect(p.type, PuzzleType.present);
    final c = p.config! as PresentConfig;
    expect(c.statements, hasLength(5));
    expect([for (final s in c.statements) if (s.contradictedBy != null) s.contradictedBy], ['e_parcel_note']);
    expect(c.needed, 1);
  });

  test('p3 grid has exactly one solution', () {
    final c = u9.puzzles['p3_midnight']!.config! as LogicGridConfig;
    expect(c.people, hasLength(5));
    expect(c.places, hasLength(5));
    expect(c.answer, {
      'anis': 'Asleep at home',
      'danish': 'Streaming',
      'mira': 'At the hospital',
      'teoh': 'At his door, 12:10',
      'zafran': 'Condo gym till 12:15',
    });
    // The clues, as written: Mira was out, and not at the gym; Zafran never
    // left the building but wasn't in his flat; the laundry door woke Teoh,
    // who has never streamed anything; Friday is Danish's stream night, so
    // he wasn't asleep; you were.
    const out = {'At the hospital', 'Condo gym till 12:15'};
    bool fits(Map<String, String> s) =>
        out.contains(s['mira']) &&
        s['mira'] != 'Condo gym till 12:15' &&
        s['zafran'] == 'Condo gym till 12:15' &&
        !{'Asleep at home', 'Streaming'}.contains(s['teoh']) &&
        s['danish'] != 'Asleep at home' &&
        s['anis'] == 'Asleep at home';
    final all = LogicGrid.solutionsFor(c, fits);
    expect(all, hasLength(1));
    expect(all.single, c.answer);
  });

  test('p4 and p5 search by torch with six and five finds', () {
    final p4 = u9.puzzles['p4_unit902']!;
    final p5 = u9.puzzles['p5_lot117']!;
    final c4 = p4.config! as RoomSearchConfig;
    final c5 = p5.config! as RoomSearchConfig;
    expect(p4.type, PuzzleType.roomSearch);
    expect(p5.type, PuzzleType.roomSearch);
    expect(c4.roomId, 'unit_902');
    expect(c5.roomId, 'basement_b2');
    expect(c4.targets, hasLength(6));
    expect(c5.targets, hasLength(5));
    for (final c in [c4, c5]) {
      expect(u9.room(c.roomId).searchTool, SearchTool.torch);
      expect(u9.room(c.roomId).hotspots.map((h) => h.id).toSet(), containsAll(c.targets));
    }
    expect(p4.rewards, containsAll(['e_shrine', 'e_file_cover', 'e_wrench_slot', 'e_brake_receipt', 'e_scheduled_msgs']));
    expect(p5.rewards, contains('e_brakes_cut'));
  });

  test('p6 catches three lies', () {
    final c = u9.puzzles['p6_three_lies']!.config! as PresentConfig;
    final lies = {for (final s in c.statements) if (s.contradictedBy != null) s.speaker: s.contradictedBy};
    expect(lies.keys.toSet(), {'danish', 'mira', 'teoh'});
    expect(c.needed, 3);
    expect(u9.puzzles['p6_three_lies']!.rewards, containsAll(['l_danish_asleep', 'l_mira_shift', 'l_teoh_saw']));
  });

  test('p7 flags three entries in teoh\'s book', () {
    final p = u9.puzzles['p7_teoh_book']!;
    expect(p.type, PuzzleType.logReader);
    final c = p.config! as LogReaderConfig;
    final flagged = [for (final e in c.entries) if (e.suspicious) e];
    expect(flagged, hasLength(3));
    expect(flagged.where((e) => e.text.contains('Danish')), hasLength(1));
    expect(p.rewards, contains('e_teoh_eyes'));
  });

  test('the shocks: the dead man\'s text, the footsteps, and the note', () {
    final s = u9.scares['s1_dead_text']!;
    expect(s.kind, ScareKind.phoneBuzz);
    expect(s.quietText, 'Your phone buzzes. A text from Hairul\'s number: "You know what you did."');
    for (final sc in u9.scares.values) {
      expect(sc.quietText, isNotEmpty);
      expect([ScareKind.phoneBuzz, ScareKind.footsteps, ScareKind.note], contains(sc.kind));
    }
    expect(u9.chapters[2].steps.whereType<ScareStep>().map((s) => s.scareId), ['s1_dead_text']);
    expect(u9.scares['s2_footsteps']!.kind, ScareKind.footsteps);
    final a = u9.scares['s3_note_a']!;
    expect(a.kind, ScareKind.note);
    expect(a.caption, "It's Danish. Trust me. Let it go.");
    // Shock 3 on path A is wrapped so it only plays with blamed_danish.
    final u6 = u9.chapters.firstWhere((c) => c.id == 'u6');
    final wrapped = [for (final s in u6.steps) if (s is OnlyIf && s.step is ScareStep) s];
    expect(wrapped.where((s) => (s.step as ScareStep).scareId == 's3_note_a').single.need.flags, {'blamed_danish'});
    final b = u9.scares['s3_note_b']!;
    expect(b.kind, ScareKind.note);
    expect(b.caption, "You'll be fine. I've made sure. Stop digging.");
    expect(wrapped.where((s) => (s.step as ScareStep).scareId == 's3_note_b').single.need.flags, {'trusted_danish'});
    // The footsteps play on both paths, once each, in chapter 5.
    for (final id in ['u5a', 'u5b']) {
      final ch = u9.chapters.firstWhere((c) => c.id == id);
      expect(ch.steps.whereType<ScareStep>().map((s) => s.scareId), ['s2_footsteps'], reason: id);
    }
  });

  test('the choices: three decoys, then the dinner', () {
    final cs = choices();
    expect(cs, hasLength(4));
    expect([for (final c in cs) for (final o in c.options) o.text], [
      "I'm fine, Ma.",
      'Honestly? I\'m tired.',
      'I want a lawyer.',
      'Ask me anything.',
      'Thanks.',
      'Why are you helping me?',
      'I think it\'s Danish. He lied about being asleep.',
      "Not Danish. He's a kid. He's trying to help me.",
    ]);
    expect([for (final c in cs) for (final o in c.options) o.flag], ['mum_fine', 'mum_tired', 'tan_lawyer', 'tan_ask', 'danish_thanks', 'danish_why', 'blamed_danish', 'trusted_danish']);
    expect([for (final c in cs) c.decidesPath], [false, false, false, true]);
    final dinner = cs.last;
    expect(dinner.replayLabel, 'Replay from the dinner');
    expect(u9.chapters[3].steps.last, same(dinner));
    for (final o in dinner.options) {
      expect(o.reply.where((l) => l.speaker == 'zafran' && l.text == "Then we'll prove it."), hasLength(1));
    }
  });

  test('tan says the fixed line and never names the weapon', () {
    final tan = [
      ...allLines().where((l) => l.speaker == 'tan'),
      for (final q in u9.phone!.questions) if (q.contactId == 'tan') ...q.reply,
      for (final m in u9.phone!.messages) if (m.contactId == 'tan') Line(m.text, speaker: 'tan'),
    ];
    expect(tan.where((l) => l.text == 'Something heavy. We haven\'t released what.'), hasLength(1));
    for (final l in tan) {
      expect(l.text.toLowerCase(), isNot(contains('wrench')), reason: l.text);
    }
  });

  test('decoys don\'t set path flags', () {
    for (final decoy in [0, 1]) {
      final r = playToDinner(decoy: decoy);
      expect(r.progress.flags, isNot(contains('blamed_danish')));
      expect(r.progress.flags, isNot(contains('trusted_danish')));
      expect(r.progress.flags, hasLength(3));
    }
  });

  test('chapters 1-4 can be played', () {
    for (final decoy in [0, 1]) {
      final r = playToDinner(decoy: decoy);
      expect(r.step is ChoiceStep && (r.step as ChoiceStep).decidesPath, isTrue);
      expect(r.progress.chapter, 3);
      expect(r.progress.evidence, containsAll(['e_parcel_note', 'e_brakes_cut', 'e_teoh_eyes', 'e_zafran_slip', 'l_mira_shift']));
    }
  });

  test('both dinner answers lead to their chapter 5 with the restored stream', () {
    for (final (i, ch5) in [(0, 'u5a'), (1, 'u5b')]) {
      final r = playToDinner();
      r
        ..choose(i)
        ..advance();
      expect(r.chapter.id, ch5);
      expect(r.chapterNumber, 5);
      expect(r.progress.evidence, contains('e_restored_stream'));
      expect(r.chatEntries('danish'), contains('m:m_dan_stream'));
    }
  });

  test('the phone: kinds and when each contact appears', () {
    final ph = u9.phone!;
    final kinds = {for (final c in ph.contacts) c.id: c.kind};
    expect(kinds, {
      'mum': ContactKind.friendly,
      'zafran': ContactKind.friendly,
      'tan': ContactKind.friendly,
      'danish': ContactKind.suspect,
      'mira': ContactKind.suspect,
      'teoh': ContactKind.suspect,
      'residents': ContactKind.threat,
    });
    Contact c(String id) => ph.contacts.firstWhere((x) => x.id == id);
    for (final id in ['mum', 'zafran', 'residents']) {
      expect(c(id).appears.chapter, 0, reason: id);
    }
    for (final id in ['tan', 'danish', 'mira', 'teoh']) {
      expect(c(id).appears.chapter, 1, reason: id);
    }
    expect(ph.questions.where((q) => q.contactId == 'residents'), isEmpty);
    expect(ph.messages.where((m) => m.contactId == 'residents'), isNotEmpty);
  });

  test('every suspect has three bad questions', () {
    for (final s in suspectIds) {
      final qs = u9.phone!.questions.where((q) => q.contactId == s).toList();
      expect(qs.length, inInclusiveRange(4, 6), reason: s);
      expect(qs.where((q) => q.bad), hasLength(3), reason: s);
    }
  });

  // ── Path A ───────────────────────────────────────────────────────────────

  test('case is valid (both paths)', () {
    expect(pathFlagSets(u9), [
      {'blamed_danish'},
      {'trusted_danish'},
    ]);
    expect(validateCase(u9), isEmpty);
  });

  test('chapter 5A, 6 and 7 wording', () {
    final byId = {for (final c in u9.chapters) c.id: c};
    expect(byId['u5a']!.timeLabel, 'Thursday · 4 days to the charge');
    expect(byId['u5b']!.timeLabel, 'Thursday · 4 days to the charge');
    expect(byId['u6']!.timeLabel, 'Saturday · 2 days to the charge');
    expect(byId['u7']!.timeLabel, 'Monday, 9:00 am · The charge');
    final tan = allLines().where((l) => l.speaker == 'tan').map((l) => l.text);
    expect(tan, contains("Then somebody planted it. And the evidence against you hasn't gone anywhere, Anis."));
    expect(byId['u7']!.steps.last, isA<AccuseStep>());
    expect(byId['u7']!.steps.whereType<DialogueStep>().every((d) => d.backdropRoom == 'meeting_room'), isTrue);
  });

  test('the final accusation follows the spec tables', () {
    final a = u9.accusation;
    expect(a.accepted[AccuseSlot.motive], {'e_dashcam', 'e_brakes_cut'});
    expect(a.accepted[AccuseSlot.means], {'e_wrench_slot', 'e_bandaged_hand', 'e_zafran_slip'});
    expect(a.accepted[AccuseSlot.opportunity], {'e_stair_log', 'l_zafran_alibi', 'e_restored_stream'});
    expect(a.acceptedIf['blamed_danish'], {
      AccuseSlot.ghost: {'e_clip_doctored', 'e_tip_office'},
    });
    expect(a.slotTitlesIf['blamed_danish']![AccuseSlot.ghost], 'Why frame Danish?');
    expect(a.second!.accepted, {
      AccuseSlot.motive: {'e_mira_old_car', 'e_burnt_page', 'e_page2_torn'},
      AccuseSlot.means: {'e_aleya_drawing', 'e_teoh_eyes', 'l_mira_shift'},
    });
    expect(a.confessionIf['blamed_danish'], isNotEmpty);
    expect(a.badEnding, isNotEmpty);
    // The alibi and the parcel clear you; no slot takes them.
    final slots = [...a.accepted.values, ...a.acceptedIf.values.expand((m) => m.values), ...a.second!.accepted.values];
    for (final id in ['e_anis_alibi', 'e_parcel_note']) {
      expect(u9.evidence.map((e) => e.id), contains(id));
      expect(slots.any((s) => s.contains(id)), isFalse, reason: id);
    }
  });

  test('p8a finds the doctored clip against the restored stream', () {
    final p = u9.puzzles['p8a_clip']!;
    expect(p.type, PuzzleType.spotDiff);
    final c = p.config! as SpotDiffConfig;
    expect(c.topLines, hasLength(c.bottomLines!.length));
    expect(c.differences.length, inInclusiveRange(3, 6));
    expect(p.rewards, ['e_clip_doctored']);
  });

  test('p9a flags MBP-ZI at 9:14', () {
    final p = u9.puzzles['p9a_wifi']!;
    expect(p.type, PuzzleType.logReader);
    final flagged = [for (final e in (p.config! as LogReaderConfig).entries) if (e.suspicious) e];
    expect(flagged, hasLength(3));
    expect(flagged.where((e) => e.time == '09:14' && e.text.contains('MBP-ZI')), hasLength(1));
    expect(p.rewards, ['e_tip_office']);
  });

  test('p10, p11 and p12 give the night of the murder', () {
    expect(u9.puzzles['p10_drawing']!.type, PuzzleType.jigsaw);
    expect(u9.puzzles['p10_drawing']!.rewards, ['e_aleya_drawing']);
    final p11 = u9.puzzles['p11_three_cars']!;
    expect(p11.type, PuzzleType.match);
    expect((p11.config! as MatchConfig).answer, hasLength(3));
    expect(p11.rewards, containsAll(['e_mira_old_car', 'e_page2_torn']));
    final p12 = u9.puzzles['p12_stair_cards']!;
    expect(p12.type, PuzzleType.logReader);
    final flagged = [for (final e in (p12.config! as LogReaderConfig).entries) if (e.suspicious) e];
    expect([for (final e in flagged) e.time], ['23:31', '23:33', '23:52', '23:54']);
    expect(flagged.every((e) => e.text.contains('9-07')), isTrue);
    expect(p12.rewards, contains('e_stair_log'));
  });

  test('p13 pairs exactly the three claims', () {
    final p = u9.puzzles['p13_zafran_night']!;
    expect(p.type, PuzzleType.timetable);
    final c = p.config! as TimetableConfig;
    expect(timetableProblems(c), isEmpty);
    expect(c.entries.where((e) => e.isFalse), hasLength(3));
    expect(c.accepted.keys.toSet(), {for (final e in c.entries) if (e.isFalse) e.id});
    for (final MapEntry(key: entry, value: proofs) in c.accepted.entries) {
      for (final proof in proofs) {
        expect(TimetablePuzzle(c).pair(entry, proof), PairResult.paired, reason: '$entry + $proof');
      }
    }
    for (final e in c.entries.where((e) => !e.isFalse)) {
      expect(TimetablePuzzle(c).pair(e.id, c.proofs.first.id), PairResult.fitsTimetable);
    }
    expect(p.rewards, ['l_zafran_alibi']);
    final h = [for (final r in u9.rooms) ...r.hotspots].where((h) => h.puzzleId == 'p13_zafran_night').single;
    expect(h.requires, 'e_dashcam');
  });

  test('the dashcam in zafran\'s car is path A only', () {
    final h = u9.room('zafran_car').hotspots.where((h) => h.evidenceId == 'e_dashcam' && (h.onlyIf?.flags.contains('blamed_danish') ?? false));
    expect(h, hasLength(1));
    for (final h in u9.room('bin_room').hotspots.where((h) => h.evidenceId != null)) {
      expect(h.onlyIf?.flags, {'blamed_danish'}, reason: h.id);
    }
  });

  test('full play-through, path A', () {
    final r = play(path: 0);
    expect(r.step, isA<AccuseStep>());
    expect(r.chapterNumber, 7);
    expect([for (final c in r.pastChapters) c.id], ['u1', 'u2', 'u3', 'u4', 'u5a', 'u6']);
    expect(r.progress.flags, contains('blamed_danish'));
    expect(r.progress.scaresSeen, containsAll(['s1_dead_text', 's2_footsteps', 's3_note_a']));
    expect(r.progress.evidence, containsAll(['e_anis_alibi', 'e_tip_office', 'e_hoodie_planted', 'l_zafran_alibi', 'e_burnt_page']));
    expect(r.slotTitleNow(AccuseSlot.ghost), 'Why frame Danish?');
    for (final e in [...proofA.values, ...proofMira.values]) {
      expect(r.progress.evidence, contains(e), reason: e);
    }
    expect(r.accuse('zafran', proofA, secondSuspect: 'mira', secondEvidence: proofMira), AccuseOutcome.solved);
    expect(r.finished, isTrue);
    expect(r.progress.totalHints, 0);
    expect(detectiveRating(r.progress), 'Sharp-eyed Detective');
    expect(r.progress.pathsSolved, {'blamed_danish'});
    expect(r.hasOtherPath, isTrue);
    expect(r.confessionNow, same(u9.accusation.confessionIf['blamed_danish']));
  });

  test('every accepted slot item is found on path A', () {
    final r = play(path: 0);
    for (final MapEntry(key: slot, value: ids) in <MapEntry<AccuseSlot, Set<String>>>[...r.acceptedNow.entries, ...u9.accusation.second!.accepted.entries]) {
      expect(ids.where(r.progress.evidence.contains), isNotEmpty, reason: slot.name);
    }
    // The B-only fourth slot items don't count on path A.
    expect(r.accuse('zafran', {...proofA, AccuseSlot.ghost: 'e_kopi_order'}, secondSuspect: 'mira', secondEvidence: proofMira), AccuseOutcome.weakEvidence);
  });

  test('path A hides B content', () {
    final r = play(path: 0, until: 7);
    expect(r.chapter.id, 'u7');
    for (final room in u9.rooms) {
      for (final h in room.hotspots) {
        if (h.onlyIf?.flags.contains('trusted_danish') ?? false) expect(r.hotspotShown(h), isFalse, reason: h.id);
        if (h.onlyIf?.flags.contains('blamed_danish') ?? false) expect(r.hotspotShown(h), isTrue, reason: h.id);
      }
    }
    expect(r.pastChapters.map((c) => c.id), isNot(contains('u5b')));
  });

  test('wrong framer on path A plays bad ending, retry solves', () {
    final r = play(path: 0);
    final flags = {...r.progress.flags};
    final evidence = {...r.progress.evidence};
    expect(r.accuse('zafran', proofA, secondSuspect: 'danish', secondEvidence: proofMira), AccuseOutcome.badEnding);
    expect(r.finished, isFalse);
    expect(r.progress.wrongAccusations, 1);
    expect(r.step, isA<AccuseStep>());
    expect(r.progress.flags, flags);
    expect(r.progress.evidence, evidence);
    expect(r.accuse('teoh', proofA, secondSuspect: 'mira', secondEvidence: proofMira), AccuseOutcome.badEnding);
    expect(r.accuse('zafran', proofA, secondSuspect: 'mira', secondEvidence: proofMira), AccuseOutcome.solved);
    expect(r.finished, isTrue);
    expect(detectiveRating(r.progress), isNot('Sharp-eyed Detective'));
  });

  testWidgets('mid-case save resumes on path A', (tester) async {
    await loadRealFonts();
    SharedPreferences.setMockInitialValues({});
    await setPhone(tester, const Size(390, 844));
    final played = play(path: 0, until: 4).progress;
    expect(played.chapter, 4);
    final ch = u9.chapters[4];
    expect(ch.id, 'u5a');
    final step = ch.steps.indexWhere((s) => s is ExploreStep && s.rooms.contains('bin_room'));
    expect(step, greaterThan(0));
    played
      ..step = step
      ..room = 'bin_room';
    final p = CaseProgress.fromJson(jsonDecode(jsonEncode(played.toJson())))!;
    final r = StoryRunner(u9, p);
    expect(r.chapter.id, 'u5a');
    expect(r.step, isA<ExploreStep>());
    expect(r.currentRoom, 'bin_room');
    for (final h in u9.room('bin_room').hotspots) {
      if (h.onlyIf != null) expect(r.hotspotShown(h), isTrue, reason: h.id);
    }
    await tester.pumpWidget(MaterialApp(home: CaseScreen(key: UniqueKey(), runner: r)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Chapter 5'), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.byKey(const Key('top_title'))).data, 'Bin room');
    await tester.pumpWidget(const SizedBox());
  });

  // ── Path B ───────────────────────────────────────────────────────────────

  test('p8b decodes the retainer', () {
    final p = u9.puzzles['p8b_retainer']!;
    expect(p.type, PuzzleType.cipher);
    final c = p.config! as CipherConfig;
    expect(c.plain, 'Client: ZI Ventures (Z. Idris), re: A. Raihana');
    expect(Cipher(c).secret, isNot(c.plain));
    expect(p.hints, hasLength(3));
    expect(p.rewards, ['e_retainer']);
  });

  test('p9b flags the courier to 9-07 on wednesday', () {
    final p = u9.puzzles['p9b_courier']!;
    expect(p.type, PuzzleType.logReader);
    final flagged = [for (final e in (p.config! as LogReaderConfig).entries) if (e.suspicious) e];
    expect(flagged, hasLength(3));
    expect(flagged.where((e) => e.time.startsWith('Wed') && e.text.contains('9-07')), isNotEmpty);
    expect(p.rewards, ['e_courier_907']);
  });

  test('the path B accusation', () {
    final a = u9.accusation;
    expect(a.acceptedIf['trusted_danish'], {
      AccuseSlot.ghost: {'e_retainer', 'e_courier_907'},
    });
    expect(a.slotTitlesIf['trusted_danish']![AccuseSlot.ghost], 'Why stay silent?');
    expect(a.confessionIf['trusted_danish'], isNotEmpty);
    expect(a.confessionIf['trusted_danish'], isNot(same(a.confessionIf['blamed_danish'])));
    final zafB = a.confessionIf['trusted_danish']!.where((l) => l.speaker == 'zafran').map((l) => l.text).join(' ');
    expect(zafB, contains("I paid for the best lawyer in KL. You'd have walked. I wasn't going to prison for a man who tried to kill you."));
  });

  test('the dashcam in zafran\'s car is found in 5B on path B', () {
    final hs = u9.room('zafran_car').hotspots.where((h) => h.evidenceId == 'e_dashcam' && (h.onlyIf?.flags.contains('trusted_danish') ?? false));
    expect(hs, hasLength(1));
    final u5b = u9.chapters.firstWhere((c) => c.id == 'u5b');
    expect(u5b.steps.whereType<ExploreStep>().where((s) => s.rooms.contains('zafran_car') && s.goals.contains('e_dashcam')), hasLength(1));
  });

  test('full play-through, path B', () {
    final r = play(path: 1);
    expect(r.step, isA<AccuseStep>());
    expect(r.chapterNumber, 7);
    expect([for (final c in r.pastChapters) c.id], ['u1', 'u2', 'u3', 'u4', 'u5b', 'u6']);
    expect(r.progress.flags, contains('trusted_danish'));
    expect(r.progress.scaresSeen, containsAll(['s1_dead_text', 's2_footsteps', 's3_note_b']));
    expect(r.progress.scaresSeen, isNot(contains('s3_note_a')));
    expect(r.progress.evidence, containsAll(['e_retainer', 'e_courier_907', 'e_dashcam', 'l_zafran_alibi', 'e_anis_alibi']));
    expect(r.progress.evidence, isNot(contains('e_clip_doctored')));
    expect(r.slotTitleNow(AccuseSlot.ghost), 'Why stay silent?');
    expect(r.accuse('zafran', proofA, secondSuspect: 'mira', secondEvidence: proofMira), AccuseOutcome.weakEvidence);
    final again = play(path: 1);
    expect(again.accuse('zafran', proofB, secondSuspect: 'mira', secondEvidence: proofMira), AccuseOutcome.solved);
    expect(again.progress.totalHints, 0);
    expect(detectiveRating(again.progress), 'Sharp-eyed Detective');
    expect(again.progress.pathsSolved, {'trusted_danish'});
    expect(again.confessionNow, same(u9.accusation.confessionIf['trusted_danish']));
    for (final MapEntry(key: slot, value: ids) in <MapEntry<AccuseSlot, Set<String>>>[...again.acceptedNow.entries, ...u9.accusation.second!.accepted.entries]) {
      expect(ids.where(again.progress.evidence.contains), isNotEmpty, reason: slot.name);
    }
  });

  test('path B hides A content', () {
    final r = play(path: 1, until: 7);
    expect(r.chapter.id, 'u7');
    for (final room in u9.rooms) {
      for (final h in room.hotspots) {
        if (h.onlyIf?.flags.contains('blamed_danish') ?? false) expect(r.hotspotShown(h), isFalse, reason: h.id);
        if (h.onlyIf?.flags.contains('trusted_danish') ?? false) expect(r.hotspotShown(h), isTrue, reason: h.id);
      }
    }
    expect(r.pastChapters.map((c) => c.id), isNot(contains('u5a')));
    for (final m in ['m_res_danish', 'm_zaf_danish', 'm_dan_free']) {
      expect([for (final c in u9.phone!.contacts) ...r.chatEntries(c.id)], isNot(contains('m:$m')), reason: m);
    }
  });

  test('replay from the dinner reaches the other path', () {
    final r = play(path: 0);
    expect(r.accuse('zafran', proofA, secondSuspect: 'mira', secondEvidence: proofMira), AccuseOutcome.solved);
    expect(r.hasOtherPath, isTrue);
    r.replayFromChoice();
    expect(r.finished, isFalse);
    expect(r.chapter.id, 'u4');
    expect(r.step is ChoiceStep && (r.step as ChoiceStep).decidesPath, isTrue);
    expect(r.progress.flags, isNot(contains('blamed_danish')));
    final b = play(path: 1, from: r.progress);
    expect(b.step, isA<AccuseStep>());
    expect(b.accuse('zafran', proofB, secondSuspect: 'mira', secondEvidence: proofMira), AccuseOutcome.solved);
    expect(b.progress.pathsSolved, {'blamed_danish', 'trusted_danish'});
    expect(b.hasOtherPath, isFalse);
    expect(b.progress.bestRating, 'Sharp-eyed Detective');
  });

  testWidgets('mid-case save resumes on path B', (tester) async {
    await loadRealFonts();
    SharedPreferences.setMockInitialValues({});
    await setPhone(tester, const Size(390, 844));
    final played = play(path: 1, until: 5).progress;
    expect(played.chapter, 5);
    final ch = u9.chapters[5];
    expect(ch.id, 'u5b');
    final step = ch.steps.indexWhere((s) => s is ExploreStep && s.rooms.contains('zafran_car'));
    expect(step, greaterThan(0));
    played
      ..step = step
      ..room = 'zafran_car';
    final p = CaseProgress.fromJson(jsonDecode(jsonEncode(played.toJson())))!;
    final r = StoryRunner(u9, p);
    expect(r.chapter.id, 'u5b');
    expect(r.step, isA<ExploreStep>());
    expect(r.currentRoom, 'zafran_car');
    for (final h in u9.room('zafran_car').hotspots) {
      final f = h.onlyIf?.flags ?? const {};
      if (f.contains('trusted_danish')) expect(r.hotspotShown(h), isTrue, reason: h.id);
      if (f.contains('blamed_danish')) expect(r.hotspotShown(h), isFalse, reason: h.id);
    }
    await tester.pumpWidget(MaterialApp(home: CaseScreen(key: UniqueKey(), runner: r)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Chapter 5'), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.byKey(const Key('top_title'))).data, "Zafran's car");
    await tester.pumpWidget(const SizedBox());
  });
}
