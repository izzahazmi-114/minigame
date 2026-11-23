import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'case_data.dart';
import 'case_progress.dart';

/// What inspecting a hotspot gave you.
class InspectResult {
  const InspectResult({required this.text, this.found, this.openPuzzle, this.scare, this.locked = false});
  final String text;

  /// Evidence found for the first time, if any.
  final Evidence? found;

  /// A puzzle to open (only while it's unsolved).
  final String? openPuzzle;

  /// A scare to show (only the first time).
  final ScareSpec? scare;
  final bool locked;
}

enum AccuseOutcome { solved, wrongSuspect, weakEvidence }

/// Runs a case: which step you're on, what you've found and solved, and
/// when the story moves on. Has no drawing code; the case screen listens.
class StoryRunner extends ChangeNotifier {
  StoryRunner(this.story, this.progress, {this.onSave}) {
    _enterStep();
  }

  final StoryCase story;
  final CaseProgress progress;
  final Future<void> Function(CaseProgress)? onSave;

  Chapter get chapter => story.chapters[min(progress.chapter, story.chapters.length - 1)];
  StoryStep get step => chapter.steps[min(progress.step, chapter.steps.length - 1)];
  bool get finished => progress.finished;

  List<String> get openRooms => switch (step) {
    ExploreStep(:final rooms) => rooms,
    _ => const [],
  };

  String get currentRoom {
    final s = step;
    if (s is ExploreStep) return progress.room != null && s.rooms.contains(progress.room) ? progress.room! : s.startRoom;
    if (s is DialogueStep && s.backdropRoom != null) return s.backdropRoom!;
    return progress.room ?? story.rooms.first.id;
  }

  bool isDone(String id) => progress.evidence.contains(id) || progress.solved.contains(id);

  void _changed() {
    notifyListeners();
    final save = onSave;
    if (save != null) unawaited(save(progress));
  }

  /// Sets up the step just entered.
  void _enterStep() {
    final s = step;
    if (s is ExploreStep && (progress.room == null || !s.rooms.contains(progress.room))) progress.room = s.startRoom;
  }

  /// Finishes the current dialogue, scare or puzzle step and moves on.
  void advance() {
    if (progress.finished) return;
    if (progress.step + 1 < chapter.steps.length) {
      progress.step++;
    } else if (progress.chapter + 1 < story.chapters.length) {
      progress.chapter++;
      progress.step = 0;
    } else {
      return;
    }
    _enterStep();
    _changed();
    // A step whose goals are already done (for example after a reload)
    // moves straight on.
    _checkGoals();
  }

  void _checkGoals() {
    final s = step;
    if (s is ExploreStep && s.goals.every(isDone)) advance();
  }

  void enterRoom(String roomId) {
    if (!openRooms.contains(roomId) || progress.room == roomId) return;
    progress.room = roomId;
    _changed();
  }

  Hotspot? _find(String hotspotId) {
    for (final h in story.room(currentRoom).hotspots) {
      if (h.id == hotspotId) return h;
    }
    for (final r in story.rooms) {
      for (final h in r.hotspots) {
        if (h.id == hotspotId) return h;
      }
    }
    return null;
  }

  InspectResult inspect(String hotspotId) {
    final h = _find(hotspotId);
    if (h == null) return const InspectResult(text: '');
    final req = h.requires;
    if (req != null && !isDone(req)) return InspectResult(text: h.lockedText ?? 'Not yet.', locked: true);
    progress.inspected.add(h.id);
    Evidence? found;
    final e = h.evidenceId;
    if (e != null && progress.evidence.add(e)) found = story.ev(e);
    ScareSpec? scare;
    final sid = h.scareId;
    if (sid != null && !progress.scaresSeen.contains(sid)) {
      scare = story.scares[sid];
      progress.scaresSeen.add(sid);
    }
    final p = h.puzzleId;
    final result = InspectResult(text: h.text, found: found, openPuzzle: p != null && !progress.solved.contains(p) ? p : null, scare: scare);
    _changed();
    if (found != null) _checkGoals();
    return result;
  }

  void solvePuzzle(String puzzleId) {
    if (!progress.solved.add(puzzleId)) return;
    progress.evidence.addAll(story.puzzles[puzzleId]?.rewards ?? const []);
    _changed();
    final s = step;
    if (s is PuzzleStep && s.puzzleId == puzzleId) {
      advance();
    } else {
      _checkGoals();
    }
  }

  /// The next hint for [puzzleId]. After the third, repeats the third.
  String useHint(String puzzleId) {
    final hints = story.puzzles[puzzleId]?.hints ?? const [];
    if (hints.isEmpty) return '';
    final n = progress.hintsUsed[puzzleId] ?? 0;
    progress.hintsUsed[puzzleId] = min(n + 1, hints.length);
    _changed();
    return hints[min(n, hints.length - 1)];
  }

  int hintsUsed(String puzzleId) => progress.hintsUsed[puzzleId] ?? 0;

  /// Whether [scareId] should play as a real jump scare (not seen yet and
  /// jump scares switched on).
  bool shouldPlayScare(String scareId) => progress.jumpScares && !progress.scaresSeen.contains(scareId);

  void markScareSeen(String scareId) {
    if (progress.scaresSeen.add(scareId)) _changed();
  }

  /// Starts the case over. Keeps only the jump-scare setting.
  void restart() {
    progress
      ..chapter = 0
      ..step = 0
      ..room = null
      ..wrongAccusations = 0
      ..finished = false;
    progress.evidence.clear();
    progress.solved.clear();
    progress.inspected.clear();
    progress.scaresSeen.clear();
    progress.hintsUsed.clear();
    _enterStep();
    _changed();
  }

  void setJumpScares(bool on) {
    progress.jumpScares = on;
    _changed();
  }

  AccuseOutcome accuse(String suspectId, Map<AccuseSlot, String> evidence) {
    final a = story.accusation;
    final AccuseOutcome out;
    if (suspectId != a.killerId) {
      out = AccuseOutcome.wrongSuspect;
    } else if (AccuseSlot.values.every((s) => (a.accepted[s] ?? const {}).contains(evidence[s]))) {
      out = AccuseOutcome.solved;
    } else {
      out = AccuseOutcome.weakEvidence;
    }
    if (out == AccuseOutcome.solved) {
      progress.finished = true;
    } else {
      progress.wrongAccusations++;
    }
    _changed();
    return out;
  }
}
