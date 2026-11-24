import 'case_progress.dart';

/// The title the player earns at the end of a case.
String detectiveRating(CaseProgress p) {
  final slips = p.wrongAccusations + p.silencedCount;
  if (p.totalHints == 0 && slips == 0) return 'Sharp-eyed Detective';
  if (p.totalHints <= 8 && slips <= 1) return 'Steady Investigator';
  return 'Lucky Guess';
}
