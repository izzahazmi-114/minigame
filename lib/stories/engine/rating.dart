import 'case_progress.dart';

/// The title the player earns at the end of a case.
String detectiveRating(CaseProgress p) {
  if (p.totalHints == 0 && p.wrongAccusations == 0) return 'Sharp-eyed Detective';
  if (p.totalHints <= 8 && p.wrongAccusations <= 1) return 'Steady Investigator';
  return 'Lucky Guess';
}
