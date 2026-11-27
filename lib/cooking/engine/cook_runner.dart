import 'dart:math';

import 'package:flutter/foundation.dart';

import 'cook_data.dart';
import 'cook_progress.dart';
import 'grading.dart';

/// Walks a player through one chapter's beats, records each step's grade
/// and saves as it goes.
///
/// Saving happens after each graded step and when the chapter ends, so the
/// resume point always sits at the start of a beat, never inside a move.
class CookRunner extends ChangeNotifier {
  CookRunner(this.story, this.progress, {Future<void> Function(CookProgress)? save})
    : _save = save ?? ((p) => CookProgressStore.save(story.id, p));

  final CookStory story;
  final CookProgress progress;
  final Future<void> Function(CookProgress) _save;

  int _chapter = 0;
  int _beat = 0;
  bool _done = false;
  AttemptTracker _attempt = AttemptTracker(canFail: false);

  CookChapter get chapter => story.chapters[_chapter];
  int get chapterIndex => _chapter;
  int get beatIndex => _beat;
  Beat get beat => chapter.beats[min(_beat, chapter.beats.length - 1)];

  /// True once the open chapter has been played to the end.
  bool get chapterDone => _done;

  /// Tries on the current cook step.
  AttemptTracker get attempt => _attempt;

  ChapterProgress get _here => progress.of(chapter.id);

  /// Stars the open chapter's grades add up to so far.
  int get stars => dishStars(_here.grades.values.toList());

  bool unlocked(int chapterIndex) => chapterIndex == 0 || progress.of(story.chapters[chapterIndex - 1].id).finished;

  /// Opens a chapter where it was left. A finished chapter starts again from
  /// the top for a replay, keeping its best stars; other chapters are never
  /// touched.
  void open(int chapterIndex) {
    _chapter = chapterIndex;
    _done = false;
    final here = _here;
    if (here.finished) {
      here.resume = 0;
      here.grades.clear();
    }
    _beat = here.resume.clamp(0, chapter.beats.length - 1);
    _freshAttempt();
    notifyListeners();
  }

  /// Moves past a talk, memory or plate-up beat.
  void next() {
    if (_done || beat is CookBeat) return;
    _advance();
  }

  /// Records how the current cook step went. A failure stays on the step.
  void report(MoveOutcome outcome) {
    final b = beat;
    if (_done || b is! CookBeat) return;
    switch (outcome) {
      case Failed():
        _attempt.fail();
        notifyListeners();
      case Graded(:final grade):
        _here.grades[b.id] = grade;
        _advance(save: true);
    }
  }

  void _advance({bool save = false}) {
    _beat++;
    if (_beat >= chapter.beats.length) {
      _finish();
      return;
    }
    _here.resume = _beat;
    _freshAttempt();
    if (save) _save(progress);
    notifyListeners();
  }

  void _finish() {
    final here = _here;
    here.bestStars = max(here.bestStars ?? 0, stars);
    here.resume = 0;
    _done = true;
    _save(progress);
    notifyListeners();
  }

  void _freshAttempt() {
    final b = beat;
    _attempt = AttemptTracker(canFail: b is CookBeat && b.spec.canFail);
  }
}
