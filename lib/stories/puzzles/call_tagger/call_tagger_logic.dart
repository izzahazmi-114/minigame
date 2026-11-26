import '../../../services/sound.dart' show Sfx;

/// A button you can tag a moment of the recording with.
class CallTag {
  const CallTag(this.id, this.label);
  final String id;
  final String label;
}

/// One sound in the recording, [at] seconds in.
class CallEvent {
  const CallEvent({required this.at, required this.tag, required this.caption, this.sfx, this.tolerance = 1.0});
  final double at;

  /// The [CallTag.id] that matches it.
  final String tag;

  /// Shown over the waveform once the playhead has reached it, sound or not.
  final String caption;

  /// Played as the playhead crosses it, when sound is on.
  final Sfx? sfx;

  /// How far off, in seconds, a tag may land and still count.
  final double tolerance;
}

class CallTaggerConfig {
  const CallTaggerConfig({required this.length, required this.events, required this.tags, this.compareTo});

  /// Seconds.
  final double length;
  final List<CallEvent> events;

  /// Every button, decoys included.
  final List<CallTag> tags;

  /// Another recording drawn faintly underneath on the same time scale. It's
  /// only there to look at; nothing in it is checked.
  final CallTaggerConfig? compareTo;
}

enum TagResult { hit, miss, already }

/// Scrub through a recording and tag the sounds in it.
class CallTagger {
  CallTagger(this.config);

  final CallTaggerConfig config;
  double playhead = 0;

  /// Indexes into [CallTaggerConfig.events].
  final Set<int> tagged = {};

  void seek(double t) => playhead = t.clamp(0, config.length).toDouble();

  TagResult tag(String tagId) {
    int? best;
    var already = false;
    for (var i = 0; i < config.events.length; i++) {
      final e = config.events[i];
      if (e.tag != tagId || (e.at - playhead).abs() > e.tolerance) continue;
      if (tagged.contains(i)) {
        already = true;
      } else if (best == null || (e.at - playhead).abs() < (config.events[best].at - playhead).abs()) {
        best = i;
      }
    }
    if (best != null) {
      tagged.add(best);
      return TagResult.hit;
    }
    return already ? TagResult.already : TagResult.miss;
  }

  bool get solved => tagged.length == config.events.length;

  /// Events with `from < at <= to`, for playing their sounds.
  List<CallEvent> crossed(double from, double to) => [for (final e in config.events) if (e.at > from && e.at <= to) e];

  /// Events the playhead has reached, for showing their captions.
  List<CallEvent> get heard => [for (final e in config.events) if (e.at <= playhead + 0.0001) e];
}

List<String> callTaggerProblems(CallTaggerConfig c) {
  final problems = <String>[];
  final ids = {for (final t in c.tags) t.id};
  if (c.events.isEmpty) problems.add('the recording has no events');
  for (final e in c.events) {
    if (e.at < 0 || e.at > c.length) problems.add('event "${e.tag}" at ${e.at}s is outside the ${c.length}s recording');
    if (!ids.contains(e.tag)) problems.add('event "${e.tag}" has no tag button');
  }
  final used = {for (final e in c.events) e.tag};
  if (ids.every(used.contains)) problems.add('no decoy tag: every button matches an event');
  return problems;
}
