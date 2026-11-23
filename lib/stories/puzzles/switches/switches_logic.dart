/// One circuit on a fuse board and the switch positions it needs
/// (switch index → on?).
class SwitchRule {
  const SwitchRule(this.circuit, this.needs);
  final String circuit;
  final Map<int, bool> needs;

  /// How the label on the board reads, for example "KITCHEN: 1 up, 2 down".
  String describe(List<String> labels) =>
      '${circuit.toUpperCase()}: ${needs.entries.map((e) => '${labels[e.key]} ${e.value ? 'up' : 'down'}').join(', ')}';
}

class SwitchesConfig {
  const SwitchesConfig({required this.switchLabels, required this.rules});
  final List<String> switchLabels;
  final List<SwitchRule> rules;
}

/// A board of switches; every circuit lights when its rule is met.
class SwitchBoard {
  SwitchBoard(this.config) : on = List.filled(config.switchLabels.length, false);

  final SwitchesConfig config;
  final List<bool> on;

  void toggle(int i) => on[i] = !on[i];

  void setAll(List<bool> values) {
    for (var i = 0; i < on.length; i++) {
      on[i] = values[i];
    }
  }

  List<bool> get circuitsOn => [for (final r in config.rules) r.needs.entries.every((e) => on[e.key] == e.value)];

  bool get allOn => circuitsOn.every((c) => c);
}
