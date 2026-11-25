import 'case_data.dart';
import 'phone_data.dart';
import '../puzzles/hide/hide_logic.dart';
import '../puzzles/timetable/timetable_logic.dart';

/// Finds mistakes in a case's data: missing ids, puzzles without three
/// hints, accusation evidence the player can never find. Empty means valid.
List<String> validateCase(StoryCase c) {
  final problems = <String>[];
  void dupes(String what, Iterable<String> ids) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) problems.add('Duplicate $what id "$id"');
    }
  }

  final roomIds = {for (final r in c.rooms) r.id};
  final evidenceIds = {for (final e in c.evidence) e.id};
  final puzzleIds = c.puzzles.keys.toSet();
  final scareIds = c.scares.keys.toSet();
  final suspectIds = {for (final s in c.suspects) s.id};
  dupes('room', c.rooms.map((r) => r.id));
  dupes('evidence', c.evidence.map((e) => e.id));
  dupes('suspect', c.suspects.map((s) => s.id));
  dupes('chapter', c.chapters.map((ch) => ch.id));
  dupes('hotspot', [for (final r in c.rooms) ...r.hotspots.map((h) => h.id)]);

  final awarded = <String>{};
  for (final r in c.rooms) {
    for (final h in r.hotspots) {
      final e = h.evidenceId;
      if (e != null) {
        if (evidenceIds.contains(e)) {
          awarded.add(e);
        } else {
          problems.add('Hotspot "${h.id}" gives unknown evidence "$e"');
        }
      }
      if (h.puzzleId != null && !puzzleIds.contains(h.puzzleId)) problems.add('Hotspot "${h.id}" opens unknown puzzle "${h.puzzleId}"');
      if (h.scareId != null && !scareIds.contains(h.scareId)) problems.add('Hotspot "${h.id}" plays unknown scare "${h.scareId}"');
      final req = h.requires;
      if (req != null && !evidenceIds.contains(req) && !puzzleIds.contains(req)) problems.add('Hotspot "${h.id}" requires unknown "$req"');
    }
    for (final x in r.exits) {
      if (!roomIds.contains(x.toRoom)) problems.add('Room "${r.id}" has an exit to unknown room "${x.toRoom}"');
    }
  }
  for (final p in c.puzzles.values) {
    if (p.hints.length != 3) problems.add('Puzzle "${p.id}" has ${p.hints.length} hints, needs 3');
    final cfg = p.config;
    if (p.type == PuzzleType.timetable && cfg is TimetableConfig) {
      for (final m in timetableProblems(cfg)) {
        problems.add('Puzzle "${p.id}": $m');
      }
    }
    if (p.type == PuzzleType.hide && cfg is HideConfig) {
      for (final m in hideProblems(cfg)) {
        problems.add('Puzzle "${p.id}": $m');
      }
    }
    for (final e in p.rewards) {
      if (evidenceIds.contains(e)) {
        awarded.add(e);
      } else {
        problems.add('Puzzle "${p.id}" rewards unknown evidence "$e"');
      }
    }
  }

  for (final ch in c.chapters) {
    for (final s in ch.steps) {
      switch (s) {
        case DialogueStep(:final backdropRoom):
          if (backdropRoom != null && !roomIds.contains(backdropRoom)) problems.add('Chapter "${ch.id}" dialogue uses unknown room "$backdropRoom"');
        case ExploreStep(:final rooms, :final startRoom, :final goals):
          for (final r in rooms) {
            if (!roomIds.contains(r)) problems.add('Chapter "${ch.id}" explores unknown room "$r"');
          }
          if (!rooms.contains(startRoom)) problems.add('Chapter "${ch.id}" starts in "$startRoom", which is not one of its rooms');
          for (final g in goals) {
            if (!evidenceIds.contains(g) && !puzzleIds.contains(g)) problems.add('Chapter "${ch.id}" has unknown goal "$g"');
          }
        case PuzzleStep(:final puzzleId):
          if (!puzzleIds.contains(puzzleId)) problems.add('Chapter "${ch.id}" uses unknown puzzle "$puzzleId"');
        case ScareStep(:final scareId):
          if (!scareIds.contains(scareId)) problems.add('Chapter "${ch.id}" uses unknown scare "$scareId"');
        case AccuseStep():
          break;
      }
    }
  }
  // The phone.
  final phone = c.phone;
  final chatGood = <String>{};
  final chatBad = <String>{};
  if (phone != null) {
    final contactIds = {for (final x in phone.contacts) x.id};
    final phoneIds = {for (final x in phone.phones) x.id};
    dupes('contact', phone.contacts.map((x) => x.id));
    dupes('question', phone.questions.map((x) => x.id));
    dupes('message', phone.messages.map((x) => x.id));
    dupes('phone item', [for (final ph in phone.phones) ...ph.items.map((i) => i.id)]);
    void need(String where, Need n) {
      for (final id in n.done) {
        if (!evidenceIds.contains(id) && !puzzleIds.contains(id)) problems.add('$where needs unknown "$id"');
      }
    }

    for (final x in phone.contacts) {
      need('Contact "${x.id}"', x.appears);
    }
    for (final q in phone.questions) {
      if (!contactIds.contains(q.contactId)) problems.add('Question "${q.id}" is for unknown contact "${q.contactId}"');
      need('Question "${q.id}"', q.need);
      for (final e in q.gives) {
        if (!evidenceIds.contains(e)) {
          problems.add('Question "${q.id}" gives unknown evidence "$e"');
        } else {
          (q.bad ? chatBad : chatGood).add(e);
        }
      }
      if (q.unlocksContact != null && !contactIds.contains(q.unlocksContact)) problems.add('Question "${q.id}" unlocks unknown contact "${q.unlocksContact}"');
      if (q.unlocksPhone != null && !phoneIds.contains(q.unlocksPhone)) problems.add('Question "${q.id}" unlocks unknown phone "${q.unlocksPhone}"');
    }
    for (final m in phone.messages) {
      if (!contactIds.contains(m.contactId)) problems.add('Message "${m.id}" is from unknown contact "${m.contactId}"');
      need('Message "${m.id}"', m.need);
      final a = m.attach;
      if (a != null) {
        if (evidenceIds.contains(a)) {
          awarded.add(a);
        } else {
          problems.add('Message "${m.id}" attaches unknown evidence "$a"');
        }
      }
    }
    for (final ph in phone.phones) {
      final u = ph.unlockPuzzleId;
      if (u != null && !puzzleIds.contains(u)) problems.add('Phone "${ph.id}" unlocks with unknown puzzle "$u"');
      for (final i in ph.items) {
        final e = i.evidenceId;
        if (e == null) continue;
        if (evidenceIds.contains(e)) {
          awarded.add(e);
        } else {
          problems.add('Phone item "${i.id}" gives unknown evidence "$e"');
        }
      }
    }
  }
  // Evidence from anywhere but a chat question.
  final elsewhere = {...awarded};
  awarded
    ..addAll(chatGood)
    ..addAll(chatBad);

  // No dead ends: anything the case needs that only a chat can give must be
  // given by a good question (bad ones can silence the suspect first).
  final needed = <String>{
    for (final ch in c.chapters)
      for (final s in ch.steps)
        if (s is ExploreStep) ...s.goals.where(evidenceIds.contains),
  };
  for (final slot in AccuseSlot.values) {
    final ok = c.accusation.accepted[slot] ?? const {};
    if (ok.isNotEmpty && ok.every((e) => !elsewhere.contains(e))) needed.addAll(ok);
  }
  for (final e in needed) {
    if (!elsewhere.contains(e) && chatBad.contains(e) && !chatGood.contains(e)) {
      problems.add('Evidence "$e" is needed but only a bad question gives it');
    }
  }

  // A contact who closes must give every needed clue before they do.
  if (phone != null) {
    final closers = {for (final x in phone.contacts) if (x.closedBy != null) x.id: x.closedBy!};
    for (final q in phone.questions) {
      final closed = closers[q.contactId];
      if (closed == null || !q.gives.any(needed.contains)) continue;
      final before = q.need.chapter < closed.chapter || !closed.done.every(q.need.done.contains);
      if (!before) problems.add('${q.id}: needed clue only after ${q.contactId} closes');
    }
  }

  final last = c.chapters.isEmpty || c.chapters.last.steps.isEmpty ? null : c.chapters.last.steps.last;
  if (last is! AccuseStep) problems.add('The last step of the case must be the accusation');

  final a = c.accusation;
  if (!suspectIds.contains(a.killerId)) problems.add('Unknown killer "${a.killerId}"');
  for (final slot in AccuseSlot.values) {
    final ok = a.accepted[slot] ?? const {};
    if (ok.isEmpty) problems.add('Accusation slot ${slot.name} has no evidence');
    for (final e in ok) {
      if (!awarded.contains(e)) problems.add('Accusation evidence "$e" (${slot.name}) can never be found');
    }
  }
  return problems;
}
