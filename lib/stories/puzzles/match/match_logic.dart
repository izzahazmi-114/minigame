/// A card in a matching puzzle. [art] names an optional drawing.
class MatchItem {
  const MatchItem(this.id, this.label, {this.detail = '', this.art});
  final String id;
  final String label;
  final String detail;
  final String? art;
}

/// Match each left item to one right item. A one-item left side makes a
/// "pick the right one" puzzle.
class MatchConfig {
  const MatchConfig({required this.left, required this.right, required this.answer, this.prompt = ''});
  final List<MatchItem> left;
  final List<MatchItem> right;

  /// left id → right id.
  final Map<String, String> answer;
  final String prompt;
}

class PairMatcher {
  PairMatcher(this.config);

  final MatchConfig config;

  /// left id → right id.
  final Map<String, String> pairs = {};

  /// Pairs [left] with [right]. A right item can belong to one left item.
  void pair(String left, String right) {
    pairs.removeWhere((_, r) => r == right);
    pairs[left] = right;
  }

  void unpair(String left) => pairs.remove(left);

  bool get complete => config.left.every((l) => pairs.containsKey(l.id));
  bool get correct => complete && config.answer.entries.every((e) => pairs[e.key] == e.value);

  /// Checks the pairs. When wrong, only the wrong ones are cleared.
  bool submit() {
    if (correct) return true;
    pairs.removeWhere((l, r) => config.answer[l] != r);
    return false;
  }
}
