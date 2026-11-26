import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'case_check.dart';
import 'case_data.dart';
import 'case_progress.dart';
import 'phone_data.dart';
import 'rating.dart';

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

enum AccuseOutcome { solved, wrongSuspect, weakEvidence, badEnding }

/// What asking a chat question did.
class AskResult {
  const AskResult({this.reply = const [], this.found = const [], this.patienceLeft, this.silenced = false});
  final List<Line> reply;
  final List<Evidence> found;

  /// The suspect's patience after asking (null for friendly contacts).
  final int? patienceLeft;
  final bool silenced;
}

/// Runs a case: which step you're on, what you've found and solved, and
/// when the story moves on. Has no drawing code; the case screen listens.
class StoryRunner extends ChangeNotifier {
  StoryRunner(this.story, this.progress, {this.onSave}) {
    _enterStep();
    _deliver();
  }

  /// Patience a suspect starts with, and after reopening.
  static const int startPatience = 3;
  static const int reopenPatience = 1;

  final StoryCase story;
  final CaseProgress progress;
  final Future<void> Function(CaseProgress)? onSave;

  Chapter get chapter => story.chapters[min(progress.chapter, story.chapters.length - 1)];
  StoryStep get step {
    var s = chapter.steps[min(progress.step, chapter.steps.length - 1)];
    while (s is OnlyIf) {
      s = s.step;
    }
    return s;
  }

  /// The chapter number to show the player.
  int get chapterNumber => story.shownNumber(min(progress.chapter, story.chapters.length - 1));

  /// The chapters on this path before the current one.
  List<Chapter> get pastChapters {
    final end = progress.finished ? story.chapters.length : min(progress.chapter, story.chapters.length);
    return [
      for (var i = 0; i < end; i++)
        if (story.chapters[i].onlyIf?.met(progress) ?? true) story.chapters[i],
    ];
  }

  bool hotspotShown(Hotspot h) => h.onlyIf?.met(progress) ?? true;

  bool _stepOn(StoryStep s) => s is! OnlyIf || (s.need.met(progress) && _stepOn(s.step));
  bool get finished => progress.finished;

  List<String> get openRooms => switch (step) {
    ExploreStep(:final rooms) => rooms,
    _ => const [],
  };

  String get currentRoom {
    final s = step;
    if (s is ExploreStep) return progress.room != null && s.rooms.contains(progress.room) ? progress.room! : s.startRoom;
    if (s is DialogueStep && s.backdropRoom != null) return s.backdropRoom!;
    if (s is ChoiceStep && s.backdropRoom != null) return s.backdropRoom!;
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
    // Remember the moment before the path is decided, once, for replays.
    if (s is ChoiceStep && s.decidesPath && progress.snapshot == null && !s.options.any((o) => progress.flags.contains(o.flag))) progress.snapshot = progress.toJson();
  }

  /// Finished, and another path of this case is still unsolved.
  bool get hasOtherPath => otherPathLeft(story, progress);

  /// [hasOtherPath] without needing a runner.
  static bool otherPathLeft(StoryCase story, CaseProgress progress) {
    final paths = pathFlagSets(story);
    return progress.finished && paths.length > 1 && progress.pathsSolved.length < paths.length;
  }

  /// Goes back to the path-deciding choice, keeping jump scares, solved
  /// paths and the best rating.
  void replayFromChoice() {
    final snap = progress.snapshot;
    final saved = snap == null ? null : CaseProgress.fromJson(snap);
    if (saved == null) return;
    progress.restoreFrom(saved);
    _enterStep();
    _deliver();
    _changed();
  }

  static const _ratingOrder = ['Lucky Guess', 'Steady Investigator', 'Sharp-eyed Detective'];

  /// Finishes the current dialogue, scare or puzzle step and moves on.
  void advance() {
    if (progress.finished) return;
    // Find the next step that is on this path, never landing on a chapter
    // or step whose condition isn't met.
    var c = min(progress.chapter, story.chapters.length - 1);
    var s = progress.step + 1;
    while (true) {
      final steps = story.chapters[c].steps;
      if (s >= steps.length) {
        c++;
        s = 0;
        if (c >= story.chapters.length) return;
        continue;
      }
      if (s == 0 && !(story.chapters[c].onlyIf?.met(progress) ?? true)) {
        s = steps.length;
        continue;
      }
      if (_stepOn(steps[s])) break;
      s++;
    }
    progress.chapter = c;
    progress.step = s;
    _enterStep();
    _deliver();
    _changed();
    // A step whose goals are already done (for example after a reload)
    // moves straight on.
    _checkGoals();
  }

  /// Picks option [option] of the current choice: sets its flag and returns
  /// its reply lines. The screen plays them, then calls [advance].
  List<Line> choose(int option) {
    final s = step;
    if (s is! ChoiceStep || option < 0 || option >= s.options.length) return const [];
    final o = s.options[option];
    // Choosing again (for example after a reload mid-reply) replaces the earlier pick.
    for (final other in s.options) {
      progress.flags.remove(other.flag);
    }
    progress.flags.add(o.flag);
    _changed();
    return o.reply;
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
    if (!hotspotShown(h)) return const InspectResult(text: '', locked: true);
    final req = h.requires;
    if (req != null && !isDone(req)) return InspectResult(text: h.lockedText ?? 'Not yet.', locked: true);
    progress.inspected.add(h.id);
    Evidence? found;
    final e = h.evidenceId;
    if (e != null && _addEvidence(e)) found = story.ev(e);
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
    for (final e in story.puzzles[puzzleId]?.rewards ?? const <String>[]) {
      _addEvidence(e);
    }
    _deliver();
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

  // ── Evidence ──────────────────────────────────────────────────────────

  /// Adds evidence (from anywhere). New evidence about a silenced suspect
  /// reopens their chat, and may trigger incoming messages. Returns whether
  /// it was new.
  bool _addEvidence(String id) {
    if (!progress.evidence.add(id)) return false;
    final about = story.evidence.where((e) => e.id == id).firstOrNull?.about ?? const [];
    for (final who in about) {
      if (!isClosed(who) && progress.silenced.remove(who)) progress.patience[who] = reopenPatience;
    }
    _deliver();
    return true;
  }

  // ── The detective's phone ─────────────────────────────────────────────

  PhoneSetup get _phone => story.phone ?? const PhoneSetup();

  /// Sends every message whose need is now met.
  void _deliver() {
    for (final m in _phone.messages) {
      final key = 'm:${m.id}';
      if (progress.chatLog.contains(key) || !m.need.met(progress)) continue;
      progress.chatLog.add(key);
      final a = m.attach;
      if (a != null) _addEvidence(a);
    }
  }

  Contact? contact(String id) => _phone.contacts.where((c) => c.id == id).firstOrNull;
  ChatQuestion? question(String id) => _phone.questions.where((q) => q.id == id).firstOrNull;
  IncomingMessage? message(String id) => _phone.messages.where((m) => m.id == id).firstOrNull;

  /// Contacts you have, in the order the case lists them.
  List<Contact> get contacts => [for (final c in _phone.contacts) if (c.appears.met(progress) || progress.contacts.contains(c.id)) c];

  bool _asked(String questionId) => progress.chatLog.contains('q:$questionId');

  List<ChatQuestion> availableQuestions(String contactId) {
    if (isSilenced(contactId) || isClosed(contactId)) return const [];
    return [for (final q in _phone.questions) if (q.contactId == contactId && !_asked(q.id) && q.need.met(progress)) q];
  }

  int patience(String suspectId) => progress.patience[suspectId] ?? startPatience;
  bool isSilenced(String id) => progress.silenced.contains(id);

  /// A closed chat keeps its history but takes no more questions.
  bool isClosed(String id) => contact(id)?.closedBy?.met(progress) ?? false;

  AskResult ask(String questionId) {
    final q = question(questionId);
    if (q != null && isClosed(q.contactId)) throw StateError('${q.contactId} has closed their chat');
    if (q == null || _asked(questionId) || isSilenced(q.contactId)) return const AskResult();
    final c = contact(q.contactId);
    progress.chatLog.add('q:$questionId');
    int? left;
    var silenced = false;
    if (c?.kind == ContactKind.suspect) {
      left = patience(q.contactId);
      if (q.bad) {
        left = left - 1;
        progress.patience[q.contactId] = left;
        if (left <= 0) {
          progress.silenced.add(q.contactId);
          progress.silencedCount++;
          silenced = true;
        }
      }
    }
    final found = <Evidence>[];
    for (final e in q.gives) {
      if (_addEvidence(e)) found.add(story.ev(e));
    }
    final uc = q.unlocksContact;
    if (uc != null) progress.contacts.add(uc);
    final up = q.unlocksPhone;
    if (up != null) progress.phonesUnlocked.add(up);
    _deliver();
    _changed();
    if (found.isNotEmpty) _checkGoals();
    return AskResult(reply: q.reply, found: found, patienceLeft: left, silenced: silenced);
  }

  /// This contact's chat history: asked questions and received messages.
  List<String> chatEntries(String contactId) => [
    for (final e in progress.chatLog)
      if ((e.startsWith('q:') && question(e.substring(2))?.contactId == contactId) || (e.startsWith('m:') && message(e.substring(2))?.contactId == contactId)) e,
  ];

  int _messagesFrom(String contactId) => chatEntries(contactId).where((e) => e.startsWith('m:')).length;

  int unread(String contactId) => (_messagesFrom(contactId) - (progress.readUpTo[contactId] ?? 0)).clamp(0, 1 << 30);
  int get unreadTotal => _phone.contacts.fold(0, (sum, c) => sum + unread(c.id));

  void markRead(String contactId) {
    final n = _messagesFrom(contactId);
    if ((progress.readUpTo[contactId] ?? 0) == n) return;
    progress.readUpTo[contactId] = n;
    _changed();
  }

  SeizedPhone? seizedPhone(String id) => _phone.phones.where((p) => p.id == id).firstOrNull;

  List<SeizedPhone> get seizedPhones => [
    for (final p in _phone.phones)
      if ((p.unlockPuzzleId != null && progress.solved.contains(p.unlockPuzzleId)) || progress.phonesUnlocked.contains(p.id)) p,
  ];

  bool phoneOpen(String phoneId) {
    final p = seizedPhone(phoneId);
    if (p == null || !seizedPhones.contains(p)) return false;
    return p.pin == null || progress.openedItems.contains('pin:$phoneId');
  }

  bool unlockPin(String phoneId, String pin) {
    final p = seizedPhone(phoneId);
    if (p == null || p.pin != pin) return false;
    progress.openedItems.add('pin:$phoneId');
    _changed();
    return true;
  }

  /// Opens an item in a seized phone. Returns its evidence the first time.
  Evidence? openItem(String phoneId, String itemId) {
    if (!phoneOpen(phoneId)) return null;
    final item = seizedPhone(phoneId)!.items.where((i) => i.id == itemId).firstOrNull;
    if (item == null) return null;
    progress.openedItems.add(itemId);
    final e = item.evidenceId;
    final isNew = e != null && _addEvidence(e);
    _changed();
    if (isNew) {
      _checkGoals();
      return story.ev(e);
    }
    return null;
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
    progress.flags.clear();
    progress.hintsUsed.clear();
    progress.chatLog.clear();
    progress.patience.clear();
    progress.silenced.clear();
    progress.silencedCount = 0;
    progress.contacts.clear();
    progress.readUpTo.clear();
    progress.phonesUnlocked.clear();
    progress.openedItems.clear();
    _enterStep();
    _deliver();
    _changed();
  }

  void setJumpScares(bool on) {
    progress.jumpScares = on;
    _changed();
  }

  /// The evidence each slot accepts on this path.
  Map<AccuseSlot, Set<String>> get acceptedNow => acceptedFor(story.accusation, progress.flags);

  List<Line> get confessionNow => _byFlag(story.accusation.confessionIf, story.accusation.confession);
  List<Line> get epilogueNow => _byFlag(story.accusation.epilogueIf, story.accusation.epilogue);

  List<Line> _byFlag(Map<String, List<Line>> byFlag, List<Line> base) {
    for (final f in byFlag.keys) {
      if (progress.flags.contains(f)) return byFlag[f]!;
    }
    return base;
  }

  String slotTitleNow(AccuseSlot s) {
    final a = story.accusation;
    for (final f in a.slotTitlesIf.keys) {
      final t = progress.flags.contains(f) ? a.slotTitlesIf[f]![s] : null;
      if (t != null) return t;
    }
    return story.accuseSlotTitles[s] ?? defaultSlotTitles[s]!;
  }

  AccuseOutcome accuse(String suspectId, Map<AccuseSlot, String> evidence, {String? secondSuspect, Map<AccuseSlot, String> secondEvidence = const {}}) {
    final a = story.accusation;
    final part = a.second;
    final AccuseOutcome out;
    final firstWrong = suspectId != a.killerId;
    final secondWrong = part != null && secondSuspect != part.culpritId;
    final accepted = acceptedNow;
    if (firstWrong || secondWrong) {
      out = a.badEnding != null ? AccuseOutcome.badEnding : AccuseOutcome.wrongSuspect;
    } else if (AccuseSlot.values.every((s) => (accepted[s] ?? const {}).contains(evidence[s])) &&
        (part == null || part.accepted.keys.every((s) => part.accepted[s]!.contains(secondEvidence[s])))) {
      out = AccuseOutcome.solved;
    } else {
      out = AccuseOutcome.weakEvidence;
    }
    if (out == AccuseOutcome.solved) {
      progress.finished = true;
      for (final path in pathFlagSets(story)) {
        if (path.isNotEmpty && progress.flags.containsAll(path)) progress.pathsSolved.addAll(path);
      }
      final rating = detectiveRating(progress);
      final best = progress.bestRating;
      if (best == null || _ratingOrder.indexOf(rating) > _ratingOrder.indexOf(best)) progress.bestRating = rating;
    } else {
      progress.wrongAccusations++;
    }
    _changed();
    return out;
  }
}
