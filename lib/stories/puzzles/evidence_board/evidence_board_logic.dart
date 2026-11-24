/// A card pinned to the board: a clue, a person or a company.
class BoardCard {
  const BoardCard(this.id, this.label, {this.detail = ''});
  final String id;
  final String label;
  final String detail;
}

class EvidenceBoardConfig {
  const EvidenceBoardConfig({required this.clues, required this.targets, required this.links});
  final List<BoardCard> clues;
  final List<BoardCard> targets;

  /// The right answer: clue id → target id. Every clue has one.
  final Map<String, String> links;
}

/// Pin string from each clue to who (or what) it points to.
class EvidenceBoard {
  EvidenceBoard(this.config);

  final EvidenceBoardConfig config;

  /// Strings on the board: clue id → target id.
  final Map<String, String> links = {};

  void link(String clue, String target) => links[clue] = target;
  void unlink(String clue) => links.remove(clue);

  bool get correct => config.clues.every((c) => links[c.id] == config.links[c.id]);

  /// Checks the board. When wrong, the wrong strings come down.
  bool submit() {
    if (correct) return true;
    links.removeWhere((c, t) => config.links[c] != t);
    return false;
  }
}
