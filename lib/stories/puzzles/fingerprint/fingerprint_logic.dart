enum PrintType { loop, whorl, arch }

/// The features a print is compared by: pattern, a scar, and how many
/// ridges cross the measuring line.
class PrintFeatures {
  const PrintFeatures(this.type, {required this.scar, required this.ridges});
  final PrintType type;
  final bool scar;
  final int ridges;

  @override
  bool operator ==(Object other) => other is PrintFeatures && other.type == type && other.scar == scar && other.ridges == ridges;

  @override
  int get hashCode => Object.hash(type, scar, ridges);
}

class PrintCandidate {
  const PrintCandidate(this.id, this.label, this.f);
  final String id;
  final String label;
  final PrintFeatures f;
}

class FingerprintConfig {
  const FingerprintConfig({required this.unknown, required this.candidates, required this.answer, this.noneLabel});
  final PrintFeatures unknown;
  final List<PrintCandidate> candidates;

  /// The matching candidate's id, or [none] when nobody matches.
  final String answer;

  /// When set, a button with this label offers "nobody matches".
  final String? noneLabel;

  static const String none = 'none';
}

/// Pick the candidate whose print matches the unknown one.
class FingerprintMatch {
  FingerprintMatch(this.config);

  final FingerprintConfig config;
  bool solved = false;

  bool pick(String id) {
    if (id == config.answer) solved = true;
    return id == config.answer;
  }
}
