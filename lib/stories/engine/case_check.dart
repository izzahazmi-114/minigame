import 'case_data.dart';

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
