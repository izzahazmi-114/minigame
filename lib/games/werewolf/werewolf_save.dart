import 'werewolf_logic.dart';

/// What the host's screen is showing.
enum HostView {
  announce,
  nightIntro,
  nightStep,
  seerAnswer,
  closeEyes,
  wake,
  news,
  hunter,
  shot,
  talk,
  vote,
  tiePick,
  revote,
  lastWords,
  voted,
  over,
}

/// Everything the host's screen needs, besides the game, to show a screen
/// again.
class HostSpot {
  const HostSpot({required this.view, required this.day, this.tied = const [], this.tieEnd, this.closing});

  factory HostSpot.fromJson(Map<String, Object?> j) => HostSpot(
    view: HostView.values.byName(j['view'] as String),
    day: j['day'] as int,
    tied: [for (final i in j['tied'] as List) i as int],
    tieEnd: j['tieEnd'] as String?,
    closing: switch (j['closing']) {
      final String n => NightStep.values.byName(n),
      _ => null,
    },
  );

  final HostView view;

  /// The day being played.
  final int day;

  /// Players marked as tied, before a re-vote.
  final List<int> tied;

  /// How the day ended with nobody out: null (skipped), 'tie' or 'still'.
  final String? tieEnd;

  /// The night step that just finished, for "… close your eyes."
  final NightStep? closing;

  Map<String, Object?> toJson() => {
    'view': view.name,
    'day': day,
    'tied': tied,
    'tieEnd': tieEnd,
    'closing': closing?.name,
  };
}
