import 'dart:math' show min;

import '../engine/case_data.dart';
import '../engine/case_progress.dart';
import '../engine/story_runner.dart';

enum FileState { fresh, inProgress, solved }

/// What a case's folder on the home screen shows about your progress.
class CaseFileStatus {
  const CaseFileStatus({required this.state, required this.chapter, required this.chapters, this.rating, this.otherPath = false});
  final FileState state;

  /// The chapter you're on, as numbered on screen (from 1).
  final int chapter;
  final int chapters;

  /// The best rating you've earned, once solved (old saves may have none).
  final String? rating;

  /// Solved, with another path still to play.
  final bool otherPath;

  /// The status line, worded as it always has been.
  String get line => switch (state) {
    FileState.fresh => 'New case',
    FileState.inProgress => 'Chapter $chapter of $chapters',
    FileState.solved => otherPath ? 'Solved · another path' : 'Solved',
  };

  /// The word stamped on the folder.
  String get stamp => switch (state) {
    FileState.fresh => 'NEW',
    FileState.inProgress => 'CH $chapter/$chapters',
    FileState.solved => 'SOLVED',
  };
}

CaseFileStatus caseFileStatus(StoryCase c, CaseProgress? p) {
  final total = c.chapterTotal;
  if (p == null) return CaseFileStatus(state: FileState.fresh, chapter: 1, chapters: total);
  if (p.finished) return CaseFileStatus(state: FileState.solved, chapter: total, chapters: total, rating: p.bestRating, otherPath: StoryRunner.otherPathLeft(c, p));
  return CaseFileStatus(state: FileState.inProgress, chapter: c.shownNumber(min(p.chapter, c.chapters.length - 1)), chapters: total);
}
