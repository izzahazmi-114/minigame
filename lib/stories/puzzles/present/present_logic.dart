/// Something a suspect said. [contradictedBy] is the evidence that proves
/// it false, or null if it's true.
class Statement {
  const Statement(this.speaker, this.text, {this.contradictedBy});
  final String speaker;
  final String text;
  final String? contradictedBy;
}

class PresentConfig {
  const PresentConfig({required this.statements, required this.needed});
  final List<Statement> statements;

  /// How many lies must be caught.
  final int needed;
}

enum PresentResult { caught, wrong, already }

/// Catch lies by showing the evidence that breaks them.
class Presenter {
  Presenter(this.config);

  final PresentConfig config;
  final Set<int> caughtStatements = {};

  PresentResult present(int statement, String evidenceId) {
    if (caughtStatements.contains(statement)) return PresentResult.already;
    if (config.statements[statement].contradictedBy == evidenceId) {
      caughtStatements.add(statement);
      return PresentResult.caught;
    }
    return PresentResult.wrong;
  }

  int get caught => caughtStatements.length;
  bool get solved => caught >= config.needed;
}
