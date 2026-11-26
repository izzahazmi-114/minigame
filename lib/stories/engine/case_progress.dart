import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Everything a player has done in one case, saved on the device.
class CaseProgress {
  int chapter = 0;
  int step = 0;
  String? room;
  final Set<String> evidence = {};
  final Set<String> solved = {};

  /// Hotspot ids already inspected.
  final Set<String> inspected = {};
  final Set<String> scaresSeen = {};

  /// Story flags set by dialogue choices.
  final Set<String> flags = {};
  final Map<String, int> hintsUsed = {};
  int wrongAccusations = 0;
  bool jumpScares = true;
  bool finished = false;

  // The detective's phone.
  /// Chat history in order: `q:questionId` or `m:messageId`.
  final List<String> chatLog = [];
  final Map<String, int> patience = {};
  final Set<String> silenced = {};
  int silencedCount = 0;
  final Set<String> contacts = {};

  /// Contact id → how many of their chat entries have been read.
  final Map<String, int> readUpTo = {};
  final Set<String> phonesUnlocked = {};

  /// Seized-phone items opened, and `pin:phoneId` once a PIN is entered.
  final Set<String> openedItems = {};

  // Kept across replays.
  /// `toJson()` of the progress just before the path-deciding choice.
  Map<String, dynamic>? snapshot;

  /// Path flags that have been solved.
  final Set<String> pathsSolved = {};

  /// The best rating earned on any path.
  String? bestRating;

  int get totalHints => hintsUsed.values.fold(0, (a, b) => a + b);

  Map<String, dynamic> toJson() => {
    'v': 1,
    'chapter': chapter,
    'step': step,
    'room': room,
    'evidence': evidence.toList(),
    'solved': solved.toList(),
    'inspected': inspected.toList(),
    'scaresSeen': scaresSeen.toList(),
    'flags': flags.toList(),
    'hintsUsed': hintsUsed,
    'wrongAccusations': wrongAccusations,
    'jumpScares': jumpScares,
    'finished': finished,
    'chatLog': chatLog,
    'patience': patience,
    'silenced': silenced.toList(),
    'silencedCount': silencedCount,
    'contacts': contacts.toList(),
    'readUpTo': readUpTo,
    'phonesUnlocked': phonesUnlocked.toList(),
    'openedItems': openedItems.toList(),
    'snapshot': snapshot,
    'pathsSolved': pathsSolved.toList(),
    'bestRating': bestRating,
  };

  /// Copies everything from [o] except the things kept across replays:
  /// jump scares, the snapshot, solved paths and the best rating.
  void restoreFrom(CaseProgress o) {
    chapter = o.chapter;
    step = o.step;
    room = o.room;
    wrongAccusations = o.wrongAccusations;
    finished = o.finished;
    silencedCount = o.silencedCount;
    void copy<T>(Set<T> to, Set<T> from) => to
      ..clear()
      ..addAll(from);
    copy(evidence, o.evidence);
    copy(solved, o.solved);
    copy(inspected, o.inspected);
    copy(scaresSeen, o.scaresSeen);
    copy(flags, o.flags);
    copy(silenced, o.silenced);
    copy(contacts, o.contacts);
    copy(phonesUnlocked, o.phonesUnlocked);
    copy(openedItems, o.openedItems);
    hintsUsed
      ..clear()
      ..addAll(o.hintsUsed);
    chatLog
      ..clear()
      ..addAll(o.chatLog);
    patience
      ..clear()
      ..addAll(o.patience);
    readUpTo
      ..clear()
      ..addAll(o.readUpTo);
  }

  /// Reads saved progress, or null if it's missing or not understood.
  static CaseProgress? fromJson(Object? json) {
    if (json is! Map) return null;
    try {
      Set<String> strings(Object? v) => {for (final x in (v as List? ?? const [])) x as String};
      final p = CaseProgress()
        ..chapter = json['chapter'] as int
        ..step = json['step'] as int
        ..room = json['room'] as String?
        ..wrongAccusations = (json['wrongAccusations'] as int?) ?? 0
        ..jumpScares = (json['jumpScares'] as bool?) ?? true
        ..finished = (json['finished'] as bool?) ?? false;
      p.evidence.addAll(strings(json['evidence']));
      p.solved.addAll(strings(json['solved']));
      p.inspected.addAll(strings(json['inspected']));
      p.scaresSeen.addAll(strings(json['scaresSeen']));
      p.flags.addAll(strings(json['flags']));
      final hints = json['hintsUsed'] as Map? ?? const {};
      hints.forEach((k, v) => p.hintsUsed[k as String] = v as int);
      p.chatLog.addAll([for (final x in (json['chatLog'] as List? ?? const [])) x as String]);
      (json['patience'] as Map? ?? const {}).forEach((k, v) => p.patience[k as String] = v as int);
      p.silenced.addAll(strings(json['silenced']));
      p.silencedCount = (json['silencedCount'] as int?) ?? 0;
      p.contacts.addAll(strings(json['contacts']));
      (json['readUpTo'] as Map? ?? const {}).forEach((k, v) => p.readUpTo[k as String] = v as int);
      p.phonesUnlocked.addAll(strings(json['phonesUnlocked']));
      p.openedItems.addAll(strings(json['openedItems']));
      final snap = json['snapshot'];
      if (snap is Map) p.snapshot = Map<String, dynamic>.from(snap);
      p.pathsSolved.addAll(strings(json['pathsSolved']));
      p.bestRating = json['bestRating'] as String?;
      return p;
    } catch (_) {
      return null;
    }
  }
}

/// Saves and loads [CaseProgress]. Failures never break play.
class ProgressStore {
  static String _key(String caseId) => 'story_$caseId';

  static Future<CaseProgress?> load(String caseId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(caseId));
      if (raw == null) return null;
      return CaseProgress.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String caseId, CaseProgress p) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(caseId), jsonEncode(p.toJson()));
    } catch (_) {
      // Best effort.
    }
  }

  static Future<void> clear(String caseId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(caseId));
    } catch (_) {
      // Best effort.
    }
  }
}
