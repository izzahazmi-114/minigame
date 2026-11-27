import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Where a player is in one chapter, and the best they've done in it.
class ChapterProgress {
  /// Index of the beat to start from next time.
  int resume = 0;

  /// Cook-step id → the grade it earned on the current play.
  final Map<String, int> grades = {};

  /// Best stars ever earned for the dish; null until first finished.
  int? bestStars;

  bool get finished => bestStars != null;

  Map<String, dynamic> toJson() => {'resume': resume, 'grades': grades, 'best': bestStars};

  static ChapterProgress? fromJson(Object? json) {
    if (json is! Map) return null;
    final resume = json['resume'];
    final grades = json['grades'];
    final best = json['best'];
    if (resume is! int || grades is! Map || (best != null && best is! int)) return null;
    final c = ChapterProgress()
      ..resume = resume
      ..bestStars = best as int?;
    for (final MapEntry(:key, :value) in grades.entries) {
      if (key is String && value is int) c.grades[key] = value;
    }
    return c;
  }
}

/// Everything a player has done in one cooking story. Each chapter keeps
/// its own resume point, so replaying one never touches another.
class CookProgress {
  CookProgress([Map<String, ChapterProgress>? chapters]) : chapters = chapters ?? {};

  static const int version = 1;

  final Map<String, ChapterProgress> chapters;

  ChapterProgress of(String chapterId) => chapters.putIfAbsent(chapterId, ChapterProgress.new);

  Map<String, dynamic> toJson() => {
    'v': version,
    'chapters': {for (final MapEntry(:key, :value) in chapters.entries) key: value.toJson()},
  };

  /// Reads saved progress. Anything missing, broken or from another
  /// version gives fresh progress rather than an error.
  static CookProgress fromJson(Object? json) {
    if (json is! Map || json['v'] != version) return CookProgress();
    final raw = json['chapters'];
    if (raw is! Map) return CookProgress();
    final out = <String, ChapterProgress>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      final c = ChapterProgress.fromJson(value);
      if (key is! String || c == null) return CookProgress();
      out[key] = c;
    }
    return CookProgress(out);
  }
}

/// Saves cooking progress on the device.
class CookProgressStore {
  static String _key(String storyId) => 'cook_progress_$storyId';

  static Future<CookProgress> load(String storyId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(_key(storyId));
      if (text == null) return CookProgress();
      return CookProgress.fromJson(jsonDecode(text));
    } catch (_) {
      return CookProgress();
    }
  }

  static Future<void> save(String storyId, CookProgress p) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(storyId), jsonEncode(p.toJson()));
    } catch (_) {
      // Not saved this time; the next step saves again.
    }
  }
}
