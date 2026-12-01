import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'werewolf_logic.dart';
import 'werewolf_setup.dart';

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
  over;

  /// Shown in daylight.
  bool get isDay => const {
    wake,
    news,
    talk,
    vote,
    voted,
    tiePick,
    revote,
    lastWords,
    hunter,
    shot,
    over,
  }.contains(this);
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

/// An unfinished game: how it was set up, the host's taps so far, and the
/// screen the host was on.
class WSave {
  WSave({
    required this.names,
    required this.roles,
    required this.setup,
    required this.options,
    required this.revealing,
    required this.revealIndex,
    required this.taps,
    required this.spots,
    required this.spot,
  });

  static const int version = 1;

  final List<String> names;
  final List<Role> roles;
  final RoleSetup setup;
  final WOptions options;

  /// Still handing out role cards.
  final bool revealing;
  final int revealIndex;
  final List<Tap> taps;

  /// The screens the host can step back through.
  final List<HostSpot> spots;
  final HostSpot? spot;

  /// The game, rebuilt by replaying the taps.
  WerewolfGame game() => WerewolfGame.replay(
    names,
    roles,
    taps,
    skipDeadRoles: options.revealOnDeath,
    vigilanteShots: setup.vigilanteShots,
  );

  /// Whether the save describes one game: a role for each player, every tap
  /// applies, and each screen (the one shown, and the one before each tap,
  /// for undo) fits the game at that point.
  bool _holdsTogether() {
    if (names.length != roles.length || spots.length != taps.length) return false;
    if (revealIndex < 0 || revealIndex > names.length) return false;
    final g = WerewolfGame.dealt(names, roles, skipDeadRoles: options.revealOnDeath, vigilanteShots: setup.vigilanteShots);
    for (var i = 0; i < taps.length; i++) {
      if (!_fits(spots[i], g) || !g.apply(taps[i])) return false;
    }
    final s = spot;
    return s == null || _fits(s, g);
  }

  /// Whether the host screen can show [s] for [g]: what each screen relies on
  /// is there.
  static bool _fits(HostSpot s, WerewolfGame g) => switch (s.view) {
    HostView.nightStep => g.phase == WPhase.night && g.step != null,
    HostView.closeEyes => s.closing != null,
    HostView.hunter => g.phase == WPhase.hunter && g.hunter != null,
    HostView.shot || HostView.lastWords => g.lastDeaths.isNotEmpty,
    HostView.over => g.winner != null,
    _ => true,
  };

  Map<String, Object?> toJson() => {
    'version': version,
    'names': names,
    'roles': [for (final r in roles) r.name],
    'setup': setup.toJson(),
    'options': options.toJson(),
    'revealing': revealing,
    'revealIndex': revealIndex,
    'taps': [for (final t in taps) t.toJson()],
    'spots': [for (final s in spots) s.toJson()],
    'spot': spot?.toJson(),
  };

  /// Null when [j] isn't a save this version can read.
  static WSave? fromJson(Object? j) {
    try {
      final m = j as Map<String, Object?>;
      if (m['version'] != version) return null;
      return WSave(
        names: [for (final n in m['names'] as List) n as String],
        roles: [for (final r in m['roles'] as List) Role.values.byName(r as String)],
        setup: RoleSetup.fromJson(m['setup'] as Map<String, Object?>),
        options: WOptions.fromJson(m['options'] as Map<String, Object?>),
        revealing: m['revealing'] as bool,
        revealIndex: m['revealIndex'] as int,
        taps: [for (final t in m['taps'] as List) Tap.fromJson(t as Map<String, Object?>)],
        spots: [for (final s in m['spots'] as List) HostSpot.fromJson(s as Map<String, Object?>)],
        spot: switch (m['spot']) {
          final Map<String, Object?> s => HostSpot.fromJson(s),
          _ => null,
        },
      );
    } catch (_) {
      return null;
    }
  }
}

/// The unfinished game kept under [key], or null. A save that can't be read
/// or replayed is deleted.
Future<WSave?> loadWerewolfGame(String key) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(key);
    if (text == null) return null;
    try {
      final save = WSave.fromJson(jsonDecode(text));
      if (save != null && save._holdsTogether()) return save;
    } catch (_) {
      // Fall through: broken.
    }
    await prefs.remove(key);
  } catch (_) {
    // Nothing to resume.
  }
  return null;
}

Future<void> saveWerewolfGame(String key, WSave s) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(s.toJson()));
  } catch (_) {
    // The game just can't be resumed.
  }
}

Future<void> clearWerewolfGame(String key) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  } catch (_) {
    // Nothing to clear.
  }
}
