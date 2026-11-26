import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/services/sound.dart' show Sfx;
import 'package:minigame/stories/cases/night_train/night_train_case.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/phone_data.dart';
import 'package:minigame/stories/engine/rating.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/code_lock/code_lock_logic.dart';
import 'package:minigame/stories/puzzles/fingerprint/fingerprint_logic.dart';
import 'package:minigame/stories/puzzles/hide/hide_logic.dart';
import 'package:minigame/stories/puzzles/jigsaw/jigsaw_logic.dart';
import 'package:minigame/stories/puzzles/log_reader/log_reader_logic.dart';
import 'package:minigame/stories/puzzles/logic_grid/logic_grid_logic.dart';
import 'package:minigame/stories/puzzles/phone_unlock/phone_unlock_logic.dart';
import 'package:minigame/stories/puzzles/present/present_logic.dart';
import 'package:minigame/stories/puzzles/room_search/room_search_game.dart';
import 'package:minigame/stories/puzzles/sound_search/sound_search_logic.dart';
import 'package:minigame/stories/puzzles/timetable/timetable_logic.dart';
import 'package:minigame/stories/story_registry.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:minigame/stories/ui/exit_chips.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'real_fonts.dart';

final StoryCase nt = buildNightTrainCase();

const List<String> suspectIds = ['roslan', 'weijie', 'salmah', 'victor', 'nurul'];

/// The two winning routes through the dark Carriage B (P12), as
/// (time in seconds, spot to creep to). One follows Roslan up the top row
/// and waits in the toilet; the other hides low in the bottom row and lets
/// him walk back past.
const List<(double, String)> hideRouteTop = [(12, 'b01'), (13, 'b03'), (23, 'b05'), (34, 'toilet'), (61, 'vestibule'), (62, 'exit')];
const List<(double, String)> hideRouteBottom = [(0, 'b01'), (16, 'b02'), (17, 'b04'), (27, 'b06'), (72, 'rack'), (73, 'vestibule'), (74, 'exit')];

/// Runs [schedule] on the real hide config at 1/30 s ticks, the way the
/// hide logic tests do.
HideLogic runHide(List<(double, String)> schedule, {double until = 150}) {
  final logic = HideLogic(nightTrainHideConfig);
  var i = 0;
  const dt = 1 / 30;
  while (logic.time < until && logic.state == HideState.playing) {
    while (i < schedule.length && logic.time >= schedule[i].$1) {
      logic.moveTo(schedule[i].$2);
      i++;
    }
    logic.tick(dt);
  }
  return logic;
}

/// Plays The Night Train with the intended answers until chapter [until]
/// starts (or the accusation): every hotspot inspected, every good question
/// asked, every seized-phone item opened, every puzzle solved. With
/// [silenceEveryone], each suspect whose chat is open is pushed with bad
/// questions until they stop talking, as early as possible.
StoryRunner playNightTrain(int until, {bool silenceEveryone = false}) {
  final r = StoryRunner(nt, CaseProgress());
  final silencedOnce = <String>{};

  void phoneRound() {
    if (silenceEveryone) {
      for (final s in suspectIds) {
        if (silencedOnce.contains(s) || r.isClosed(s) || !r.contacts.any((c) => c.id == s)) continue;
        for (final q in r.availableQuestions(s).where((q) => q.bad).toList()) {
          if (r.ask(q.id).silenced) {
            silencedOnce.add(s);
            break;
          }
        }
      }
    }
    for (final c in r.contacts) {
      if (r.isClosed(c.id)) continue;
      for (final q in r.availableQuestions(c.id).where((q) => !q.bad).toList()) {
        r.ask(q.id);
      }
    }
    for (final ph in r.seizedPhones) {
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
        if (nt.puzzles[puzzleId]!.type == PuzzleType.hide) {
          // The hide scene is solved by its own logic, not skipped.
          expect(runHide(hideRouteTop).state, HideState.escaped);
        }
        r.solvePuzzle(puzzleId);
      case ExploreStep(:final goals, :final rooms):
        final step = r.step;
        for (var round = 0; round < 6 && identical(r.step, step); round++) {
          for (final room in rooms) {
            if (!identical(r.step, step)) break;
            r.enterRoom(room);
            for (final h in nt.room(room).hotspots) {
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
        break; // The runner unwraps these, so a walker never sees one.
    }
  }
  return r;
}

void main() {
  test('case is valid', () {
    expect(validateCase(nt), isEmpty);
  });

  test('registered after case 2', () {
    final ids = allCases.map((b) => b().id).toList();
    expect(ids.take(3), ['frangipani', 'penthouse', 'night_train']);
  });

  test('case 3 wording', () {
    expect(nt.id, 'night_train');
    expect(nt.contentWarning, 'Contains murder, a killer who hunts you, and sudden shocks.');
    expect(nt.shockLabel, 'Sudden shocks');
    expect(nt.accuseQuestion, 'Who killed Datuk Rahim Othman?');
    expect(nt.accuseSlotTitles[AccuseSlot.ghost], 'The Chain Explained');
    expect(nt.accent, const Color(0xFFD9A441));
    expect(nt.ambience, Sfx.trainRumble);
  });

  test('chapter time labels', () {
    expect(nt.chapters.map((c) => c.timeLabel).toList(), [
      '11:50 pm · Next stop: Ipoh, 1:30',
      '12:30 am · Next stop: Ipoh, 1:30',
      '1:10 am · Ipoh in 20 minutes',
      '1:35 am · Stopped at Ipoh',
      '2:55 am · Leaving Taiping',
      '3:20 am · Signal stop, lights out',
      '6:00 am · Padang Besar, the border',
    ]);
  });

  test('rooms, tools and darkness', () {
    const lit = {'dining_car', 'pantry', 'platform_padang_besar'};
    const dark = {'cabin_7', 'luggage_van', 'carriage_b'};
    for (final id in ['a_corridor', 'cabin_3', 'cabin_6', 'cabin_7', 'carriage_b', 'dining_car', 'pantry', 'staff_compartment', 'luggage_van', 'platform_padang_besar']) {
      final room = nt.room(id);
      expect(room.art, 'nt_$id', reason: id);
      if (lit.contains(id)) {
        expect(room.searchTool, SearchTool.lens, reason: id);
        expect(room.darkness, 0, reason: id);
      } else {
        expect(room.searchTool, SearchTool.torch, reason: id);
        expect(room.darkness, dark.contains(id) ? 0.9 : 0.82, reason: id);
      }
    }
  });

  test('exits follow the carriage order C, A, B, D', () {
    Set<String> to(String id) => {for (final x in nt.room(id).exits) x.toRoom};
    void link(String a, String b) {
      expect(to(a), contains(b), reason: '$a -> $b');
      expect(to(b), contains(a), reason: '$b -> $a');
    }

    link('dining_car', 'a_corridor');
    link('dining_car', 'pantry');
    for (final r in ['cabin_3', 'cabin_6', 'cabin_7', 'carriage_b']) {
      link('a_corridor', r);
    }
    link('carriage_b', 'staff_compartment');
    link('staff_compartment', 'luggage_van');
    expect(to('dining_car'), isNot(contains('carriage_b')));
  });

  test('suspects and speakers', () {
    expect(nt.suspects.map((s) => s.id).toList(), suspectIds);
    expect(nt.extraSpeakers.keys, containsAll(['meiling', 'wong', 'conductor']));
    expect(nt.extraSpeakers['meiling']!.$1, 'Inspector Tan');
    expect(nt.extraSpeakers['wong']!.$1, 'Dr. Wong');
  });

  test('p1 and p5 search the cabins with the right number of targets', () {
    final p1 = nt.puzzles['p1_cabin7']!;
    final c1 = p1.config! as RoomSearchConfig;
    expect(p1.type, PuzzleType.roomSearch);
    expect(c1.targets, hasLength(6));
    expect(nt.room(c1.roomId).searchTool, SearchTool.torch);
    final c5 = nt.puzzles['p5_cabin6']!.config! as RoomSearchConfig;
    expect(c5.targets, hasLength(5));
    for (final c in [c1, c5]) {
      final ids = nt.room(c.roomId).hotspots.map((h) => h.id).toSet();
      expect(ids, containsAll(c.targets));
    }
  });

  test('p2 briefcase code is the date on the photo', () {
    final lock = nt.puzzles['p2_briefcase']!.config! as CodeLockConfig;
    final photo = nt.room('cabin_7').hotspots.firstWhere((h) => h.id == 'wife_photo').text;
    final a = lock.answer.join();
    expect(photo, contains('${a.substring(0, 2)}·${a.substring(2)}'));
  });

  test('p3 tunnel grid has exactly one solution', () {
    final c = nt.puzzles['p3_tunnel']!.config! as LogicGridConfig;
    expect(c.people, hasLength(5));
    expect(c.places, hasLength(5));
    expect(c.answer, {
      'salmah': 'Dining car',
      'victor': 'Cabin 5',
      'nurul': 'Carriage A corridor',
      'weijie': 'Carriage B berth',
      'roslan': 'Ticket rounds in B',
    });
    // The clues, as written: the counter boy served Salmah; Victor was heard
    // typing in his cabin; Nurul never left Carriage A and has no cabin; Wei
    // Jie's neighbour heard him snoring in his berth. Roslan's place is left.
    bool fits(Map<String, String> s) =>
        s['salmah'] == 'Dining car' && s['victor'] == 'Cabin 5' && {'Cabin 5', 'Carriage A corridor'}.contains(s['nurul']) && s['weijie'] == 'Carriage B berth';
    final all = LogicGrid.solutionsFor(c, fits);
    expect(all, hasLength(1));
    expect(all.single, c.answer);
  });

  test('p4 catches wei jie with the order pad and victor with his notebook', () {
    final c = nt.puzzles['p4_lies']!.config! as PresentConfig;
    final lies = {for (final s in c.statements) if (s.contradictedBy != null) s.speaker: s.contradictedBy};
    expect(lies, {'weijie': 'e_order_pad', 'victor': 'e_victor_notebook'});
    expect(c.needed, 2);
  });

  test('p6 flags exactly the three Cabin 6 entries', () {
    final c = nt.puzzles['p6_doorlog']!.config! as LogReaderConfig;
    final flagged = [for (final e in c.entries) if (e.suspicious) e];
    expect(flagged, hasLength(3));
    expect(flagged.where((e) => e.time.startsWith('23:16') && e.text.contains('Cabin 6') && e.text.contains('STAFF-02')), hasLength(1));
    expect(flagged.where((e) => e.time.startsWith('23:20') && e.text.contains('Cabin 6') && e.text.contains('STAFF-02')), hasLength(1));
    expect(flagged.where((e) => e.text.contains('Cabin 6') && e.text.contains('check-in: none')), hasLength(1));
  });

  test('stamp rule and ticket stubs', () {
    expect(nt.ev('e_stamp_rule').description, 'Ticket stamps show the station where the ticket was punched.');
    expect(nt.ev('e_stamp_rule').kind, EvidenceKind.fact);
    final ch2 = nt.chapters[1].steps.whereType<DialogueStep>().expand((d) => d.lines);
    expect(
      ch2.where((l) => l.speaker == 'roslan' && l.text == "My punch stamps the code of the station we're at, so nobody can say they were checked when they weren't."),
      hasLength(1),
    );
    expect(nt.ev('e_stub_b14').description, allOf(contains('B14'), contains('RWG')));
    expect(nt.ev('e_stub_a5').description, allOf(contains('A5'), contains('TJM')));
    expect(nt.ev('e_ticket_b09').description, allOf(contains('B09'), contains('not punched')));
  });

  test('lies are lies about their suspect', () {
    for (final id in ['l_weijie_cabin', 'l_victor_judge', 'l_roslan_cabin6', 'l_roslan_card']) {
      final e = nt.ev(id);
      expect(e.kind, EvidenceKind.lie, reason: id);
      expect(e.about, hasLength(1), reason: id);
    }
    expect(nt.ev('l_roslan_cabin6').about, ['roslan']);
  });

  test('scares: lights out in ch1, the note in ch3', () {
    expect(nt.scares['s1_lights']!.kind, ScareKind.lightsOut);
    final note = nt.scares['s2_note']!;
    expect(note.kind, ScareKind.note);
    expect(note.caption, 'Get off at Ipoh, Inspector. Before it\'s you.');
    for (final s in nt.scares.values) {
      expect(s.quietText, isNotEmpty);
    }
    expect(nt.chapters[0].steps.whereType<ScareStep>().map((s) => s.scareId), ['s1_lights']);
    expect(nt.chapters[2].steps.whereType<ScareStep>().map((s) => s.scareId), ['s2_note']);
  });

  test('p7 follows the buzz to Nurul\'s phone in the dark van', () {
    final p7 = nt.puzzles['p7_van']!;
    expect(p7.type, PuzzleType.soundSearch);
    final c = p7.config! as SoundSearchConfig;
    expect(c.roomArt, nt.room('luggage_van').art);
    expect(c.sound, Sfx.phoneBuzz);
    expect(p7.rewards, contains('e_nurul_found'));
  });

  test('p8 unlocks nurul\'s phone: the draft, the deleted photo, filler', () {
    final p8 = nt.puzzles['p8_nurul_phone']!;
    expect(p8.type, PuzzleType.phoneUnlock);
    final lock = p8.config! as PhoneUnlockConfig;
    // N for Nurul, from the bottom left, as the tip says.
    expect(lock.pattern, [6, 3, 0, 4, 8, 5, 2]);
    expect(lock.tip, contains('bottom left'));
    final ph = nt.phone!.phones.singleWhere((p) => p.id == 'nurul_phone');
    expect(ph.owner, 'nurul');
    expect(ph.unlockPuzzleId, 'p8_nurul_phone');
    PhoneItem item(String e) => ph.items.singleWhere((i) => i.evidenceId == e);
    expect(item('e_unsent_draft').app, PhoneApp.messages);
    expect(item('e_unsent_draft').body, contains('It was the'));
    final photo = item('e_photo_1115');
    expect(photo.app, PhoneApp.deleted);
    expect(photo.time, '11:15 pm');
    expect(photo.body, contains('1:36 am'));
    expect(item('e_photo_deleted').app, PhoneApp.deleted);
    expect(ph.items.where((i) => i.evidenceId == null), hasLength(greaterThanOrEqualTo(3)));
  });

  test('p9 rebuilds the diary', () {
    final c = nt.puzzles['p9_diary']!.config! as JigsawConfig;
    final text = c.lines.join(' ');
    for (final bit in ['Same train, same date, every year.', 'This year, the inspector.', 'I know that face.', "Rosli's eyes."]) {
      expect(text, contains(bit));
    }
    expect(nt.puzzles['p9_diary']!.rewards, ['e_diary']);
  });

  test('p10 timetable pairs exactly the three false entries', () {
    final p10 = nt.puzzles['p10_timetable']!;
    expect(p10.type, PuzzleType.timetable);
    final c = p10.config! as TimetableConfig;
    expect(identical(c.rows, nightTrainTimetable), isTrue);
    expect(timetableProblems(c), isEmpty);
    final rows = {for (final r in c.rows) r.label: r.time};
    expect(rows['KL Sentral, departs'], '10:00 pm');
    expect(rows['Rawang, stopped'], '10:40–10:45 pm');
    expect(rows['Berkelah Tunnel'], '11:15–11:21 pm');
    expect(rows['Tanjung Malim, stopped'], '11:30–11:33 pm');
    expect(rows['Padang Besar, arrives'], '6:00 am');
    final falseOnes = {for (final e in c.entries) if (e.isFalse) e.text};
    expect(falseOnes, {'11:12 pm · seat B14 · punched', '11:18 pm · cabin A5 · punched', '11:25 pm · seat B09 · punched'});
    final trueOnes = c.entries.where((e) => !e.isFalse).toList();
    expect(trueOnes.length, inInclusiveRange(2, 3));
    String idOf(String text) => c.entries.firstWhere((e) => e.text == text).id;
    String proof(String label) => c.proofs.firstWhere((p) => p.label.startsWith(label)).id;
    expect(c.accepted, {
      idOf('11:12 pm · seat B14 · punched'): {proof("Salmah's stub"), 'rwg'},
      idOf('11:18 pm · cabin A5 · punched'): {proof("Victor's stub"), 'tjm'},
      idOf('11:25 pm · seat B09 · punched'): {proof("Wei Jie's ticket")},
    });
    final t = TimetablePuzzle(c);
    for (final e in trueOnes) {
      expect(t.pair(e.id, 'rwg'), PairResult.fitsTimetable);
    }
    for (final e in c.accepted.entries) {
      expect(t.pair(e.key, e.value.first), PairResult.paired);
    }
    expect(t.solved, isTrue);
    expect(p10.rewards, ['l_roslan_log']);
  });

  test('p11 exactly one candidate matches', () {
    final c = nt.puzzles['p11_door_print']!.config! as FingerprintConfig;
    expect(c.unknown, const PrintFeatures(PrintType.arch, scar: true, ridges: 11));
    expect(c.candidates.map((x) => x.id).toSet(), suspectIds.toSet());
    final matches = c.candidates.where((x) => x.f == c.unknown).toList();
    expect(matches.map((x) => x.id), ['roslan']);
    expect(c.answer, 'roslan');
    expect(nt.puzzles['p11_door_print']!.rewards, ['e_roslan_print']);
  });

  test('p12 hide has two winning routes', () {
    final c = nightTrainHideConfig;
    expect(hideProblems(c), isEmpty);
    expect(c.coneDeg, 60);
    expect(c.coneLength, 180);
    expect(c.moveTime, 0.8);
    final hiding = c.spots.where((s) => s.id != c.start && s.id != c.exit);
    expect(hiding.length, inInclusiveRange(8, 10));
    for (final s in c.spots) {
      expect(s.pos.dx.abs(), lessThanOrEqualTo(200), reason: s.id);
      expect(s.pos.dy.abs(), lessThanOrEqualTo(280), reason: s.id);
    }
    // The patrol loops: its last leg ends where it starts.
    expect(c.patrol.last.to, c.patrolStart);
    // The listen at the toilet door: three beats, facing back down the aisle.
    final toilet = c.spots.firstWhere((s) => s.id == 'toilet').pos;
    expect(c.patrol.where((p) => p.to.dx == toilet.dx && p.pause == 3), hasLength(1));
    expect(hideRouteTop, isNot(hideRouteBottom));
    for (final route in [hideRouteTop, hideRouteBottom]) {
      final l = runHide(route);
      expect(l.state, HideState.escaped, reason: '$route');
      expect(l.time, inInclusiveRange(60, 90), reason: '$route');
    }
    // Different ways through: the top row and the toilet, or the bottom row and the rack.
    expect(hideRouteTop.map((m) => m.$2), allOf(contains('toilet'), isNot(contains('rack'))));
    expect(hideRouteBottom.map((m) => m.$2), allOf(contains('rack'), isNot(contains('toilet'))));
    // Standing still in the hiding place is never caught.
    expect(runHide(const [], until: 200).state, HideState.playing);
    final p12 = nt.puzzles['p12_hide']!;
    expect(p12.type, PuzzleType.hide);
    expect(identical(p12.config, nightTrainHideConfig), isTrue);
    expect(p12.hints[0], 'Watch his torch, not him. Move only when the beam points away.');
    expect(p12.hints[1], "He stops at the toilet door and listens for three beats. Don't move then.");
    expect(p12.hints[2], allOf(contains('top row'), contains('toilet'), contains('D door'), contains('turns back')));
  });

  test('ch4-6 scares and messages', () {
    final fs = nt.scares['s3_footsteps']!;
    expect(fs.kind, ScareKind.footsteps);
    expect(fs.quietText, isNotEmpty);
    expect(nt.chapters[3].steps.whereType<ScareStep>().map((s) => s.scareId), ['s3_footsteps']);
    final m = {for (final x in nt.phone!.messages) x.id: x};
    expect(m['m_nurul_meet']!.contactId, 'nurul');
    expect(m['m_nurul_meet']!.text, "Inspector, I saw who went into Cabin 6. Not a passenger. Meet me at the pantry after Ipoh. Don't tell anyone.");
    expect(m['m_nurul_meet']!.need.chapter, 3);
    expect(m['m_wong_lifts']!.contactId, 'wong');
    expect(m['m_wong_lifts']!.text, "Send me the lifts. I'll talk you through the features.");
    // Dr. Wong writes before the print puzzle opens.
    final kit = nt.rooms.expand((r) => r.hotspots).firstWhere((h) => h.puzzleId == 'p11_door_print');
    expect(m['m_wong_lifts']!.need.done, contains(kit.requires));
  });

  test('roslan keeps no surname until his badge', () {
    final early = [
      for (final ch in nt.chapters.take(4))
        for (final s in ch.steps)
          if (s is DialogueStep) ...s.lines.map((l) => l.text),
      // Every room you can walk into in chapters 1-4.
      for (final ch in nt.chapters.take(4))
        for (final s in ch.steps)
          if (s is ExploreStep)
            for (final id in s.rooms)
              for (final h in nt.room(id).hotspots)
                if (h.requires == null || !{'p9_diary', 'p10_timetable', 'p11_door_print', 'p12_hide'}.contains(h.requires)) h.text,
    ];
    for (final t in early) {
      expect(t.contains('Roslan Hassan') || t.contains('bin Hassan') || t.contains('BIN HASSAN'), isFalse, reason: t);
    }
    expect(nt.suspects.first.name, 'Encik Roslan');
    expect(nt.ev('e_badge').description, contains('ROSLAN BIN HASSAN'));
  });

  test('the accusation follows the spec', () {
    final a = nt.accusation;
    expect(a.killerId, 'roslan');
    expect(a.accepted[AccuseSlot.motive], {'e_clipping', 'e_badge', 'e_diary', 'e_letters'});
    expect(a.accepted[AccuseSlot.means], {'e_staff02', 'e_door_entry', 'e_tea_cup', 'e_order_pad'});
    expect(a.accepted[AccuseSlot.opportunity], {'l_roslan_log', 'e_roslan_print', 'e_photo_1115'});
    expect(a.accepted[AccuseSlot.ghost], {'e_door_entry', 'e_wool', 'e_spare_jacket', 'e_staff02'});
    for (final ok in a.accepted.values) {
      expect(ok, isNot(contains('e_master_key')));
    }
    expect(nt.ev('e_master_key').name, isNotEmpty);
    for (final s in ['weijie', 'salmah', 'victor', 'nurul']) {
      expect(a.wrongSuspect[s], isNotEmpty, reason: s);
    }
    expect(a.confession.length, greaterThanOrEqualTo(6));
    expect(a.confession.map((l) => l.text).join(' '), allOf(contains('Rosli'), contains('Nurul')));
    final epi = a.epilogue.map((l) => l.text).join(' ');
    expect(epi, allOf(contains('Victor'), contains('Salmah'), contains('Nurul')));
  });

  test('chapters 1-3 can be played with the intended answers', () {
    final r = playNightTrain(3);
    expect(r.progress.chapter, 3);
    expect(r.progress.step, 0);
    expect(
      r.progress.evidence,
      containsAll([
        'e_chain', 'e_tea_cup', 'e_pill_bottle', 'e_connecting_door', 'e_wool', 'e_clipping', 'e_letters',
        'e_roslan_log', 'e_stamp_rule', 'e_stub_b14', 'e_stub_a5', 'e_ticket_b09', 'e_order_pad', 'e_victor_notebook',
        'e_tunnel_cleared', 'l_weijie_cabin', 'l_victor_judge',
        'e_bunk_made', 'e_booking_card', 'e_boot_print', 'e_door_print', 'e_brass_dust', 'e_door_entry',
        'e_prints_taken', 'l_roslan_cabin6', 'e_staff02', 'l_roslan_card',
      ]),
    );
    expect(r.progress.solved, containsAll(['p1_cabin7', 'p2_briefcase', 'p3_tunnel', 'p4_lies', 'p5_cabin6', 'p6_doorlog']));
    expect(r.progress.scaresSeen, containsAll(['s1_lights', 's2_note']));
    expect(r.progress.hintsUsed, isEmpty);
  });

  test('the phone: wong in ch1, five suspects in ch2, nurul closes', () {
    final setup = nt.phone!;
    Contact k(String id) => setup.contacts.firstWhere((c) => c.id == id);
    expect(k('wong').kind, ContactKind.friendly);
    expect(StoryRunner(nt, CaseProgress()).contacts.map((c) => c.id), ['wong']);
    final ch2 = StoryRunner(nt, CaseProgress()..chapter = 1).contacts.map((c) => c.id);
    expect(ch2, containsAll(suspectIds));
    for (final s in suspectIds) {
      expect(k(s).kind, ContactKind.suspect, reason: s);
    }
    expect(k('nurul').closedBy!.done, {'e_nurul_found'});
  });

  test('every suspect has a bad question', () {
    for (final s in suspectIds) {
      final qs = nt.phone!.questions.where((q) => q.contactId == s);
      expect(qs.length, inInclusiveRange(4, 6), reason: s);
      expect(qs.where((q) => q.bad), isNotEmpty, reason: s);
    }
  });

  test('no needed clue comes from a chat', () {
    final needed = <String>{
      for (final ch in nt.chapters)
        for (final s in ch.steps)
          if (s is ExploreStep) ...s.goals,
      for (final ok in nt.accusation.accepted.values) ...ok,
    };
    for (final q in nt.phone!.questions) {
      expect(q.gives.where(needed.contains), isEmpty, reason: q.id);
    }
  });

  const Map<AccuseSlot, String> proof = {
    AccuseSlot.motive: 'e_badge',
    AccuseSlot.means: 'e_staff02',
    AccuseSlot.opportunity: 'l_roslan_log',
    AccuseSlot.ghost: 'e_spare_jacket',
  };

  test('chapters 1-6 can be played with the intended answers', () {
    final r = playNightTrain(6);
    expect(r.progress.chapter, 6);
    expect(
      r.progress.evidence,
      containsAll([
        'e_pantry_note', 'e_nurul_found', 'e_unsent_draft', 'e_photo_1115', 'e_photo_deleted',
        'e_diary', 'e_spare_jacket', 'e_badge', 'e_master_key', 'l_roslan_log', 'e_roslan_print',
        'e_slipped_past', 'e_police_called',
      ]),
    );
    expect(r.progress.solved, containsAll(['p7_van', 'p8_nurul_phone', 'p9_diary', 'p10_timetable', 'p11_door_print', 'p12_hide']));
    expect(r.progress.scaresSeen, containsAll(['s1_lights', 's2_note', 's3_footsteps']));
    expect(r.progress.chatLog, containsAll(['m:m_nurul_meet', 'm:m_wong_lifts']));
  });

  test('full play-through reaches the good ending', () {
    final r = playNightTrain(99);
    expect(r.step, isA<AccuseStep>());
    expect(r.accuse('roslan', proof), AccuseOutcome.solved);
    expect(r.finished, isTrue);
    expect(r.progress.hintsUsed, isEmpty);
    expect(detectiveRating(r.progress), 'Sharp-eyed Detective');
  });

  test('wrong suspect and the master key fail', () {
    final r = playNightTrain(99);
    expect(r.accuse('weijie', proof), AccuseOutcome.wrongSuspect);
    expect(r.accuse('roslan', {...proof, AccuseSlot.opportunity: 'e_master_key'}), AccuseOutcome.weakEvidence);
    expect(r.progress.wrongAccusations, 2);
  });

  test('silencing every living suspect still reaches the ending', () {
    final r = playNightTrain(99, silenceEveryone: true);
    expect(r.step, isA<AccuseStep>());
    expect(r.progress.silencedCount, greaterThanOrEqualTo(4));
    for (final s in ['roslan', 'weijie', 'salmah', 'victor']) {
      expect(r.progress.patience.containsKey(s), isTrue, reason: s);
    }
    for (final g in [for (final ch in nt.chapters) for (final s in ch.steps) if (s is ExploreStep) ...s.goals]) {
      expect(r.isDone(g), isTrue, reason: g);
    }
    for (final slot in AccuseSlot.values) {
      expect(nt.accusation.accepted[slot]!.any(r.progress.evidence.contains), isTrue, reason: slot.name);
    }
    expect(r.accuse('roslan', proof), AccuseOutcome.solved);
    expect(r.finished, isTrue);
  });

  test('nurul closes when found', () {
    final r = playNightTrain(3);
    expect(r.isClosed('nurul'), isFalse);
    expect(r.chatEntries('nurul'), contains('m:m_nurul_meet'));
    final before = r.progress.silencedCount;
    r.progress.evidence.add('e_nurul_found');
    expect(r.isClosed('nurul'), isTrue);
    expect(r.availableQuestions('nurul'), isEmpty);
    expect(r.progress.silencedCount, before);
    final full = playNightTrain(4);
    expect(full.isClosed('nurul'), isTrue);
    expect(full.chatEntries('nurul'), contains('m:m_nurul_meet'));
  });

  testWidgets('mid-case save resumes', (tester) async {
    await loadRealFonts();
    SharedPreferences.setMockInitialValues({});
    await setPhone(tester, const Size(390, 844));
    final played = playNightTrain(3).progress;
    final step = nt.chapters[3].steps.indexWhere((s) => s is ExploreStep && s.rooms.contains('luggage_van'));
    expect(step, greaterThan(0));
    played
      ..step = step
      ..room = 'luggage_van';
    final p = CaseProgress.fromJson(jsonDecode(jsonEncode(played.toJson())))!;
    expect(p.chapter, 3);
    expect(p.room, 'luggage_van');
    final r = StoryRunner(nt, p);
    expect(r.step, isA<ExploreStep>());
    expect(r.currentRoom, 'luggage_van');
    await tester.pumpWidget(MaterialApp(home: CaseScreen(key: UniqueKey(), runner: r)));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.byKey(const Key('top_title'))).data, 'Luggage van');
    final bar = tester.getRect(find.byType(ExitChips));
    expect(bar.top, greaterThan(844 / 2));
    expect(bar.bottom, lessThanOrEqualTo(844 - 34));
    final chip = tester.getRect(find.byKey(const Key('exit_staff_compartment')));
    expect(bar.contains(chip.center), isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
