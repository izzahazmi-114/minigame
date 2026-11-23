class LogicGridConfig {
  const LogicGridConfig({required this.people, required this.places, required this.clues, required this.answer, this.labels = const {}});

  /// Suspect ids (rows).
  final List<String> people;

  /// Place names (columns). Each person was in exactly one place.
  final List<String> places;
  final List<String> clues;

  /// person → place.
  final Map<String, String> answer;

  /// Display names for people ids.
  final Map<String, String> labels;
}

enum CellMark { empty, no, yes }

/// A who-was-where grid. Mark ✗ to rule out, ✓ to place someone.
class LogicGrid {
  LogicGrid(this.config);

  final LogicGridConfig config;
  final Map<(String, String), CellMark> _cells = {};

  CellMark at(String person, String place) => _cells[(person, place)] ?? CellMark.empty;

  void mark(String person, String place, CellMark m) => _cells[(person, place)] = m;

  /// Empty → ✗ → ✓ → empty.
  CellMark cycle(String person, String place) {
    final next = CellMark.values[(at(person, place).index + 1) % CellMark.values.length];
    mark(person, place, next);
    return next;
  }

  /// The place each person has exactly one ✓ in, or null.
  String? placeOf(String person) {
    final yes = [for (final pl in config.places) if (at(person, pl) == CellMark.yes) pl];
    return yes.length == 1 ? yes.first : null;
  }

  /// Every person has exactly one ✓.
  bool get complete => config.people.every((p) => placeOf(p) != null);

  bool get solved => config.people.every((p) => placeOf(p) == config.answer[p]);

  /// Every one-place-each arrangement that [fitsClues] accepts. Used by
  /// tests to prove a grid has exactly one answer.
  static List<Map<String, String>> solutionsFor(LogicGridConfig c, bool Function(Map<String, String>) fitsClues) {
    final out = <Map<String, String>>[];
    void go(int i, Map<String, String> sofar, Set<String> used) {
      if (i == c.people.length) {
        if (fitsClues(sofar)) out.add(Map.of(sofar));
        return;
      }
      for (final pl in c.places) {
        if (used.contains(pl)) continue;
        sofar[c.people[i]] = pl;
        used.add(pl);
        go(i + 1, sofar, used);
        used.remove(pl);
        sofar.remove(c.people[i]);
      }
    }

    go(0, {}, {});
    return out;
  }
}
