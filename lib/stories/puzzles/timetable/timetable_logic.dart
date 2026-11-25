/// One line of the real timetable.
class TimetableRow {
  const TimetableRow({required this.id, required this.label, required this.time});
  final String id, label, time;
}

/// A claim (e.g. a punched-ticket time). False ones can be disproved.
class TimetableEntry {
  const TimetableEntry({required this.id, required this.text, this.isFalse = false});
  final String id, text;
  final bool isFalse;
}

/// A piece of evidence the player can use to disprove an entry.
class TimetableProof {
  const TimetableProof({required this.id, required this.label});
  final String id, label;
}

class TimetableConfig {
  const TimetableConfig({required this.rows, required this.entries, required this.proofs, required this.accepted});
  final List<TimetableRow> rows;
  final List<TimetableEntry> entries;
  final List<TimetableProof> proofs;

  /// For each false entry id, the proof ids (a proof id or a row id) that disprove it.
  final Map<String, Set<String>> accepted;
}

enum PairResult { paired, fitsTimetable, wrongProof, alreadyPaired }

class TimetablePuzzle {
  TimetablePuzzle(this.config);
  final TimetableConfig config;
  final Set<String> _paired = {};

  Set<String> get paired => Set.unmodifiable(_paired);

  bool get solved => config.entries.where((e) => e.isFalse).every((e) => _paired.contains(e.id));

  PairResult pair(String entryId, String proofId) {
    final entry = config.entries.where((e) => e.id == entryId).firstOrNull;
    if (entry == null) return PairResult.wrongProof;
    if (!entry.isFalse) return PairResult.fitsTimetable;
    if (_paired.contains(entryId)) return PairResult.alreadyPaired;
    if (!(config.accepted[entryId]?.contains(proofId) ?? false)) return PairResult.wrongProof;
    _paired.add(entryId);
    return PairResult.paired;
  }
}

/// Mistakes in [c]; empty means valid.
List<String> timetableProblems(TimetableConfig c) {
  final problems = <String>[];
  final falseIds = {for (final e in c.entries) if (e.isFalse) e.id};
  final known = {for (final r in c.rows) r.id, for (final p in c.proofs) p.id};
  for (final e in c.accepted.entries) {
    if (!falseIds.contains(e.key)) problems.add('Accepted key "${e.key}" is not a false entry');
    for (final id in e.value) {
      if (!known.contains(id)) problems.add('Entry "${e.key}" accepts unknown id "$id"');
    }
  }
  for (final id in falseIds) {
    if (c.accepted[id]?.isEmpty ?? true) problems.add('False entry "$id" has no accepted proof');
  }
  return problems;
}
